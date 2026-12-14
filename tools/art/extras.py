"""Asset M1 aggiuntivi: filoni, macerie, puntello, zaino, icone HUD.

Tutto da codice, solo tinte delle rampe di palette.py. Ambra e ciano restano
riservati a luce/cristalli (l'unica eccezione e' il bagliore di segnalazione
dello zaino, ambra = umano/interazione, P-39).
"""
from canvas import Grid, Rng, line_pts, vnoise, ramp_dither
from palette import STONE as S, EARTH as E, AMBER as A, METAL as M


def _outline4(g: Grid, col, below=None):
    """Contorno 1 px sui pixel vuoti adiacenti (4 vicini); `below` per il lato sotto."""
    add = []
    for y in range(g.h):
        for x in range(g.w):
            if g.p[y][x] is not None:
                continue
            if g.get(x, y - 1) is not None and below is not None:
                add.append((x, y, below))
            elif any(g.get(nx, ny) is not None for nx, ny in
                     ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))):
                add.append((x, y, col))
    for x, y, c in add:
        g.set(x, y, c)


# ---------------------------------------------------------------- filoni
_VEINS = (
    ((0, 5), (7, 9), (15, 10)),
    ((6, 0), (8, 8), (9, 15)),
    ((0, 12), (8, 7), (15, 3)),
    ((2, 0), (9, 7), (14, 15)),
)


def _vein_core(var: int):
    rng = Rng(7100 + var)
    way = []
    for i, (x, y) in enumerate(_VEINS[var]):
        if 0 < i < 2:
            x += rng.rng(-1, 1)
            y += rng.rng(-1, 1)
        way.append((x, y))
    pts = []
    for a, b in zip(way, way[1:]):
        for p in line_pts(a[0], a[1], b[0], b[1]):
            if p not in pts:
                pts.append(p)
    core = set()
    for i, (x, y) in enumerate(pts):
        core.add((x, y))
        r = rng.rint(3)
        if r:
            core.add((x, y + 1) if var % 2 == 0 else (x + 1, y))
    core = {(x, y) for (x, y) in core if 0 <= x < 16 and 0 <= y < 16}
    return pts, core


