"""Oggetti di scena della Crosta (ART_DIRECTION par. 8.1) e decalcomanie del pavimento.

Tutto da codice deterministico (Q-21 cat. 2, bozza; nessun modello di immagine, C-28),
solo tinte delle rampe di palette.py. Convenzioni di disegno:
  - luce da in alto a sinistra; ombreggiatura a 4-5 passi per superficie;
  - spostamento di tinta: le ombre scivolano verso la pietra fredda, le luci verso
    l'ambra/sabbia calda; contorno scuro selettivo (la tinta piu' scura della rampa
    del pixel adiacente) e ombra a terra in pietra freddissima;
  - ambra solo per luce/rugine/umano, ciano solo per i cristalli/rifrazioni (P-39).

`props_atlas()`: 128x48 = 8 colonne (codici 4..11 di ChunkData) x 2 righe di 16x24
(riga 0 = variante A, riga 1 = variante B); ancora (8,23). `floor_decals()`: 96x16 =
6 tessere 16x16 (codici 32..37).
"""
from canvas import Grid, Rng, line_pts, bayer
from palette import STONE as S, EARTH as E, AMBER as A, CYAN as C, METAL as M, RAMPS

PROP_W, PROP_H = 16, 24
PROP_COUNT = 8  # codici 4..11
DECAL_COUNT = 6  # codici 32..37

_DARKEST = {c: r[0] for _n, r in RAMPS for c in r}


# ---------------------------------------------------------------- primitive
def _r(g: Grid, x0, y0, x1, y1, c) -> None:
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            g.set(x, y, c)


def _pts(g: Grid, pts, c) -> None:
    for x, y in pts:
        g.set(x, y, c)


def _thick_line(g: Grid, a, b, top, mid, low) -> None:
    """Linea spessa 2 px: bordo alto chiaro, corpo, bordo basso scuro."""
    for (x, y) in line_pts(a[0], a[1], b[0], b[1]):
        g.set(x, y, top)
        g.set(x, y + 1, mid)
        g.set(x, y + 2, low)


def _outline(g: Grid) -> None:
    """Contorno 1 px: tinta piu' scura della rampa del vicino (sopra/sinistra prima)."""
    add = []
    for y in range(g.h):
        for x in range(g.w):
            if g.p[y][x] is not None:
                continue
            for nx, ny in ((x, y + 1), (x + 1, y), (x - 1, y), (x, y - 1)):
                c = g.get(nx, ny)
                if c is not None:
                    add.append((x, y, _DARKEST.get(c, S[0])))
                    break
    for x, y, c in add:
        g.set(x, y, c)


def _ground_shadow(g: Grid, x0: int, x1: int, y: int = 22) -> None:
    """Ombra a terra: ellisse piatta nei pixel ancora vuoti, pietra freddissima."""
    for yy, inset in ((y, 0), (y + 1, 1)):
        for x in range(x0 + inset, x1 - inset + 1):
            if g.get(x, yy) is None:
                g.set(x, yy, S[0] if (x + yy) % 4 else S[1])
    for x in (x0 - 1, x1 + 1):
        if g.get(x, y) is None:
            g.set(x, y, S[1])


def _speckle(g: Grid, rng: Rng, x0, y0, x1, y1, base, col, n: int) -> None:
    """Granulosita: n pixel `col` solo dove c'e' `base`."""
    for _ in range(n):
        x, y = rng.rng(x0, x1), rng.rng(y0, y1)
        if g.get(x, y) == base:
            g.set(x, y, col)


def _pebbles(g: Grid, pts) -> None:
    for x, y in pts:
        if g.get(x, y) is None:
            g.set(x, y, S[3])
            if g.get(x - 1, y) is None:
                g.set(x - 1, y, S[4])


def _rust(g: Grid, rng: Rng, x0, y0, x1, y1, n: int) -> None:
    """Rugine: chiazze ambra scure sul metallo (non sulle luci)."""
    metals = set(M[1:5])
    for _ in range(n):
        x, y = rng.rng(x0, x1), rng.rng(y0, y1)
        if g.get(x, y) in metals:
            g.set(x, y, A[2] if rng.chance(1, 3) else A[1])
            if rng.chance(1, 2) and g.get(x, y + 1) in metals:
                g.set(x, y + 1, A[1])


def _log_columns(g: Grid, x0: int, y0: int, y1: int, w: int = 5) -> None:
    """Tronco/palo verticale `w` px (4 o 5): rimbalzo di luce a sinistra, ombra a destra."""
    cols = {
        5: (E[2], E[5], E[4], E[3], E[1]),
        4: (E[4], E[3], E[2], E[1]),
        3: (E[4], E[3], E[2]),
    }[w]
    for i, c in enumerate(cols):
        _r(g, x0 + i, y0, x0 + i, y1, c)


def _wood_grain(g: Grid, rng: Rng, x0, y0, x1, y1, n: int) -> None:
    """Venature verticali: segmenti scuri/chiari sulle tinte di legno."""
    if y1 - 2 < y0:
        return
    for _ in range(n):
        x = rng.rng(x0, x1)
        y = rng.rng(y0, y1 - 2)
        ln = rng.rng(2, 4)
        c = g.get(x, y)
        if c in (E[3], E[4]):
            dark = E[2] if c == E[3] else E[3]
            for k in range(ln):
                if g.get(x, y + k) == c:
                    g.set(x, y + k, dark)


