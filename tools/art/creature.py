"""Creatura da imboscata (32x32, 6x5 fotogrammi) e sagoma (24x32, 4 livelli).

Nessuna lore: solo silhouette alta, arti lunghi, testa non definita.
Righe creatura: 0 agguato (2), 1 Sud (4), 2 Nord (4), 3 Est (4; Ovest = specchio),
4 telegraph (2) + attacco (2), tutti di fronte (verso Sud). Ancora (16,31).
"""
from canvas import Grid, BAYER4
from palette import STONE as S, EARTH as E

FW, FH = 32, 32
NEAR, FAR, HEAD = S[3], S[2], S[3]
CLAW = E[4]


def _disc_line(g, a, b, ra, rb, col):
    n = max(abs(b[0] - a[0]), abs(b[1] - a[1]), 1)
    for i in range(n + 1):
        t = i / n
        cx = a[0] + (b[0] - a[0]) * t
        cy = a[1] + (b[1] - a[1]) * t
        r = ra + (rb - ra) * t
        for y in range(int(cy - r) - 1, int(cy + r) + 2):
            for x in range(int(cx - r) - 1, int(cx + r) + 2):
                if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                    g.set(x, y, col)


def _poly(g, pts, r0, r1, col):
    n = len(pts) - 1
    for i in range(n):
        _disc_line(g, pts[i], pts[i + 1],
                   r0 + (r1 - r0) * i / n, r0 + (r1 - r0) * (i + 1) / n, col)


