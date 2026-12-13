"""Crepe di scavo, cristalli e maschere di luce."""
import math
from canvas import Grid, Rng, bayer, h32
from palette import STONE as S, EARTH as E, CYAN as C


# ---------------------------------------------------------------- crepe
def _crack_path(rng: Rng, x: int, y: int, n: int, dx: int, dy: int):
    pts = [(x, y)]
    for _ in range(n):
        r = rng.rint(6)
        if r == 0:
            x += dx
        elif r == 1:
            y += dy
        elif r == 2:
            x += dx
            y += dy
        elif r == 3:
            x += dx
            y += rng.rng(-1, 1)
        elif r == 4:
            y += dy
            x += rng.rng(-1, 1)
        else:
            x += dx
            y += dy
        if not (0 <= x < 16 and 0 <= y < 16):
            break
        pts.append((x, y))
    return pts


def dig_cracks() -> Grid:
    """48x16: tre stadi cumulativi (le crepe dello stadio 1 restano nei successivi)."""
    rng = Rng(4001)
    # (partenza, direzione, lunghezza, stadio minimo)
    specs = [
        ((8, 7), (-1, -1), 8, 1), ((8, 7), (1, 1), 8, 1),
        ((8, 7), (1, -1), 5, 2), ((8, 7), (-1, 1), 5, 2),
        ((4, 3), (-1, 1), 4, 2), ((11, 12), (1, 1), 3, 2),
        ((5, 9), (-1, 0), 4, 3), ((10, 5), (1, -1), 4, 3),
        ((8, 10), (0, 1), 5, 3), ((8, 4), (0, -1), 4, 3),
        ((3, 12), (1, 0), 4, 3), ((12, 8), (1, 0), 4, 3),
    ]
    paths = [(_crack_path(rng, s[0][0], s[0][1], s[2], s[1][0], s[1][1]), s[3]) for s in specs]
    chips = [(rng.rint(14) + 1, rng.rint(14) + 1) for _ in range(5)]
    out = Grid(48, 16)
    for stage in (1, 2, 3):
        ox = (stage - 1) * 16
        for pts, st in paths:
            if st > stage:
                continue
            for (x, y) in pts:
                out.set(ox + x, y, S[0])
            for (x, y) in pts:  # alone scuro attorno alle crepe principali
                if stage >= 2 and (x + y) % 3 == 0:
                    for nx, ny in ((x + 1, y), (x, y + 1)):
                        if out.get(ox + nx, ny) is None:
                            out.set(ox + nx, ny, S[1])
            if pts and stage >= 1:  # luce sul labbro della crepa
                x, y = pts[len(pts) // 2]
                if out.get(ox + x - 1, y - 1) is None:
                    out.set(ox + x - 1, y - 1, E[5])
        if stage == 3:
            for (x, y) in chips[:5]:
                if out.get(ox + x, y) is None:
                    out.set(ox + x, y, E[5])
                if out.get(ox + x + 1, y + 1) is None:
                    out.set(ox + x + 1, y + 1, S[0])
    return out


# ---------------------------------------------------------------- cristalli
def _crystal(g: Grid, cx: int, base: int, w: int, h: int, lean: int, shade: int):
    """Prisma con punta; shade 0 = chiaro (davanti), 1 = scuro (dietro)."""
    left = (C[1], C[2]) if shade else (C[2], C[3])
    right = (C[2], C[3]) if shade else (C[3], C[4])
    ridge = C[3] if shade else C[4]
    widths = []
    for i in range(h):
        widths.append(min(w, 1 + (i + 1) // 2 + (1 if i > 1 else 0)))
    for i in range(h):
        y = base - (h - 1) + i
        wi = widths[i]
        shift = lean * (h - 1 - i) // max(1, h - 1)
        x0 = cx + shift - wi // 2
        for k in range(wi):
            x = x0 + k
            rel = k - (wi - 1) / 2.0
            if wi >= 3 and abs(rel) < 0.6:
                col = ridge
            elif rel < 0:
                col = left[1] if (i + k) % 5 else left[0]
            else:
                col = right[0] if (i + k) % 4 else right[1]
            if wi == 1:
                col = ridge
            g.set(x, y, col)
    # punta luminosa
    ty = base - (h - 1)
    tx = cx + lean
    g.set(tx, ty, C[5] if not shade else C[4])
    if not shade:
        g.set(tx, ty + 1, C[4])


def _outline(g: Grid, col):
    pts = []
    for y in range(g.h):
        for x in range(g.w):
            if g.p[y][x] is None:
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if g.get(nx, ny) is not None and g.get(nx, ny) != col:
                        pts.append((x, y))
                        break
    for x, y in pts:
        g.set(x, y, col)


def crystals() -> Grid:
    """3 varianti 16x24 affiancate; ancora (8,23) in ciascuna."""
    variants = [
        # (cx, base, w, h, lean, shade)
        [(5, 21, 3, 9, -1, 1), (11, 21, 3, 14, 1, 1), (8, 22, 5, 20, 0, 0), (3, 22, 3, 7, -1, 0)],
        [(4, 21, 3, 8, -1, 1), (8, 22, 5, 17, 1, 0), (12, 22, 3, 11, 1, 0), (10, 20, 3, 15, 0, 1)],
        [(6, 22, 5, 15, -1, 0), (11, 21, 3, 19, 1, 0), (3, 21, 3, 7, -1, 1), (8, 20, 3, 10, 0, 1)],
    ]
    out = Grid(48, 24)
    for vi, crs in enumerate(variants):
        g = Grid(16, 24)
        for (cx, base, w, h, lean, shade) in sorted(crs, key=lambda c: -c[5]):
            _crystal(g, cx, base, w, h, lean, shade)
        _outline(g, C[0])
        # base nel terreno: macerie scure, bordo piatto
        rng = Rng(5000 + vi)
        for x in range(2, 14):
            if g.get(x, 22) is not None or rng.chance(1, 3):
                g.set(x, 22, C[1] if g.get(x, 22) is None else g.get(x, 22))
        for x in range(1, 15):
            if (x + vi) % 3:
                g.set(x, 23, C[0])
        g.set(8, 23, C[0])
        out.blit(g, vi * 16, 0)
    return out


# ---------------------------------------------------------------- luci
def light_mask(size: int, radius: float, levels, bounds, fascia: float = 4.0) -> bytes:
    """Scala di grigi RGBA; bande nette con fascia di dither Bayer 4x4."""
    out = bytearray()
    c = size / 2.0
    half = fascia / 2.0
    n = len(bounds)
    for y in range(size):
        for x in range(size):
            r = math.sqrt((x + 0.5 - c) ** 2 + (y + 0.5 - c) ** 2)
            lvl = 0
            while lvl < n and r >= bounds[lvl] * radius + half:
                lvl += 1
            if lvl < n:
                b = bounds[lvl] * radius
                if r > b - half:
                    t = (r - (b - half)) / fascia
                    if t > bayer(x, y):
                        lvl += 1
            v = levels[min(lvl, len(levels) - 1)]
            out += bytes((v, v, v, 255))
    return bytes(out)


LAMP_LEVELS = (255, 210, 160, 112, 68, 30, 0)
LAMP_BOUNDS = (0.18, 0.34, 0.50, 0.66, 0.82, 0.96)
GLOW_LEVELS = (255, 170, 85, 0)
GLOW_BOUNDS = (0.30, 0.60, 0.90)


def lamp() -> bytes:
    return light_mask(320, 160.0, LAMP_LEVELS, LAMP_BOUNDS)


def glow() -> bytes:
    return light_mask(96, 48.0, GLOW_LEVELS, GLOW_BOUNDS)