# ---------------------------------------------------------------- 4: montante
def timber_post(var: int) -> Grid:
    g = Grid(PROP_W, PROP_H)
    rng = Rng(8100 + var)
    if var == 0:
        # montante con piastra di testa, fascia di ferro, base in pietra
        _log_columns(g, 6, 5, 20, 5)
        _wood_grain(g, rng, 6, 6, 10, 19, 10)
        # nodo
        _pts(g, ((8, 14), (9, 14), (8, 15), (9, 15)), E[1])
        g.set(8, 14, E[2])
        g.set(7, 14, E[5])
        # piastra di testa (a trave)
        _r(g, 3, 2, 12, 5, E[3])
        _r(g, 3, 2, 12, 2, E[5])
        _r(g, 3, 3, 12, 3, E[4])
        _r(g, 3, 5, 12, 5, E[2])
        _r(g, 11, 3, 12, 4, E[2])
        g.set(3, 3, E[5])
        g.set(3, 4, E[4])
        _r(g, 6, 6, 10, 6, E[1])  # ombra sotto la piastra
        # fascia di ferro con bulloni
        _r(g, 6, 11, 10, 12, M[3])
        _r(g, 6, 11, 10, 11, M[5])
        _r(g, 6, 12, 10, 12, M[2])
        g.set(7, 11, M[5])
        g.set(9, 12, M[1])
        g.set(10, 11, M[4])
        _rust(g, rng, 6, 11, 10, 12, 4)
        _pts(g, ((9, 13), (9, 14), (10, 13)), A[1])
        # cuneo di bloccaggio e base in pietra
        _r(g, 4, 20, 11, 21, S[3])
        _r(g, 4, 20, 11, 20, S[5])
        _r(g, 4, 21, 11, 21, S[2])
        g.set(4, 20, S[4])
        _pts(g, ((7, 20), (8, 21)), S[2])
        _pts(g, ((5, 19), (10, 19)), E[2])
    else:
        # palo spezzato: cima scheggiata, puntone, schegge a terra
        _log_columns(g, 5, 9, 20, 5)
        _wood_grain(g, rng, 5, 10, 9, 19, 8)
        for i, top in enumerate((7, 5, 8, 6, 9)):  # cima a denti
            cols = (E[2], E[5], E[4], E[3], E[1])
            _r(g, 5 + i, top, 5 + i, 8, cols[i])
        g.set(6, 4, E[5])
        g.set(8, 6, E[4])
        g.set(7, 9, E[1])
        # incrinatura
        _pts(g, ((7, 12), (7, 13), (8, 14), (8, 15)), E[1])
        # puntone a 45 gradi
        _thick_line(g, (10, 19), (13, 14), E[4], E[3], E[2])
        # tavola caduta
        _r(g, 8, 20, 14, 21, E[3])
        _r(g, 8, 20, 14, 20, E[4])
        _r(g, 8, 21, 14, 21, E[2])
        g.set(14, 20, E[5])
        # base in pietra
        _r(g, 3, 20, 8, 21, S[3])
        _r(g, 3, 20, 8, 20, S[5])
        _r(g, 3, 21, 8, 21, S[2])
        _pts(g, ((11, 18), (12, 19)), S[4])
    _outline(g)
    _ground_shadow(g, 3, 13)
    _pebbles(g, ((2, 22), (13, 23)))
    return g


# ---------------------------------------------------------------- 5: telaio
def timber_frame(var: int) -> Grid:
    g = Grid(PROP_W, PROP_H)
    rng = Rng(8200 + var)

    def post(x0, top, bottom):
        _log_columns(g, x0, top, bottom, 4)
        _wood_grain(g, rng, x0, top + 1, x0 + 3, bottom - 1, 5)

    def foot(x0, x1):
        _r(g, x0, 20, x1, 21, S[3])
        _r(g, x0, 20, x1, 20, S[5])
        _r(g, x0, 21, x1, 21, S[2])
        g.set(x0, 20, S[4])

    if var == 0:
        post(1, 6, 19)
        post(11, 6, 19)
        foot(0, 5)
        foot(10, 15)
        # traversa con testate
        _r(g, 0, 2, 15, 6, E[3])
        _r(g, 0, 2, 15, 2, E[5])
        _r(g, 0, 3, 15, 3, E[4])
        _r(g, 0, 5, 15, 5, E[2])
        _r(g, 0, 6, 15, 6, E[1])
        _wood_grain(g, rng, 2, 3, 13, 5, 6)
        _pts(g, ((0, 3), (0, 4)), E[5])
        _pts(g, ((15, 3), (15, 4)), E[2])
        # puntoni a ginocchio
        _thick_line(g, (5, 11), (8, 8), E[4], E[3], E[2])
        _thick_line(g, (10, 11), (7, 8), E[3], E[2], E[1])
        g.set(8, 8, E[4])
        # piastre e bulloni
        for (x, y) in ((1, 7), (14, 7)):
            _r(g, x, y, x + 1, y + 1, M[3])
            g.set(x, y, M[5])
        _pts(g, ((2, 8), (15, 8)), M[1])
        _rust(g, rng, 1, 7, 15, 8, 4)
        # cavo morto appeso
        _pts(g, ((7, 7), (7, 8)), M[1])
    else:
        # telaio crollato a meta': traversa spezzata, montante destro tronco
        post(1, 6, 19)
        foot(0, 5)
        _r(g, 0, 2, 9, 6, E[3])
        _r(g, 0, 2, 9, 2, E[5])
        _r(g, 0, 3, 9, 3, E[4])
        _r(g, 0, 5, 9, 5, E[2])
        _r(g, 0, 6, 9, 6, E[1])
        _pts(g, ((0, 3), (0, 4)), E[5])
        for (x, y) in ((10, 3), (10, 5), (11, 4), (11, 6)):  # scheggia
            g.set(x, y, E[2])
        g.set(10, 2, E[4])
        g.set(10, 4, E[1])
        _thick_line(g, (5, 11), (8, 8), E[4], E[3], E[2])
        # montante tronco
        _log_columns(g, 11, 14, 19, 4)
        for i, top in enumerate((12, 10, 13, 11)):
            _r(g, 11 + i, top, 11 + i, 13, (E[4], E[5], E[3], E[1])[i])
        foot(10, 15)
        # trave caduta di traverso
        _thick_line(g, (6, 20), (15, 17), E[4], E[3], E[2])
        g.set(15, 17, E[5])
        _pts(g, ((8, 15), (9, 16)), S[2])  # polvere
        _pts(g, ((3, 7), (3, 8)), A[1])
        _r(g, 1, 7, 2, 8, M[3])
        g.set(1, 7, M[5])
        g.set(2, 8, M[1])
    _outline(g)
    _ground_shadow(g, 0, 15)
    return g