def _claws(g, tip, prev, spread=1):
    """Tre artigli che prolungano l'ultimo segmento."""
    dx, dy = tip[0] - prev[0], tip[1] - prev[1]
    n = max(abs(dx), abs(dy), 1)
    sx, sy = round(dx * 3 / n), round(dy * 3 / n)
    px, py = (1 if sy else 0), (1 if sx and not sy else 0)
    for k in (-spread, 0, spread):
        ex, ey = tip[0] + sx + k * px, tip[1] + sy + k * py
        for (x, y) in ((tip[0] + (ex - tip[0]) // 2 + k * px // 2 if False else (tip[0] + ex) // 2,
                        (tip[1] + ey) // 2), (ex, ey)):
            g.set(x, y, CLAW)


def _shade(g):
    src = [row[:] for row in g.p]

    def e(x, y):
        return not (0 <= x < g.w and 0 <= y < g.h) or src[y][x] is None

    for y in range(g.h):
        for x in range(g.w):
            c = src[y][x]
            if c is None or c not in S:
                continue
            i = S.index(c)
            if e(x - 1, y) or e(x, y - 1):
                i = min(4, i + 1)
            elif e(x + 1, y) or e(x, y + 1):
                i = max(1, i - 1)
            g.p[y][x] = S[i]


def _outline(g):
    add = []
    for y in range(g.h):
        for x in range(g.w):
            if g.p[y][x] is not None:
                continue
            if g.get(x, y - 1) is not None:
                add.append((x, y, S[0]))
            elif any(g.get(nx, ny) is not None for nx, ny in
                     ((x - 1, y), (x + 1, y), (x, y + 1))):
                add.append((x, y, S[1]))
    for x, y, c in add:
        g.set(x, y, c)


def _frame(view, P):
    """view: 'f' fronte, 'b' schiena, 's' profilo Est. P: dizionario di punti."""
    g = Grid(FW, FH)
    far_l, near_l = P["legs"]
    far_a, near_a = P["arms"]
    for leg, col in ((far_l, FAR), (near_l, NEAR)):
        _poly(g, leg, 1.5, 1.0, col)
        fx, fy = leg[-1]
        step = 1 if view == "s" else 1
        for k in range(-step, step + 2 if view == "s" else step + 1):
            g.set(fx + k, fy, col)
    _disc_line(g, P["chest"], P["hip"], 2.7, 1.8, NEAR)
    for arm, col in ((far_a, FAR), (near_a, NEAR)):
        _poly(g, arm, 1.3, 0.8, col)
    _disc_line(g, P["chest"], P["head_bot"], 1.2, 1.2, NEAR)
    _disc_line(g, P["head_bot"], P["head_top"], 1.6, 2.6, HEAD)
    _shade(g)
    cx, cy = P["chest"]
    if view == "f":     # costole
        for k in (2, 4):
            for x in (cx - 1, cx, cx + 1):
                if g.get(x, cy + k) is not None:
                    g.set(x, cy + k, S[1])
    elif view == "b":   # spina dorsale
        for k in (0, 2, 4):
            g.set(cx, cy + k, S[5])
    hx, hy = P["head_top"]
    g.set(hx - 1, hy + 1, S[5])
    for arm in (far_a, near_a):  # speroni ai gomiti
        ex, ey = arm[1]
        g.set(ex + (-1 if ex < cx else 1), ey, E[4])
    for arm in (far_a, near_a):
        _claws(g, arm[-1], arm[-2])
    _outline(g)
    for x in range(12, 21):     # ombra di contatto, ancora (16,31)
        if g.get(x, 31) is None:
            g.set(x, 31, S[0])
    return g


def _front_pose(phase, back=False):
    bob = 1 if phase in (1, 3) else 0
    lift_l = 3 if phase == 0 else 0
    lift_r = 3 if phase == 2 else 0
    sway = (0, 1, 0, -1)[phase]
    return {
        "hip": (16, 17 + bob), "chest": (16, 10 + bob),
        "head_bot": (16, 7 + bob), "head_top": (17, 3 + bob),
        "legs": (
            [(14, 17 + bob), (13, 24 - lift_l // 2), (14, 30 - lift_l)],
            [(18, 17 + bob), (19, 24 - lift_r // 2), (18, 30 - lift_r)]),
        "arms": (
            [(13, 10 + bob), (6 - sway, 17 + bob), (6 - sway, 26 + bob + sway)],
            [(19, 10 + bob), (26 + sway, 17 + bob), (26 + sway, 26 + bob - sway)]),
    }


def _side_pose(phase):
    bob = 1 if phase in (1, 3) else 0
    nx = (-4, 4, 2, -2)[phase]
    nl = (3, 1, 0, 0)[phase]
    fx = (2, -2, -4, 4)[phase]
    fl = (0, 0, 3, 1)[phase]

    def leg(dx, lift):
        return [(15, 17 + bob), (18 + dx, 23 - lift // 2), (13 + dx, 27 - lift), (16 + dx, 30 - lift)]

    sw = (3, 0, -3, 0)[phase]
    return {
        "hip": (15, 17 + bob), "chest": (17, 10 + bob),
        "head_bot": (19, 7 + bob), "head_top": (22, 3 + bob),
        "legs": (leg(fx, fl), leg(nx, nl)),
        "arms": (
            [(17, 10 + bob), (14 - sw, 18 + bob), (13 - sw * 2, 27 + bob)],
            [(17, 10 + bob), (20 + sw, 18 + bob), (21 + sw * 2, 27 + bob)]),
    }


def _crouch(i):
    u = 1 if i else 0
    return {
        "hip": (16, 24), "chest": (16, 17 - u), "head_bot": (16, 15 - u),
        "head_top": (17, 10 - u),
        "legs": (
            [(13, 24), (9, 22), (11, 30)],
            [(19, 24), (23, 22), (21, 30)]),
        "arms": (
            [(12, 15 - u), (6, 20), (7, 28)],
            [(20, 15 - u), (26, 20), (25, 28)]),
    }


def _legs_wide(kx, fx, hy, ky, fy=30):
    return ([(14, hy), (16 - kx, ky), (16 - fx, fy)],
            [(18, hy), (16 + kx, ky), (16 + fx, fy)])


POSE_ACTION = (
    {   # telegraph A: si inarca, arti alzati
        "hip": (16, 20), "chest": (16, 12), "head_bot": (16, 9), "head_top": (16, 4),
        "legs": _legs_wide(6, 5, 20, 25),
        "arms": ([(12, 12), (7, 12), (6, 6)], [(20, 12), (25, 12), (26, 6)]),
    },
    {   # telegraph B: apice, arti ben aperti e verso l'alto
        "hip": (16, 21), "chest": (16, 12), "head_bot": (16, 9), "head_top": (16, 3),
        "legs": _legs_wide(7, 6, 21, 26),
        "arms": ([(12, 12), (5, 8), (4, 2)], [(20, 12), (27, 8), (28, 2)]),
    },
    {   # attacco 1: affondo, arti che calano verso il centro
        "hip": (16, 22), "chest": (16, 15), "head_bot": (16, 13), "head_top": (16, 8),
        "legs": _legs_wide(7, 6, 22, 25),
        "arms": ([(12, 15), (8, 19), (13, 27)], [(20, 15), (24, 19), (19, 27)]),
    },
    {   # attacco 2: slancio concluso, basso e largo
        "hip": (16, 24), "chest": (16, 19), "head_bot": (16, 17), "head_top": (16, 12),
        "legs": _legs_wide(7, 6, 24, 26),
        "arms": ([(12, 19), (6, 24), (9, 30)], [(20, 19), (26, 24), (23, 30)]),
    },
)


def build_creature() -> Grid:
    sheet = Grid(6 * FW, 5 * FH)
    for i in range(2):
        sheet.blit(_frame("f", _crouch(i)), i * FW, 0)
    for i in range(4):
        sheet.blit(_frame("f", _front_pose(i)), i * FW, FH)
        sheet.blit(_frame("b", _front_pose(i)), i * FW, 2 * FH)
        sheet.blit(_frame("s", _side_pose(i)), i * FW, 3 * FH)
        sheet.blit(_frame("f", POSE_ACTION[i]), i * FW, 4 * FH)
    return sheet


# ---------------------------------------------------------------- sagoma
SW, SH = 24, 32
LEVELS_FILL = (4, 8, 12, 15)     # soglie Bayer (su 16) del riempimento
LEVELS_EDGE = (8, 11, 14, 16)    # il contorno resta piu' denso del riempimento


def _shade_mask():
    m = [[False] * SW for _ in range(SH)]

    def put(x, y):
        if 0 <= x < SW and 0 <= y < SH:
            m[y][x] = True

    for y in range(SH):  # testa ovale, leggermente inclinata
        for x in range(SW):
            ox = 12 + (1 if y < 6 else 0)
            if ((x - ox) / 4.0) ** 2 + ((y - 6) / 5.5) ** 2 <= 1.0:
                put(x, y)
    for y in range(10, SH):  # corpo a colonna che si allarga, orlo sfrangiato
        half = 3 + (y - 10) * 5 // 21
        c = 12 + (y - 10) // 9
        for x in range(c - half, c + half + 1):
            bottom = 31 - ((x * 5 + 2) % 4) * 2 // 1 % 5
            if y <= bottom:
                put(x, y)
    for k in range(18):  # un solo arto sottile, lungo e asimmetrico
        put(7 - k // 6, 13 + k)
        if k < 14:
            put(8 - k // 6, 13 + k)
    return m


def build_shade() -> Grid:
    mask = _shade_mask()
    g = Grid(4 * SW, SH)
    for lv in range(4):
        for y in range(SH):
            for x in range(SW):
                if not mask[y][x]:
                    continue
                edge = any(not (0 <= x + dx < SW and 0 <= y + dy < SH) or not mask[y + dy][x + dx]
                           for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                t = BAYER4[y & 3][x & 3]
                if edge:
                    if t < LEVELS_EDGE[lv]:
                        g.set(lv * SW + x, y, S[0])
                elif t < LEVELS_FILL[lv]:
                    g.set(lv * SW + x, y, S[2])
    return g
