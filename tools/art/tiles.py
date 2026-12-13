"""Atlante delle tessere di caverna (cave_tiles.png), 16 colonne x 12 righe 16x16.

Layout vincolante:
 righe 0-7  pareti: riga = materiale*2 + variante; colonna = maschera
            (bit0 N aperto, bit1 E, bit2 S, bit3 O; aperto = vicino NON solido)
 riga 8     pavimento (16 varianti)
 riga 9     detriti (16 varianti)
 riga 10    pavimento con occlusione (bit0 N solido, bit1 E, bit2 S, bit3 O)
 riga 11    trasparente
Tutte le texture sono generate su torus 16x16 (si ripetono senza giunzioni).
"""
from canvas import Grid, Rng, h32, vnoise, ramp_dither, bayer, line_pts
from palette import STONE as S, EARTH as E, METAL as M, DARKEN

T = 16
FRONT_Y = 10  # prima riga del fronte verticale (cella con Sud aperto)

# per materiale: (rampa faccia, rampa fronte, linea di bordo, contorno, rilievo chiaro, rilievo medio)
MAT = {
    0: dict(face=E[1:5], v0=0.45, front=E[0:4], edge=E[4], dark=E[0], lite=E[4], mid=E[3]),
    1: dict(face=E[1:6], v0=0.42, front=E[0:4], edge=E[5], dark=E[0], lite=E[5], mid=E[4]),
    2: dict(face=S[2:6], v0=0.42, front=S[0:4], edge=S[5], dark=S[1], lite=S[5], mid=S[4]),
    3: dict(face=S[1:5], v0=0.38, front=S[0:3], edge=M[3], dark=S[0], lite=S[5], mid=S[4]),
}


def _walk(rng: Rng, x: int, y: int, n: int, dx: int, dy: int, wobble: int = 3):
    """Cammino casuale con direzione prevalente (dx,dy); restituisce punti."""
    pts = [(x, y)]
    for _ in range(n):
        r = rng.rint(10)
        if r < wobble:
            x += dx + rng.rng(-1, 1) * (1 if dy else 0)
            y += dy + rng.rng(-1, 1) * (1 if dx else 0)
        elif r < 6:
            x += dx
        else:
            y += dy
            if dy == 0 and rng.chance(1, 2):
                y += rng.rng(-1, 1)
            if dx and not dy:
                x += dx
        pts.append((x, y))
    return pts


def _strata(x: int, y: int, bands: int, seed: int, amp: float = 2.5) -> float:
    """Onda triangolare 0..1 di strati orizzontali ondulati (periodica su 16)."""
    warp = (vnoise(x, 0, 8, seed + 77) - 0.5) * 2 * amp
    s = ((y + warp) % 16) / 16.0 * bands
    f = s - int(s)
    return abs(f - 0.5) * 2.0


def _grain(x: int, y: int, seed: int) -> float:
    return (h32(x, y, seed) & 255) / 255.0 - 0.5