# ---------------------------------------------------------------- 6: lampada
def _cage_lamp(g: Grid, rng: Rng) -> None:
    """Gabbia con lampadina ambra accesa, centro lampadina circa (8,8)."""
    # alone puntinato (resta fuori dal contorno: lo si scrive prima e lo si lascia)
    halo = ((4, 2), (11, 2), (3, 5), (12, 5), (3, 8), (12, 8), (4, 11), (11, 11),
            (2, 4), (13, 4), (2, 9), (13, 9), (6, 0), (9, 0))
    for x, y in halo:
        g.set(x, y, A[1] if (x + y) % 2 else A[2])
    # gancio e cappello
    _r(g, 7, 0, 8, 2, M[2])
    g.set(7, 0, M[4])
    g.set(8, 1, M[1])
    _r(g, 5, 3, 10, 3, M[4])
    _r(g, 4, 4, 11, 4, M[2])
    g.set(5, 3, M[5])
    g.set(4, 4, M[3])
    # camera: bagliore ambra a gradini
    _r(g, 5, 5, 10, 10, A[3])
    _r(g, 6, 6, 9, 9, A[4])
    _r(g, 7, 7, 8, 8, A[5])
    g.set(7, 7, A[5])
    g.set(6, 6, A[5])
    g.set(9, 9, A[3])
    g.set(5, 5, A[2])
    g.set(10, 5, A[2])
    g.set(5, 10, A[2])
    g.set(10, 10, A[2])
    # barre della gabbia (davanti alla lampadina) e montanti
    _r(g, 4, 5, 4, 10, M[3])
    _r(g, 11, 5, 11, 10, M[1])
    for y in range(5, 11):
        g.set(4, y, M[4] if y % 2 else M[3])
    g.set(6, 5, M[2])
    g.set(9, 5, M[1])
    g.set(6, 10, M[2])
    g.set(9, 10, M[1])
    g.set(7, 10, M[2])
    g.set(8, 10, M[1])
    # fondello
    _r(g, 5, 11, 10, 11, M[2])
    _r(g, 6, 12, 9, 12, M[1])
    g.set(5, 11, M[4])


def lamp(var: int) -> Grid:
    g = Grid(PROP_W, PROP_H)
    rng = Rng(8300 + var)
    _cage_lamp(g, rng)
    if var == 0:
        # asta di ferro, piastra di base, cavo
        _r(g, 7, 13, 8, 20, M[3])
        _r(g, 7, 13, 7, 20, M[4])
        _r(g, 8, 13, 8, 20, M[2])
        _pts(g, ((7, 15), (7, 18)), M[5])
        _r(g, 5, 20, 10, 21, M[3])
        _r(g, 5, 20, 10, 20, M[4])
        _r(g, 5, 21, 10, 21, M[1])
        g.set(5, 20, M[5])
        _pts(g, ((6, 21), (9, 20)), M[5])
        _rust(g, rng, 5, 13, 10, 21, 4)
        # cavo che scende lungo l'asta e prosegue a terra
        _pts(g, ((9, 13), (9, 14), (9, 15), (10, 16), (10, 17), (10, 18)), S[1])
        _pts(g, ((11, 19), (12, 20), (13, 20), (14, 21)), S[1])
        g.set(9, 14, S[4])
    else:
        # lampada su palo di legno con staffa
        _log_columns(g, 6, 13, 20, 4)
        _wood_grain(g, rng, 6, 14, 9, 19, 4)
        _r(g, 6, 13, 9, 13, E[5])
        _r(g, 5, 16, 10, 16, M[3])
        _r(g, 5, 15, 10, 15, M[4])
        g.set(6, 16, M[1])
        g.set(9, 15, M[5])
        _r(g, 4, 20, 11, 21, S[3])
        _r(g, 4, 20, 11, 20, S[5])
        _r(g, 4, 21, 11, 21, S[2])
        _pts(g, ((10, 13), (10, 14), (11, 15)), S[1])
    _outline(g)
    _ground_shadow(g, 4, 11)
    # il contorno non deve spegnere l'alone: ripristina i punti dell'alone vuoti
    return g