def deposit_intact(var: int) -> Grid:
    pts, core = _vein_core(var)
    g = Grid(16, 16)
    for (x, y) in core:
        if (x - 1, y) not in core or (x, y - 1) not in core:
            c = E[5]
        elif (x + 1, y) not in core or (x, y + 1) not in core:
            c = E[3]
        else:
            c = E[4]
        g.set(x, y, c)
    _outline4(g, S[0])
    # scintillii: losanga (+) e punto, forma leggibile anche senza colore
    n = len(pts)
    for k, (cx, cy) in enumerate((pts[n // 4], pts[(3 * n) // 4])):
        cx = min(14, max(1, cx))
        cy = min(14, max(1, cy))
        g.set(cx, cy, M[5])
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            g.set(cx + dx, cy + dy, E[5])
    px, py = pts[n // 2]
    px = min(15, max(0, px + (2 if var % 2 else -2)))
    py = min(15, max(0, py - 1))
    if g.get(px, py) is None:
        g.set(px, py, M[5])
    return g


def deposit_spent(var: int) -> Grid:
    """Roccia sterile: cicatrice scura e opaca, nessuna tinta chiara."""
    pts, core = _vein_core(var)
    g = Grid(16, 16)
    for (x, y) in core:
        g.set(x, y, S[0] if ((x - 1, y) in core or (x, y - 1) in core) else S[1])
    _outline4(g, S[1])
    rng = Rng(7150 + var)
    for (x, y) in pts:
        if rng.chance(1, 4) and g.get(x, y) == S[0]:
            g.set(x, y, E[0])
    return g


def deposits() -> Grid:
    out = Grid(64, 32)
    for v in range(4):
        out.blit(deposit_intact(v), v * 16, 0)
        out.blit(deposit_spent(v), v * 16, 16)
    return out


# ---------------------------------------------------------------- macerie
def _shard(g: Grid, x: int, y: int, w: int, h: int, warm: bool, rng: Rng):
    top, body, low = (E[5], E[4], E[2]) if warm else (S[5], S[4], S[2])
    cut_tl = rng.chance(1, 2)
    cut_br = rng.chance(1, 2)

    def inside(px, py):
        if not (x <= px < x + w and y <= py < y + h):
            return False
        if cut_tl and px == x and py == y:
            return False
        if cut_br and px == x + w - 1 and py == y + h - 1:
            return False
        return True

    for py in range(y - 1, y + h + 1):  # contorno
        for px in range(x - 1, x + w + 1):
            if not inside(px, py) and (inside(px - 1, py) or inside(px, py - 1)):
                g.set(px, py, S[0])
    for py in range(y, y + h):
        for px in range(x, x + w):
            if inside(px, py):
                if py == y or px == x:
                    c = top
                elif py == y + h - 1 or px == x + w - 1:
                    c = low
                else:
                    c = body
                g.set(px, py, c)


def debris_tile(var: int) -> Grid:
    seed = 7200 + var
    rng = Rng(seed)
    g = Grid(16, 16)
    for y in range(16):
        for x in range(16):
            v = 0.2 + (vnoise(x, y, 4, seed) - 0.5) * 0.5
            g.set(x, y, ramp_dither(v, (S[1], S[2], S[3]), x, y))
    cells = []
    for _ in range(26):
        cy = rng.rng(4, 13)
        half = 3 + (cy - 4) * 5 // 9
        cx = 8 + rng.rng(-half, half)
        cells.append((cy, cx))
    cells.sort()
    for cy, cx in cells:
        w, h = rng.rng(4, 7), rng.rng(3, 5)
        _shard(g, cx - w // 2, cy - h // 2, w, h, rng.chance(1, 2), rng)
    # lastre inclinate in cima al cumulo
    for i in range(2):
        x = 6 + i * 3 + rng.rng(0, 1)
        for k in range(5):
            g.set(x + k // 3, 3 + k, S[5] if k < 2 else S[4])
        g.set(x + 2, 5, S[0])
    for _ in range(8):  # polvere
        x, y = rng.rint(16), rng.rint(16)
        g.set(x, y, E[5] if rng.chance(1, 2) else E[4])
    for x in range(16):  # ombra a terra
        if rng.chance(2, 3):
            g.set(x, 15, S[0])
    return g


def debris() -> Grid:
    out = Grid(64, 16)
    for v in range(4):
        out.blit(debris_tile(v), v * 16, 0)
    return out


# ---------------------------------------------------------------- puntello
def support() -> Grid:
    g = Grid(16, 24)

    def rect(x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                g.set(x, y, c)

    # traverse diagonali (sotto)
    for (a, b) in (((6, 11), (3, 7)), ((9, 11), (12, 7))):
        for (x, y) in line_pts(a[0], a[1], b[0], b[1]):
            g.set(x, y, E[3])
            g.set(x, y + 1, E[2])
    # montante
    rect(6, 5, 9, 20, E[3])
    rect(6, 5, 6, 20, E[4])
    rect(9, 5, 9, 20, E[2])
    for y in (8, 11, 14, 17):
        g.set(7, y, E[2])
        g.set(8, y + 1, E[2])
    # trave orizzontale
    rect(1, 2, 14, 5, E[3])
    rect(1, 2, 14, 2, E[4])
    rect(1, 5, 14, 5, E[2])
    g.set(1, 3, E[5])
    g.set(14, 3, E[2])
    # base
    rect(3, 20, 12, 22, E[3])
    rect(3, 20, 12, 20, E[4])
    rect(3, 22, 12, 22, E[2])
    # bulloni metallici
    for (x, y) in ((3, 3), (12, 3), (4, 21), (11, 21)):
        g.set(x, y, M[4])
    _outline4(g, E[0])
    return g


# ---------------------------------------------------------------- zaino
def backpack() -> Grid:
    g = Grid(16, 16)

    def rect(x0, y0, x1, y1, c):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                g.set(x, y, c)

    rect(3, 8, 12, 13, S[4])             # corpo
    rect(3, 8, 12, 9, S[5])              # patta
    rect(3, 13, 12, 13, S[3])
    rect(12, 9, 12, 13, S[3])
    rect(1, 10, 2, 13, S[3])             # tasca laterale
    rect(1, 10, 2, 10, S[4])
    rect(3, 5, 12, 7, E[3])              # sacco a pelo arrotolato
    rect(3, 5, 12, 5, E[4])
    rect(3, 7, 12, 7, E[2])
    for x in (5, 9):                     # cinghie
        rect(x, 5, x, 13, S[2])
    g.set(7, 10, M[4])                   # fibbia
    g.set(8, 10, M[3])
    g.set(7, 11, M[3])
    _outline4(g, S[0], S[0])
    for x in range(3, 13):               # ombra a terra
        g.set(x, 15, S[0])
    g.set(8, 15, S[0])
    # bagliore di segnalazione: stella a 4 punte (forma, non solo colore)
    g.set(8, 2, A[5])
    for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
        g.set(8 + dx, 2 + dy, A[4])
    for dx, dy in ((0, -2), (-2, 0), (2, 0)):
        g.set(8 + dx, 2 + dy, A[3])
    g.set(8, 4, A[3])
    for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
        g.set(8 + dx, 2 + dy, A[2])
    return g


# ---------------------------------------------------------------- icone HUD
_ICON_ART = {
    "health": (
        "..XXXX..XXXX..",
        ".XXXXXXXXXXXX.",
        "XXXXXX..XXXXXX",
        "XXXXXX..XXXXXX",
        "XXX........XXX",
        "XXX........XXX",
        "XXXXXX..XXXXXX",
        ".XXXXX..XXXXX.",
        "..XXXXXXXXXX..",
        "...XXXXXXXX...",
        "....XXXXXX....",
        ".....XXXX.....",
        "......XX......",
        "..............",
    ),
    "energy": (
        ".......XXXXXX.",
        "......XXXXXX..",
        ".....XXXXXX...",
        "....XXXXXX....",
        "...XXXXXXXXXX.",
        "..XXXXXXXXXX..",
        "........XXX...",
        ".......XXX....",
        "......XXX.....",
        ".....XXX......",
        "....XXX.......",
        "...XX.........",
        "..X...........",
        "..............",
    ),
    "weight": (
        "....XXXXXX....",
        "...XXXXXXXX...",
        "...XX....XX...",
        "...XX....XX...",
        "..XXXX..XXXX..",
        ".XXXXXXXXXXXX.",
        "XXXXXXXXXXXXXX",
        "XXXXXXXXXXXXXX",
        "XXXXXXXXXXXXXX",
        "XXXXXXXXXXXXXX",
        "XXXXXXXXXXXXXX",
        ".XXXXXXXXXXXX.",
        "..XXXXXXXXXX..",
        "..............",
    ),
    "run": (
        "..............",
        "XXX...XXX.....",
        ".XXX...XXX....",
        "..XXX...XXX...",
        "...XXX...XXX..",
        "....XXX...XXX.",
        ".....XXX...XXX",
        "....XXX...XXX.",
        "...XXX...XXX..",
        "..XXX...XXX...",
        ".XXX...XXX....",
        "XXX...XXX.....",
        "..............",
        "..............",
    ),
    "pick": (
        "..XXXX........",
        ".XXXXXXXX.....",
        "XXXX..XXXXX...",
        "XXX....XXXXX..",
        ".......XXXXXX.",
        "......XXX.XXXX",
        ".....XXX...XXX",
        "....XXX.....XX",
        "...XXX........",
        "..XXX.........",
        ".XXX..........",
        "XXX...........",
        "XX............",
        "..............",
    ),
    "extract": (
        "...XXXXXXXX...",
        "..XXX.XX.XXX..",
        ".XXX..XX..XXX.",
        "XXXXXXXXXXXXXX",
        ".XX..XXXX..XX.",
        "..XX.XXXX.XX..",
        "...XXXXXXXX...",
        "....XX..XX....",
        ".....XXXX.....",
        "......XX......",
        "..............",
        "..............",
        "..............",
        "..............",
    ),
    "backpack_dir": (
        "......X.......",
        "......XX......",
        "......XXX.....",
        "XX....XXXX....",
        "XX....XXXXX...",
        "XXXXXXXXXXXX..",
        "XXXXXXXXXXXXX.",
        "XXXXXXXXXXXXXX",
        "XXXXXXXXXXXXX.",
        "XXXXXXXXXXXX..",
        "XX....XXXXX...",
        "XX....XXXX....",
        "......XXX.....",
        "......XX......",
    ),
    "sound": (
        "......X.......",
        ".X....XX......",
        "..X...XXX.....",
        "...X..XXXX....",
        "X..X..XXXXX...",
        "X..X..XXXXXX..",
        "X..X..XXXXXXX.",
        "X..X..XXXXXX..",
        "X..X..XXXXX...",
        "..X...XXXX....",
        ".X....XXX.....",
        "......XX......",
        "......X.......",
        "..............",
    ),
}

ICON_ORDER = ("health", "energy", "weight", "run", "pick", "extract",
              "backpack_dir", "sound")


def icon(name: str) -> Grid:
    art = _ICON_ART[name]
    g = Grid(16, 16)
    for y, row in enumerate(art):
        assert len(row) == 14, name
        for x, ch in enumerate(row):
            if ch == "X":
                g.set(x + 1, y + 1, M[5])
    # ombreggiatura: lato inferiore piu' scuro
    for y in range(16):
        for x in range(16):
            if g.get(x, y) is not None and g.get(x, y + 1) is None:
                g.set(x, y, M[4])
    _outline4(g, S[0])
    return g


def hud_icons() -> Grid:
    out = Grid(64, 32)
    for i, n in enumerate(ICON_ORDER):
        out.blit(icon(n), (i % 4) * 16, (i // 4) * 16)
    return out