def face(mat: int, var: int) -> Grid:
    cfg = MAT[mat]
    ramp = cfg["face"]
    seed = 1000 + mat * 31 + var * 7
    g = Grid(T, T)
    rng = Rng(seed, 5)
    for y in range(T):
        for x in range(T):
            n1 = vnoise(x, y, 8, seed)
            n2 = vnoise(x, y, 4, seed + 1)
            gr = _grain(x, y, seed + 2)
            if mat == 0:      # terra: granulare, morbida
                v = cfg["v0"] + (n1 - 0.5) * 0.30 + (n2 - 0.5) * 0.25 + gr * 0.42
            elif mat == 1:    # roccia tenera: strati leggeri
                st = _strata(x, y, 3 + var, seed)
                v = cfg["v0"] + (n2 - 0.5) * 0.30 + (st - 0.5) * 0.26 + gr * 0.30
            elif mat == 2:    # roccia: strati orizzontali marcati
                st = _strata(x, y, 3 + var, seed, 2.0)
                v = cfg["v0"] + (n2 - 0.5) * 0.22 + (st - 0.5) * 0.85 + gr * 0.14
            else:             # roccia dura: scura, a chiazze
                v = cfg["v0"] + (n1 - 0.5) * 0.60 + (n2 - 0.5) * 0.25 + gr * 0.10
            g.set(x, y, ramp_dither(v, ramp, x, y))
    if mat == 0:
        # ciottoli piccoli con luce da alto-sinistra
        for _ in range(5 + var):
            x, y = rng.rint(T), rng.rint(T)
            w = rng.rng(1, 2)
            g.setw(x, y, E[4])
            if w == 2:
                g.setw(x + 1, y, E[3])
            g.setw(x + w, y + 1, E[1])
            g.setw(x, y + 1, E[3] if w == 2 else E[2])
        for _ in range(2):
            g.setw(rng.rint(T), rng.rint(T), E[5])
        for _ in range(7):
            g.setw(rng.rint(T), rng.rint(T), E[1])
    elif mat == 1:
        for _ in range(2):  # crepe corte
            x, y = rng.rint(T), rng.rint(T)
            for (px, py) in _walk(rng, x, y, rng.rng(4, 6), 1, 0)[:7]:
                g.setw(px, py, E[0])
                if (px + py) % 2 == 0:
                    g.setw(px, py + 1, E[4])
        for _ in range(4):
            g.setw(rng.rint(T), rng.rint(T), E[5])
        for _ in range(4):
            x, y = rng.rint(T), rng.rint(T)
            g.setw(x, y, E[4])
            g.setw(x + 1, y + 1, E[1])
    elif mat == 2:
        for _ in range(2):
            x, y = rng.rint(T), rng.rint(T)
            for (px, py) in _walk(rng, x, y, rng.rng(5, 8), 1, 0)[:9]:
                g.setw(px, py, S[1])
                g.setw(px, py + 1, S[5] if (px % 2 == 0) else S[4])
        for _ in range(3):
            x, y = rng.rint(T), rng.rint(T)
            g.setw(x, y, M[3])
            g.setw(x + 1, y, M[2])
            g.setw(x, y + 1, S[1])
        for _ in range(6):
            g.setw(rng.rint(T), rng.rint(T), S[1])
    else:
        # venature chiare ben visibili: segmenti lunghi con una piega, ombra scura
        for k in range(2 + var):
            x, y = rng.rint(T), rng.rint(T)
            sx = rng.rng(5, 8) * (1 if rng.chance(1, 2) else -1)
            sy = rng.rng(-3, 3)
            pts = line_pts(x, y, x + sx, y + sy)
            ex, ey = pts[-1]
            pts += line_pts(ex, ey, ex + sx // 2, ey + rng.rng(-4, 4))[1:]
            for i, (px, py) in enumerate(pts):
                if i % 7 == 6:
                    continue          # interruzioni
                g.setw(px, py + 1, S[0])
                g.setw(px, py, S[5] if i % 4 else M[3])
            g.setw(pts[len(pts) // 2][0], pts[len(pts) // 2][1], M[4])
            g.setw(pts[len(pts) // 2][0], pts[len(pts) // 2][1] - 1, S[4])
        for _ in range(4):
            x, y = rng.rint(T), rng.rint(T)
            g.setw(x, y, M[2])
            g.setw(x + 1, y + 1, S[0])
    return g


def front(mat: int, var: int) -> Grid:
    """Fronte verticale 16x6 (y=10..15 della tessera), periodico in x."""
    cfg = MAT[mat]
    ramp = cfg["front"]
    seed = 2000 + mat * 31 + var * 7
    g = Grid(T, 6)
    rng = Rng(seed, 9)
    for y in range(6):
        for x in range(T):
            col = vnoise(x, 0, 2, seed)
            n = vnoise(x, y * 2, 4, seed + 1)
            gr = _grain(x, y, seed + 3)
            v = 0.50 + (col - 0.5) * 0.55 + (n - 0.5) * 0.30 + gr * 0.25
            if y == 0:
                v -= 0.30          # ombra sotto il labbro
            g.set(x, y, ramp_dither(v, ramp, x, y))
    # strati orizzontali interrotti
    for ly in (2, 4) if var == 0 else (1, 3):
        x = rng.rint(T)
        for i in range(rng.rng(6, 10)):
            c = g.getw(x + i, ly)
            g.setw(x + i, ly, DARKEN[c] if (i % 3) else c)
    # fessure verticali
    for _ in range(2):
        x, y = rng.rint(T), rng.rng(0, 2)
        for i in range(rng.rng(2, 4)):
            if y + i < 5:
                g.setw(x, y + i, ramp[0])
    if mat == 3:
        for _ in range(3):
            x, y = rng.rint(T), rng.rng(0, 3)
            g.setw(x, y, S[4])
            g.setw(x + 1, min(y + 1, 4), S[3])
    if mat == 2:
        for _ in range(2):
            g.setw(rng.rint(T), rng.rng(1, 3), S[4])
    if mat in (0, 1):
        for _ in range(3):
            g.setw(rng.rint(T), rng.rng(1, 4), E[3])
    # base in ombra profonda
    for x in range(T):
        g.set(x, 5, S[0])
        g.set(x, 4, DARKEN[g.get(x, 4)] if (x + var) % 3 else S[0])
    return g


def wall_tile(mat: int, var: int, mask: int) -> Grid:
    cfg = MAT[mat]
    f = face(mat, var)
    t = Grid(T, T)
    t.blit(f, 0, 0)
    n_open, e_open, s_open, w_open = (mask & 1) != 0, (mask & 2) != 0, (mask & 4) != 0, (mask & 8) != 0
    face_h = FRONT_Y if s_open else T
    if s_open:
        t.blit(front(mat, var), 0, FRONT_Y)
        for x in range(T):
            # linea di bordo chiara tra faccia e fronte
            c = cfg["edge"] if (h32(x, mat, var) % 3 == 0) else cfg["mid"]
            t.set(x, FRONT_Y - 1, c)
    dk, lt, md = cfg["dark"], cfg["lite"], cfg["mid"]
    if n_open:
        for x in range(T):
            t.set(x, 0, dk)
            t.set(x, 1, lt if (x + var) % 5 else md)
    if w_open:
        for y in range(face_h):
            t.set(0, y, dk)
            t.set(1, y, lt if (y + var) % 5 else md)
        for y in range(FRONT_Y, T):
            t.set(0, y, dk)
    if e_open:
        for y in range(face_h):
            t.set(15, y, dk)
            t.set(14, y, md if (y + var) % 4 else t.get(14, y))
        for y in range(FRONT_Y, T):
            t.set(15, y, dk)
    if n_open:  # angoli coerenti
        if w_open:
            t.set(1, 1, md)
        if e_open:
            t.set(14, 1, md)
    return t


def floor_tile(var: int, debris: bool = False) -> Grid:
    seed = 3000 + var * 13
    rng = Rng(seed, 3)
    g = Grid(T, T)
    ramp = (S[1], S[2], S[3])
    dirt = (E[0], E[1], E[2])
    for y in range(T):
        for x in range(T):
            n1 = vnoise(x, y, 8, seed)
            n2 = vnoise(x, y, 4, seed + 1)
            gr = _grain(x, y, seed + 2)
            v = 0.22 + (n1 - 0.5) * 0.40 + (n2 - 0.5) * 0.30 + gr * 0.30
            c = ramp_dither(v, ramp, x, y)
            dn = vnoise(x, y, 4, seed + 9)
            if dn > 0.66 and var != 0:
                vd = 0.25 + (dn - 0.66) * 1.5 + gr * 0.4
                c = ramp_dither(vd, dirt, x, y)
            g.set(x, y, c)
    for _ in range(8):
        g.setw(rng.rint(T), rng.rint(T), S[3] if rng.chance(1, 2) else E[2])
    for _ in range(6):
        g.setw(rng.rint(T), rng.rint(T), S[0])
    if var % 3 != 2 and var != 0:  # ciottoli
        for _ in range(rng.rng(1, 3)):
            x, y = rng.rint(T), rng.rint(T)
            w = rng.rng(2, 3)
            for i in range(w):
                g.setw(x + i, y, S[3])
            g.setw(x, y, S[4])
            g.setw(x + 1, y + 1, S[2])
            g.setw(x + w, y + 1, S[0])
            g.setw(x + w - 1, y + 1, S[0])
    if var % 2 == 0 and var != 0:  # crepa sottile
        x, y = rng.rint(T), rng.rint(T)
        for (px, py) in _walk(rng, x, y, rng.rng(5, 8), 1, 0):
            g.setw(px, py, S[0])
    for _ in range(2 if var else 0):  # macchie scure
        x, y = rng.rint(T), rng.rint(T)
        g.setw(x, y, S[0])
        g.setw(x + 1, y, S[1])
        g.setw(x, y + 1, S[1])
    if debris:
        d = Rng(seed, 77)
        for k in range(d.rng(4, 6)):
            x, y = d.rint(T), d.rint(T)
            w, h = d.rng(2, 4), d.rng(2, 3)
            warm = d.chance(2, 3)
            body = E[3] if warm else S[4]
            top = E[5] if warm else S[5]
            low = E[2] if warm else S[3]
            for j in range(h):
                for i in range(w):
                    if (i == 0 and j == 0) and w > 2:
                        continue   # smusso
                    g.setw(x + i, y + j, body)
            for i in range(w - 1):
                g.setw(x + i, y, top)
            g.setw(x, y + 1, top if h > 2 else body)
            for i in range(w):
                g.setw(x + i, y + h - 1, low)
            for i in range(w + 1):
                g.setw(x + i + 1, y + h, S[0])
            g.setw(x + w, y + 1, S[0])
        for _ in range(4):
            x, y = d.rint(T), d.rint(T)
            g.setw(x, y, E[4] if d.chance(1, 2) else E[3])
        for _ in range(3):  # polvere
            x, y = d.rint(T), d.rint(T)
            g.setw(x, y, E[5])
            g.setw(x + 1, y, E[4])
    return g


def occluded_floor(mask: int) -> Grid:
    """Pavimento variante 0 con ombra ambientale verso i lati solidi."""
    g = floor_tile(0)
    out = Grid(T, T)
    for y in range(T):
        for x in range(T):
            v = 0.0
            if mask & 1:
                v += max(0.0, 2.4 * (1.0 - y / 7.0))
            if mask & 4:
                v += max(0.0, 1.5 * (1.0 - (15 - y) / 5.0))
            if mask & 2:
                v += max(0.0, 1.5 * (1.0 - (15 - x) / 5.0))
            if mask & 8:
                v += max(0.0, 1.5 * (1.0 - x / 5.0))
            steps = int(v)
            if v - steps > bayer(x, y):
                steps += 1
            c = g.get(x, y)
            for _ in range(min(steps, 3)):
                c = DARKEN[c]
            out.set(x, y, c)
    return out


def build_atlas() -> Grid:
    a = Grid(16 * T, 12 * T)
    for mat in range(4):
        for var in range(2):
            for mask in range(16):
                a.blit(wall_tile(mat, var, mask), mask * T, (mat * 2 + var) * T)
    for i in range(16):
        a.blit(floor_tile(i), i * T, 8 * T)
        a.blit(floor_tile(i, debris=True), i * T, 9 * T)
        a.blit(occluded_floor(i), i * T, 10 * T)
    return a