# ---------------------------------------------------------------- 7: cassa
def _crate_box(g: Grid, rng: Rng, x0, y0, x1, y1, top_h: int) -> None:
    """Cassa vista dall'alto-frontale: coperchio (top_h righe) + fronte a tavole."""
    # coperchio
    _r(g, x0, y0, x1, y0 + top_h - 1, E[4])
    _r(g, x0, y0, x1, y0, E[5])
    _r(g, x0, y0 + top_h - 1, x1, y0 + top_h - 1, E[3])
    for x in range(x0 + 2, x1 - 1, 4):
        g.set(x, y0 + 1, E[3])
    # fronte
    fy0 = y0 + top_h
    _r(g, x0, fy0, x1, y1, E[3])
    nrows = (y1 - fy0 + 1) // 3
    for k in range(1, nrows + 1):
        yy = fy0 + k * 3 - 1
        if yy < y1:
            _r(g, x0, yy, x1, yy, E[1])
            _r(g, x0 + 1, yy - 1, x1 - 1, yy - 1, E[2])
            if yy - 2 > fy0:
                _r(g, x0 + 1, yy - 2, x1 - 1, yy - 2, E[4])
    _r(g, x0, fy0, x1, fy0, E[2])  # spigolo ombra sotto il coperchio
    _r(g, x0, fy0 + 1, x0, y1, E[4])  # spigolo sinistro luce
    _r(g, x1, fy0 + 1, x1, y1, E[2])
    _r(g, x0, y1, x1, y1, E[1])
    # montanti d'angolo e diagonale
    for (cx0, cx1, hi) in ((x0, x0 + 1, E[4]), (x1 - 1, x1, E[2])):
        _r(g, cx0, fy0 + 1, cx1, y1 - 1, E[3] if hi == E[4] else E[2])
    g.set(x0, fy0 + 1, E[5])
    for (x, y) in line_pts(x0 + 2, y1 - 1, x1 - 2, fy0 + 1):
        if E[1] != g.get(x, y):
            g.set(x, y, E[2])
    # chiodi
    for (x, y) in ((x0 + 1, fy0 + 1), (x1 - 1, fy0 + 1), (x0 + 1, y1 - 1), (x1 - 1, y1 - 1)):
        g.set(x, y, M[4])
    _wood_grain(g, rng, x0 + 2, fy0 + 1, x1 - 2, y1 - 1, 6)


def crate(var: int) -> Grid:
    g = Grid(PROP_W, PROP_H)
    rng = Rng(8400 + var)
    if var == 0:
        _crate_box(g, rng, 2, 8, 13, 21, 3)
        # corda al coperchio
        _pts(g, ((6, 9), (7, 9), (7, 10)), E[5])
    else:
        _crate_box(g, rng, 1, 13, 14, 21, 3)   # base larga
        _crate_box(g, rng, 3, 4, 10, 12, 3)    # cassa piccola sopra
        _pts(g, ((11, 12), (12, 12)), E[1])
        # una tavola del coperchio sollevata
        _r(g, 3, 3, 8, 3, E[5])
        g.set(9, 4, E[4])
    _outline(g)
    _ground_shadow(g, 1, 14)
    _pebbles(g, ((0, 22), (15, 23)))
    return g


# ---------------------------------------------------------------- 8: barile
_BARREL_W = {  # semilarghezza per riga
    7: 3, 8: 4, 9: 4, 10: 5, 11: 5, 12: 5, 13: 5, 14: 5, 15: 5, 16: 5, 17: 5, 18: 5,
    19: 4, 20: 4, 21: 4,
}


def _shaded_cyl(g: Grid, cx2: int, rows: dict, ramp, wood: bool) -> None:
    """Cilindro: `cx2` = doppio del centro, `rows` = {riga: semilarghezza (px interi)}."""
    for y, half in rows.items():
        x0 = (cx2 // 2) - half
        x1 = (cx2 // 2) + half - 1
        w = x1 - x0 + 1
        for x in range(x0, x1 + 1):
            t = (x - x0) / max(1, w - 1)
            if t < 0.12:
                c = ramp[2]
            elif t < 0.34:
                c = ramp[5] if (wood and (x + y) % 5) or not wood else ramp[4]
            elif t < 0.55:
                c = ramp[4]
            elif t < 0.75:
                c = ramp[3]
            elif t < 0.9:
                c = ramp[2]
            else:
                c = ramp[1]
            g.set(x, y, c)


def barrel(var: int) -> Grid:
    g = Grid(PROP_W, PROP_H)
    rng = Rng(8500 + var)
    if var == 0:
        _shaded_cyl(g, 16, _BARREL_W, E, True)
        # doghe: linee scure verticali
        for x in (5, 7, 9, 11):
            for y in range(10, 21):
                if g.get(x, y) in E:
                    g.set(x, y, E[1] if g.get(x, y) in (E[2], E[1]) else E[2])
        # coperchio ellittico
        _r(g, 6, 7, 9, 7, E[5])
        _r(g, 5, 8, 10, 9, E[4])
        _r(g, 6, 9, 9, 9, E[3])
        _pts(g, ((7, 8), (8, 8)), E[2])
        g.set(5, 8, E[5])
        # cerchi di ferro
        for (y, half) in ((11, 5), (12, 5), (18, 5), (19, 4)):
            for x in range(8 - half, 8 + half):
                t = (x - (8 - half)) / (2 * half - 1)
                g.set(x, y, M[3] if y in (11, 18) and t < 0.5 else (M[2] if t < 0.7 else M[1]))
        g.set(5, 11, M[4])
        g.set(5, 18, M[4])
        _rust(g, rng, 3, 11, 12, 19, 5)
        # gocce di colatura
        _pts(g, ((10, 20), (10, 21)), E[1])
    else:
        # fusto metallico con nervature e rugine
        for y in range(7, 22):
            half = 4 if y < 21 else 4
            for x in range(8 - half, 8 + half):
                t = (x - (8 - half)) / (2 * half - 1)
                c = M[2] if t < 0.1 else M[4] if t < 0.3 else M[3] if t < 0.55 else M[2] if t < 0.8 else M[1]
                g.set(x, y, c)
        for y in (10, 11, 16, 17):  # nervature
            for x in range(4, 12):
                c = g.get(x, y)
                g.set(x, y, S[1] if y in (11, 17) else (M[4] if x < 7 else c))
        _r(g, 4, 7, 11, 7, M[4])
        _r(g, 5, 8, 10, 9, M[3])
        _pts(g, ((5, 8), (6, 8)), M[5])
        g.set(9, 8, M[1])
        g.set(7, 8, M[1])
        g.set(8, 8, M[2])  # tappo
        _rust(g, rng, 4, 8, 11, 20, 18)
        for (x, y) in ((9, 13), (9, 14), (10, 19), (10, 20)):
            if g.get(x, y) is not None:
                g.set(x, y, A[1])
        _pts(g, ((5, 14), (5, 15)), A[2])
    _outline(g)
    _ground_shadow(g, 3, 12)
    return g


# ---------------------------------------------------------------- 9: carrello
def _rails(g: Grid, y: int) -> None:
    _r(g, 0, y, 15, y, M[4])
    _r(g, 0, y + 1, 15, y + 1, M[2])
    for x in range(0, 16, 5):
        g.set(x, y, M[5])
    for x0 in (1, 9):  # traversine
        _r(g, x0, y + 2, x0 + 2, y + 2, E[3])
        g.set(x0, y + 2, E[4])


def cart(var: int) -> Grid:
    g = Grid(PROP_W, PROP_H)
    rng = Rng(8600 + var)
    # interno visto dall'alto
    _r(g, 2, 7, 13, 9, S[1])
    _r(g, 3, 7, 12, 7, E[0])
    # carico (variante 1: minerale)
    if var == 1:
        for (x0, y0, x1, y1, c, hi) in ((3, 4, 7, 8, E[3], E[5]), (6, 3, 11, 8, E[4], E[5]),
                                         (9, 5, 13, 8, E[2], E[4])):
            _r(g, x0, y0, x1, y1, c)
            _r(g, x0, y0, x1, y0, hi)
            _r(g, x0, y0, x0, y1, hi)
            _r(g, x1, y0 + 1, x1, y1, E[1])
        _pts(g, ((7, 4), (10, 6)), M[5])
        _pts(g, ((6, 5), (11, 4)), E[5])
    # cassone: leggermente piu' stretto in basso
    for y in range(9, 18):
        inset = (y - 9) // 4
        x0, x1 = 1 + inset, 14 - inset
        for x in range(x0, x1 + 1):
            t = (x - x0) / max(1, x1 - x0)
            c = M[3] if t < 0.12 else M[2] if t < 0.6 else M[1] if t < 0.9 else S[1]
            g.set(x, y, c)
    # bordo superiore
    _r(g, 1, 8, 14, 9, M[3])
    _r(g, 1, 8, 14, 8, M[4])
    _r(g, 1, 9, 14, 9, M[2])
    g.set(2, 8, M[5])
    g.set(14, 8, M[2])
    g.set(14, 9, M[1])
    # nervature verticali e fascia
    for x in (4, 8, 11):
        _r(g, x, 10, x, 16, M[1])
    _r(g, 2, 12, 13, 12, M[2])
    # rivetti
    for x in (2, 5, 9, 13):
        g.set(x, 10, M[4])
    for x in (3, 6, 9, 12):
        g.set(x, 14, M[3])
    for (x0, ylen) in ((3, 4), (6, 6), (10, 3), (12, 5), (2, 2)):  # colature di ruggine
        for k in range(ylen):
            yy = 10 + k
            if g.get(x0, yy) is not None and g.get(x0, yy)[0] < 120:
                g.set(x0, yy, A[2] if k < 2 else A[1])
        if g.get(x0 + 1, 10) is not None:
            g.set(x0 + 1, 10, A[1])
    _rust(g, rng, 1, 9, 14, 17, 14)
    # ruote
    for cx in (4, 11):
        _r(g, cx - 1, 17, cx + 1, 20, M[1])
        _r(g, cx - 2, 18, cx + 2, 19, M[2])
        g.set(cx, 18, M[4])
        g.set(cx, 19, M[3])
        g.set(cx - 2, 18, M[3])
    # attacco
    _pts(g, ((0, 13), (0, 14)), M[2])
    _rails(g, 20)
    _outline(g)
    _ground_shadow(g, 0, 15, 22)
    return g


# ---------------------------------------------------------------- 10: stalagmite
def _spike(g: Grid, rng: Rng, cx: int, tip: int, base: int, wmax: int, lean: int = 0) -> None:
    """Cono di pietra; luce a sinistra, fasce orizzontali scure (strati), cresta."""
    n = base - tip + 1
    for i in range(n):
        y = tip + i
        half = max(0, (wmax * (3 * n * (i + 1) - (i + 1) * (i + 1))) // (2 * n * n))
        shift = lean * (n - 1 - i) // max(1, n - 1)
        x0 = cx + shift - half // 2
        x1 = x0 + half
        w = x1 - x0 + 1
        for x in range(x0, x1 + 1):
            t = (x - x0) / max(1, w - 1) if w > 1 else 0.3
            if w == 1:
                c = S[5]
            elif t < 0.15:
                c = S[5]
            elif t < 0.4:
                c = M[4] if (x + y) % 5 else S[5]
            elif t < 0.65:
                c = M[3]
            elif t < 0.85:
                c = S[4]
            else:
                c = S[3]
            if i % 5 == 4 and w > 2 and t > 0.2:  # fascia di strato
                c = S[3] if c in (M[3], S[4]) else M[3]
            g.set(x, y, c)


def stalagmite(var: int) -> Grid:
    g = Grid(PROP_W, PROP_H)
    rng = Rng(8700 + var)
    if var == 0:
        _spike(g, rng, 3, 14, 21, 4, -1)
        _spike(g, rng, 12, 12, 21, 5, 1)
        _spike(g, rng, 8, 4, 21, 8, 0)
        # lucentezza umida e goccia fredda
        for (x, y) in ((7, 7), (7, 8), (6, 13)):
            if g.get(x, y) is not None:
                g.set(x, y, M[4])
        g.set(8, 4, M[5])
        g.set(8, 5, S[5])
        g.set(2, 14, M[4])
        g.set(8, 3, C[1])  # goccia in caduta dalla volta
        # base: ghiaia
        _r(g, 3, 21, 13, 21, S[2])
        _pts(g, ((5, 21), (10, 21), (12, 21)), S[3])
    else:
        # colonna: stalagmite + stalattite unite nel mezzo, e un moncone spezzato
        _spike(g, rng, 8, 8, 21, 8, 0)
        for y in range(0, 10):  # stalattite dalla volta (verso il basso)
            half = max(1, 4 - y // 2)
            x0 = 8 - half // 2 - 1
            for x in range(x0, x0 + half + 1):
                t = (x - x0) / max(1, half)
                g.set(x, y, S[5] if t < 0.3 else S[4] if t < 0.55 else S[3] if t < 0.8 else S[2])
        _r(g, 7, 8, 9, 12, S[4])
        _r(g, 7, 8, 7, 12, S[5])
        _r(g, 9, 8, 9, 12, S[2])
        _pts(g, ((8, 9), (8, 11)), S[3])
        # moncone spezzato a sinistra
        _r(g, 2, 17, 4, 21, S[3])
        _r(g, 2, 17, 2, 21, S[4])
        _r(g, 4, 17, 4, 21, S[2])
        g.set(2, 17, S[5])
        g.set(3, 16, S[4])
        # frammenti
        _pts(g, ((12, 20), (13, 21)), S[4])
        _pts(g, ((12, 21), (11, 21)), S[2])
        for (x, y) in ((8, 14), (8, 17)):
            g.set(x, y, M[4])
        g.set(8, 8, S[5])
    _outline(g)
    _ground_shadow(g, 2, 14)
    return g


# ---------------------------------------------------------------- 11: rastrelliera
def _pickaxe(g: Grid, x: int, y: int) -> None:
    _pts(g, line_pts(x + 3, y + 10, x + 4, y + 1), E[4])
    _pts(g, line_pts(x + 4, y + 10, x + 5, y + 1), E[2])
    # testa: barra ricurva
    _pts(g, ((x, y + 2), (x + 1, y + 1), (x + 2, y), (x + 3, y), (x + 4, y), (x + 5, y), (x + 6, y),
             (x + 7, y + 1), (x + 8, y + 2)), M[4])
    _pts(g, ((x + 1, y + 2), (x + 2, y + 1), (x + 3, y + 1), (x + 4, y + 1), (x + 5, y + 1),
             (x + 6, y + 1), (x + 7, y + 2)), M[2])
    g.set(x + 3, y, M[5])
    g.set(x, y + 2, M[5])


def tool_rack(var: int) -> Grid:
    g = Grid(PROP_W, PROP_H)
    rng = Rng(8800 + var)
    # tavolato di fondo
    _r(g, 0, 1, 15, 13, E[2])
    for x in (5, 10):
        _r(g, x, 1, x, 13, E[1])
    for x in range(1, 15):
        if x not in (5, 10):
            g.set(x, 1, E[4])
    _r(g, 0, 1, 15, 1, E[4])
    _r(g, 0, 13, 15, 13, E[1])
    _wood_grain(g, rng, 1, 2, 14, 12, 0)
    for (x, y) in ((2, 4), (7, 9), (12, 5), (13, 11), (3, 11)):  # venature chiare
        if g.get(x, y) == E[2]:
            g.set(x, y, E[3])
    # pioli
    for (x, y) in ((3, 3), (8, 3), (13, 3)):
        g.set(x, y, M[5])
    if var == 0:
        # piccone
        _pickaxe(g, 0, 3)
        # pala
        _r(g, 8, 3, 8, 10, E[4])
        _r(g, 9, 3, 9, 10, E[2])
        _r(g, 7, 10, 10, 12, M[3])
        _r(g, 7, 10, 10, 10, M[5])
        _r(g, 10, 11, 10, 12, M[1])
        g.set(8, 12, M[2])
        # martello
        _r(g, 13, 5, 13, 11, E[3])
        _r(g, 12, 4, 15, 5, M[4])
        _r(g, 12, 5, 15, 5, M[2])
        g.set(12, 4, M[5])
        g.set(15, 5, M[1])
    else:
        # sega e cesoia
        _pts(g, line_pts(2, 4, 2, 11), E[4])
        _r(g, 3, 4, 3, 11, E[2])
        _pts(g, ((4, 6), (5, 7), (6, 8), (6, 9), (5, 10), (4, 10)), M[3])
        for k, (x, y) in enumerate(((4, 5), (5, 6), (6, 7), (7, 8), (7, 9), (6, 10), (5, 11), (4, 12))):
            g.set(x, y, M[5] if k % 2 else M[4])
        # lanterna spenta appesa
        _r(g, 10, 4, 13, 5, M[2])
        _r(g, 10, 6, 13, 10, S[2])
        _r(g, 10, 6, 10, 10, M[3])
        _r(g, 13, 6, 13, 10, M[1])
        _r(g, 11, 7, 12, 9, S[1])
        g.set(11, 7, S[3])
        _r(g, 10, 11, 13, 11, M[2])
        _pts(g, ((11, 3), (12, 3)), M[4])
    # banco
    _r(g, 0, 14, 15, 15, E[4])
    _r(g, 0, 14, 15, 14, E[5])
    _r(g, 0, 15, 15, 15, E[3])
    _r(g, 0, 16, 15, 17, E[2])
    _r(g, 0, 17, 15, 17, E[1])
    _r(g, 1, 18, 2, 21, E[3])
    _r(g, 13, 18, 14, 21, E[2])
    _r(g, 1, 18, 1, 21, E[4])
    _r(g, 3, 19, 12, 19, E[1])
    _r(g, 4, 18, 11, 18, E[2])
    _wood_grain(g, rng, 1, 14, 14, 15, 3)
    # oggetti sul banco: morsetto e barattolo
    if var == 0:
        _r(g, 2, 12, 5, 14, M[3])
        _r(g, 2, 12, 5, 12, M[5])
        _r(g, 5, 13, 5, 14, M[1])
        _r(g, 10, 12, 12, 14, S[3])
        _r(g, 10, 12, 12, 12, S[5])
        _r(g, 12, 13, 12, 14, S[1])
    else:
        _r(g, 5, 11, 8, 14, M[3])
        _r(g, 5, 11, 8, 11, M[5])
        _r(g, 8, 12, 8, 14, M[1])
        g.set(6, 12, A[1])
    _outline(g)
    _ground_shadow(g, 0, 15)
    return g


# ---------------------------------------------------------------- atlante props
_BUILDERS = (timber_post, timber_frame, lamp, crate, barrel, cart, stalagmite, tool_rack)


def props_atlas() -> Grid:
    out = Grid(PROP_W * PROP_COUNT, PROP_H * 2)
    for col, fn in enumerate(_BUILDERS):
        for row in range(2):
            out.blit(fn(row), col * PROP_W, row * PROP_H)
    return out


# ---------------------------------------------------------------- decalcomanie
def _decal_rail(horizontal: bool) -> Grid:
    """Rotaia dritta su traversine di legno; i bordi opposti combaciano (ripetibile)."""
    g = Grid(16, 16)
    rng = Rng(8900 + (0 if horizontal else 1))
    # disegno orizzontale in un Grid temporaneo, poi eventuale trasposizione
    t = Grid(16, 16)
    # traversine (periodo 8) alte 12 px, centrate
    for x0 in (1, 9):
        _r(t, x0, 1, x0 + 3, 14, E[3])
        _r(t, x0, 1, x0, 14, E[4])
        _r(t, x0 + 3, 1, x0 + 3, 14, E[2])
        _r(t, x0, 1, x0 + 3, 1, E[5])
        _r(t, x0, 14, x0 + 3, 14, E[1])
        _pts(t, ((x0 + 1, 3), (x0 + 2, 8), (x0 + 1, 12)), E[2])
    # rotaie (due, continue): testa chiara, anima, ombra
    for y0 in (4, 10):
        _r(t, 0, y0, 15, y0, M[3])
        _r(t, 0, y0 + 1, 15, y0 + 1, M[2])
        _r(t, 0, y0 + 2, 15, y0 + 2, M[1])
        _r(t, 0, y0 + 3, 15, y0 + 3, S[0])
        for x in (4, 12):  # luccichio sulla testa del binario
            t.set(x, y0, M[4])
        for x in (2, 10):  # chiodi di fissaggio
            t.set(x, y0 + 1, M[4])
            t.set(x + 1, y0 + 1, M[1])
        for x in range(0, 16):
            if (x * 7 + y0) % 9 == 0:
                t.set(x, y0 + 1, A[2])
            if (x * 5 + y0) % 13 == 0:
                t.set(x, y0, A[3])
    # ballast: ghiaia tra le traversine
    for _ in range(14):
        x, y = rng.rint(16), rng.rng(0, 15)
        if t.get(x, y) is None and (y < 1 or y > 14 or 4 < x < 9 or x > 12) and 0 < x < 15:
            t.set(x, y, S[3] if rng.chance(1, 2) else S[2])
    if horizontal:
        return t
    for y in range(16):
        for x in range(16):
            g.set(y, x, t.p[y][x])
    return g


def _decal_planks() -> Grid:
    g = Grid(16, 16)
    rng = Rng(8910)
    joints = (5, 12, 2, 9)  # sfalsamento dei giunti per tavola
    for k in range(4):
        y0 = k * 4
        _r(g, 0, y0, 15, y0 + 2, E[3])
        _r(g, 0, y0, 15, y0, E[4])
        _r(g, 0, y0 + 2, 15, y0 + 2, E[2])
        _r(g, 0, y0 + 3, 15, y0 + 3, E[0])
        j = joints[k]
        _r(g, j, y0, j, y0 + 3, E[0])
        _r(g, j - 1, y0, j - 1, y0 + 1, E[5])
        g.set((j + 8) % 16, y0 + 1, E[2])
        g.set((j + 6) % 16, y0 + 1, M[3])  # chiodo
        g.set((j + 2) % 16, y0 + 1, M[3])
        for _ in range(4):
            x = rng.rint(16)
            if g.get(x, y0 + 1) == E[3]:
                g.set(x, y0 + 1, E[2] if rng.chance(1, 2) else E[4])
    # usura: qualche pixel mancante a un bordo (trasparente) e una scheggia
    for (x, y) in ((0, 15), (1, 15), (15, 0), (7, 3)):
        g.set(x, y, None)
    g.set(7, 11, E[1])
    return g


def _decal_puddle() -> Grid:
    """Pozzanghera: macchia irregolare scura con riflessi freddi; bordo umido chiaro."""
    g = Grid(16, 16)
    rng = Rng(8920)
    cx, cy = 7.5, 8.0
    for y in range(16):
        for x in range(16):
            dx = (x - cx) / 7.4
            dy = (y - cy) / 5.0
            wob = 0.16 * (((x * 3 + y * 5) % 7) / 6.0 - 0.5) + 0.12 * (((x + 2 * y) % 5) / 4.0 - 0.5)
            d = dx * dx + dy * dy + wob
            if d >= 1.0:
                continue
            if d > 0.78:
                c = S[2]                       # sponda bagnata
            elif d > 0.55:
                c = S[1]
            else:
                c = S[0] if (x + y) % 3 else S[1]
            g.set(x, y, c)
    # sponda illuminata in basso-destra (riflette la volta) e a sinistra
    for y in range(16):
        for x in range(16):
            c = g.get(x, y)
            if c == S[2] and (y > cy or x < 4):
                g.set(x, y, S[4] if (x + y) % 2 else S[3])
    # riflessi: tratti orizzontali freddi
    for (x0, y, n, c) in ((4, 6, 4, M[4]), (9, 7, 2, M[5]), (3, 9, 3, C[2]), (7, 10, 4, C[1]), (5, 8, 2, M[3])):
        for x in range(x0, x0 + n):
            if g.get(x, y) in (S[0], S[1]):
                g.set(x, y, c)
    for (x, y) in ((6, 6), (10, 9)):
        if g.get(x, y) is not None:
            g.set(x, y, C[4])
    # gocce attorno
    _pts(g, ((1, 12), (14, 4)), S[2])
    _pts(g, ((13, 12),), S[3])
    return g


def _decal_cable() -> Grid:
    """Cavo isolato posato con una leggera curva e due graffe; estremi a y=8 (ripetibile)."""
    g = Grid(16, 16)
    ys = (8, 8, 9, 9, 10, 10, 10, 10, 10, 10, 9, 9, 8, 8, 8, 8)
    for x, y in enumerate(ys):
        g.set(x, y, S[4] if False else M[2])      # guaina: dorso chiaro
        g.set(x, y + 1, S[1])                      # corpo
        g.set(x, y + 2, S[0])                      # ombra
    for x in (3, 4):
        g.set(x, ys[x] - 1, S[1])
    # graffe metalliche
    for x0 in (2, 11):
        y = ys[x0]
        _r(g, x0, y - 1, x0 + 1, y + 2, M[3])
        g.set(x0, y - 1, M[5])
        g.set(x0 + 1, y + 2, M[1])
        g.set(x0, y, M[4])
    # tratto di guaina consumata (rame a vista) e nodo
    g.set(7, 10, A[3])
    g.set(8, 10, A[2])
    return g


def _decal_soot() -> Grid:
    """Macchia di fuliggine: nucleo scuro e bordo a dither (alpha 0/255)."""
    g = Grid(16, 16)
    rng = Rng(8930)
    cx, cy = 7.0, 8.0
    for y in range(16):
        for x in range(16):
            dx = (x - cx) / 7.0
            dy = (y - cy) / 6.0
            wob = 0.18 * (((x * 5 + y * 3) % 9) / 8.0 - 0.5)
            d = dx * dx + dy * dy + wob
            if d >= 1.0:
                continue
            f = 1.0 - d  # 0..1 verso il centro
            if f > bayer(x, y) * 0.9:
                g.set(x, y, S[0] if f > 0.5 else (S[1] if f > 0.28 else S[2]))
    for _ in range(7):  # cenere/braci spente
        x, y = rng.rng(3, 12), rng.rng(4, 12)
        if g.get(x, y) is not None:
            g.set(x, y, E[1] if rng.chance(1, 2) else S[3])
    return g


def floor_decals() -> Grid:
    out = Grid(16 * DECAL_COUNT, 16)
    for i, t in enumerate((_decal_rail(True), _decal_rail(False), _decal_planks(), _decal_puddle(),
                           _decal_cable(), _decal_soot())):
        out.blit(t, i * 16, 0)
    return out
