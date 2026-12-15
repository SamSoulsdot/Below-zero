"""Oggetti interagibili e scenografia aggiuntiva (codici decor 12..23 e varianti usate 44..49).

Tutto da codice deterministico (Q-21 cat. 2, bozza; nessun modello di immagine, C-28), solo tinte
delle rampe di palette.py, stesse convenzioni di props_crosta.py (luce da in alto a sinistra,
contorno scuro selettivo, ombra a terra). Oggetti fisici e neutri: nessuna scritta, nessun segno
che implichi persone, eventi o origini (protezione narrativa N-01..N-15).

`objects_sheet()`: 192x48 = 12 colonne (codici 12..23) x 2 righe di tessere 16x24, ancora (8,23).
  - colonne 0..5 (12..17): riga 0 = oggetto intatto; riga 1 = variante «usata» (codice + 32):
    cassa aperta, colonnina scarica, armadietto vuoto, lampada ACCESA, (col. 4 reperto raccolto:
    tessera vuota, nessuno sprite), (col. 5 terminale: mai usato, tessera vuota);
  - colonne 6..11 (18..23): scenografia, riga 0 = variante A, riga 1 = variante B.
`objects_glow_sheet()`: stessa geometria; solo i pixel emissivi (spie, schermo, brillii,
cristalli), disegnati sopra lo sprite con materiale non illuminato.
"""
from canvas import Grid, Rng, line_pts
from palette import STONE as S, EARTH as E, AMBER as A, CYAN as C, METAL as M
from props_crosta import (PROP_W, PROP_H, _r, _pts, _outline, _ground_shadow, _rust, _pebbles,
                          _wood_grain, _thick_line)

OBJECT_COUNT = 12  # codici 12..23
EMPTY_TILES = ((4, 1), (5, 1))  # (colonna, riga) volutamente vuote: reperto raccolto, terminale


class _Sprite:
    """Coppia di griglie: sprite completo e solo pixel emissivi."""

    def __init__(self) -> None:
        self.g = Grid(PROP_W, PROP_H)
        self.em = Grid(PROP_W, PROP_H)

    def glow(self, x: int, y: int, c) -> None:
        """Pixel emissivo: finisce sia nello sprite sia nello strato luminoso."""
        self.g.set(x, y, c)
        self.em.set(x, y, c)

    def glow_pts(self, pts, c) -> None:
        for x, y in pts:
            self.glow(x, y, c)

    def glow_rect(self, x0, y0, x1, y1, c) -> None:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.glow(x, y, c)


def _shade_cols(g: Grid, x0: int, x1: int, y0: int, y1: int, cols) -> None:
    """Riempie un rettangolo con colonne di tinte: `cols` = (sinistra..destra) distribuite."""
    w = x1 - x0 + 1
    n = len(cols)
    for i in range(w):
        c = cols[min(n - 1, i * n // w)]
        _r(g, x0 + i, y0, x0 + i, y1, c)


# ---------------------------------------------------------------- 12: cassa di rifornimenti
def supply_crate(opened: bool) -> _Sprite:
    sp = _Sprite()
    g = sp.g
    rng = Rng(9100 + (1 if opened else 0))
    # fronte della cassa (metallo freddo, spigoli rinforzati)
    _shade_cols(g, 1, 14, 13, 21, (M[2], M[2], M[1], M[1], M[1], S[1]))
    _r(g, 1, 13, 14, 13, M[3])        # filo alto del fronte
    _r(g, 1, 21, 14, 21, M[1])
    _r(g, 1, 14, 2, 20, M[2])         # montanti d'angolo
    _r(g, 13, 14, 14, 20, S[1])
    _r(g, 1, 14, 1, 20, M[3])
    # fascia di avvertimento (ambra scura a strisce diagonali)
    for x in range(3, 13):
        g.set(x, 17, A[2] if (x // 2) % 2 == 0 else S[1])
        g.set(x, 18, A[1] if (x // 2) % 2 == 0 else S[0])
    _r(g, 3, 16, 12, 16, M[3])
    _r(g, 3, 19, 12, 19, S[0])
    # chiusura centrale e sigillo
    _r(g, 6, 14, 9, 16, M[3])
    _r(g, 6, 14, 9, 14, M[4])
    _r(g, 9, 15, 9, 16, M[1])
    g.set(7, 15, A[2])
    g.set(8, 15, A[1])
    # rivetti
    _pts(g, ((2, 15), (13, 15), (2, 20), (13, 20)), M[4])
    if not opened:
        # coperchio: piano superiore, cerniera, bordo
        _r(g, 1, 8, 14, 12, M[2])
        _r(g, 1, 8, 14, 8, M[4])
        _r(g, 1, 12, 14, 12, M[1])
        _r(g, 1, 9, 1, 12, M[3])
        _r(g, 14, 9, 14, 12, S[1])
        for x in range(3, 13, 3):     # nervature del coperchio
            _r(g, x, 10, x, 11, M[2])
        _r(g, 6, 8, 9, 12, M[3])      # cinghia sopra la chiusura
        _r(g, 6, 8, 6, 12, M[4])
        _r(g, 9, 8, 9, 12, M[1])
        g.set(7, 10, A[2])
        _rust(g, rng, 1, 13, 14, 21, 2)
    else:
        # coperchio sollevato contro la parete: faccia interna scura inclinata
        _r(g, 2, 3, 13, 8, M[1])
        _r(g, 2, 3, 13, 3, M[4])
        _r(g, 2, 3, 2, 8, M[3])
        _r(g, 13, 4, 13, 8, S[1])
        _r(g, 3, 5, 12, 7, M[2])
        _r(g, 3, 5, 12, 5, M[1])
        _pts(g, ((5, 6), (6, 6), (9, 7), (10, 7)), M[3])
        _r(g, 3, 8, 12, 8, S[0])
        # apertura: interno scuro e bordo
        _r(g, 1, 9, 14, 12, S[1])
        _r(g, 2, 9, 13, 11, S[0])
        _r(g, 1, 9, 14, 9, M[4])
        _r(g, 1, 9, 1, 12, M[3])
        _r(g, 14, 9, 14, 12, M[1])
        _r(g, 2, 12, 13, 12, M[2])
        _pts(g, ((4, 11), (5, 11), (6, 10), (10, 11), (11, 11)), S[2])   # fondo vuoto con residui
        _pts(g, ((8, 10), (9, 10)), E[1])
        _rust(g, rng, 1, 13, 14, 21, 2)
    _outline(g)
    _ground_shadow(g, 1, 14)
    _pebbles(g, ((0, 22), (15, 23)))
    return sp


# ---------------------------------------------------------------- 13: colonnina di carica
def cell_rack(spent: bool) -> _Sprite:
    sp = _Sprite()
    g = sp.g
    # corpo alto e stretto
    _shade_cols(g, 4, 11, 5, 21, (M[3], M[3], M[2], M[2], M[2], M[1], M[1], M[1]))
    _r(g, 4, 5, 4, 21, M[4])
    _r(g, 3, 3, 12, 4, M[3])            # testata
    _r(g, 3, 3, 12, 3, M[5])
    _r(g, 3, 4, 12, 4, M[2])
    _r(g, 11, 3, 12, 4, M[1])
    for x in (5, 7, 9):                  # feritoie di sfiato
        _pts(g, ((x, 5), (x + 1, 5)), S[0])
    # alloggiamenti delle celle (3), cornice incassata
    _r(g, 5, 7, 10, 18, S[0])
    _r(g, 5, 7, 10, 7, M[1])
    _r(g, 10, 8, 10, 18, M[4])           # bordo luce
    for k, y in enumerate((8, 12, 16)):
        _r(g, 6, y, 9, y + 2, S[1])
        if spent:
            _r(g, 6, y, 9, y, S[2])
            _pts(g, ((6, y + 1), (9, y + 1)), S[2])
            g.set(7, y + 1, C[0])
        else:
            sp.glow_rect(6, y + 1, 9, y + 2, C[3])
            sp.glow_rect(6, y, 9, y, C[4])
            sp.glow_pts(((6, y + 2), (9, y + 2)), C[2])
    # spia di stato in testata
    if spent:
        g.set(7, 4, C[0])
        g.set(8, 4, C[1])
    else:
        sp.glow_pts(((7, 4), (8, 4)), C[5])
        sp.glow_pts(((7, 3), (8, 3)), C[4])
    # fascia di avvertimento e piastra di base
    for x in range(4, 12):
        g.set(x, 19, A[2] if (x // 2) % 2 == 0 else S[1])
    _r(g, 3, 20, 12, 21, M[2])
    _r(g, 3, 20, 12, 20, M[4])
    _r(g, 3, 21, 12, 21, M[1])
    # cavo che esce a terra
    _pts(g, ((12, 18), (13, 19), (13, 20), (14, 21)), S[2])
    _pts(g, ((12, 19), (13, 21)), S[1])
    _outline(g)
    _ground_shadow(g, 3, 14)
    return sp


# ---------------------------------------------------------------- 14: armadietto di soccorso
def aid_locker(empty: bool) -> _Sprite:
    sp = _Sprite()
    g = sp.g
    # scocca
    _shade_cols(g, 3, 12, 4, 21, (M[3], M[3], M[2], M[2], M[2], M[2], M[1], M[1], M[1], S[2]))
    _r(g, 3, 4, 12, 4, M[5])
    _r(g, 3, 5, 12, 5, M[3])
    _r(g, 3, 4, 3, 21, M[4])
    _r(g, 3, 21, 12, 21, M[1])
    if not empty:
        # anta con bordo smussato
        _r(g, 4, 6, 11, 20, M[2])
        _r(g, 4, 6, 11, 6, M[4])
        _r(g, 4, 6, 4, 20, M[4])
        _r(g, 11, 7, 11, 20, M[1])
        _r(g, 5, 20, 11, 20, M[1])
        # feritoie
        for y in (8, 10):
            _r(g, 6, y, 9, y, S[0])
            _r(g, 6, y + 1, 9, y + 1, M[3])
        # targhetta turchese con croce geometrica neutra
        _r(g, 5, 12, 10, 17, C[2])
        _r(g, 5, 12, 10, 12, C[3])
        _r(g, 5, 17, 10, 17, C[1])
        _r(g, 10, 13, 10, 16, C[1])
        _r(g, 7, 13, 8, 16, M[5])
        _r(g, 6, 14, 9, 15, M[5])
        g.set(8, 16, M[4])
        g.set(9, 15, M[4])
        # maniglia e serratura
        _r(g, 10, 18, 10, 19, M[5])
        g.set(5, 19, S[0])
    else:
        # anta aperta verso destra, interno scuro con ripiani vuoti
        _r(g, 4, 6, 9, 20, S[0])
        _r(g, 4, 6, 9, 6, M[1])
        _r(g, 4, 6, 4, 20, S[1])
        for y in (10, 14, 18):
            _r(g, 4, y, 9, y, M[2])
            _r(g, 4, y + 1, 9, y + 1, S[1])
        _pts(g, ((6, 9), (7, 13), (5, 17)), S[2])
        # anta spalancata: listello sottile
        _r(g, 10, 5, 12, 21, M[1])
        _r(g, 10, 6, 10, 20, M[3])
        _r(g, 11, 6, 11, 20, M[2])
        _r(g, 10, 5, 12, 5, M[4])
        _r(g, 10, 12, 11, 17, C[2])
        _r(g, 10, 12, 11, 12, C[3])
        _pts(g, ((10, 14), (10, 15)), M[5])
    _outline(g)
    _ground_shadow(g, 2, 13)
    return sp


# ---------------------------------------------------------------- 15: lampada di servizio
def service_lamp(lit: bool) -> _Sprite:
    sp = _Sprite()
    g = sp.g
    if lit:
        halo = ((3, 3), (12, 3), (2, 6), (13, 6), (3, 9), (12, 9), (5, 0), (10, 0), (1, 4), (14, 4),
                (1, 8), (14, 8), (4, 12), (11, 12), (7, 0), (8, 0))
        for x, y in halo:
            g.set(x, y, A[2] if (x + y) % 2 else A[1])
    # asta su base larga
    _r(g, 7, 11, 8, 20, M[3])
    _r(g, 7, 11, 7, 20, M[4])
    _r(g, 8, 11, 8, 20, M[2])
    _pts(g, ((7, 14), (7, 17)), M[5])
    _r(g, 4, 20, 11, 21, M[2])
    _r(g, 4, 20, 11, 20, M[4])
    _r(g, 4, 21, 11, 21, M[1])
    g.set(4, 20, M[5])
    # scatola della batteria a lato
    _r(g, 10, 16, 13, 20, M[1])
    _r(g, 10, 16, 13, 16, M[3])
    _r(g, 10, 17, 10, 20, M[2])
    g.set(12, 18, A[3] if lit else A[1])
    _pts(g, ((9, 15), (9, 14), (9, 13), (9, 12)), S[1])      # cavo verso la lanterna
    # staffa e lanterna: cappello, telaio, vetro
    _r(g, 7, 1, 8, 2, M[2])
    g.set(7, 1, M[4])
    _r(g, 4, 3, 11, 4, M[2])
    _r(g, 4, 3, 11, 3, M[4])
    _r(g, 4, 4, 11, 4, M[1])
    g.set(4, 3, M[5])
    if lit:
        _r(g, 5, 5, 10, 10, A[3])
        _r(g, 6, 6, 9, 9, A[4])
        _r(g, 7, 7, 8, 8, A[5])
        _pts(g, ((5, 5), (10, 5), (5, 10), (10, 10)), A[2])
    else:
        _r(g, 5, 5, 10, 10, S[1])
        _r(g, 6, 6, 9, 9, S[0])
        _pts(g, ((6, 6), (7, 6), (6, 7)), S[3])           # riflesso freddo sul vetro spento
        g.set(9, 9, S[2])
        g.set(8, 8, S[1])
    # montanti del telaio sopra il vetro
    _r(g, 4, 5, 4, 10, M[3])
    _r(g, 11, 5, 11, 10, M[1])
    g.set(4, 5, M[4])
    _r(g, 4, 11, 11, 11, M[2])
    _r(g, 5, 12, 10, 12, M[1])
    g.set(4, 11, M[4])
    _outline(g)
    _ground_shadow(g, 4, 13)
    return sp


# ---------------------------------------------------------------- 16: reperto a terra
def find_item() -> _Sprite:
    sp = _Sprite()
    g = sp.g
    # frammento metallico irregolare, con una faccia cristallina
    rows = {15: (6, 8), 16: (5, 10), 17: (4, 11), 18: (3, 12), 19: (3, 12), 20: (4, 11), 21: (6, 10)}
    for y, (x0, x1) in rows.items():
        n = x1 - x0 + 1
        for i in range(n):
            t = i / max(1, n - 1)
            g.set(x0 + i, y, M[4] if t < 0.25 else M[3] if t < 0.55 else M[2] if t < 0.85 else M[1])
    _r(g, 6, 15, 8, 15, M[5])
    _r(g, 5, 16, 7, 16, M[5])
    _pts(g, ((4, 17), (3, 18), (3, 19)), M[5])
    # faccia cristallina turchese incastonata
    _r(g, 6, 17, 9, 19, C[2])
    _pts(g, ((6, 17), (7, 17), (6, 18)), C[3])
    _pts(g, ((9, 19), (8, 19)), C[1])
    sp.glow_pts(((7, 18),), C[4])
    # scheggia a lato
    _pts(g, ((12, 21), (13, 21), (13, 20)), M[2])
    _pts(g, ((1, 21), (2, 21)), M[1])
    _outline(g)
    _ground_shadow(g, 3, 13)
    # brillio sottile: piccola croce, solo emissivo
    sp.glow_pts(((10, 13), (10, 15), (9, 14), (11, 14)), C[3])
    sp.glow(10, 14, C[5])
    return sp


# ---------------------------------------------------------------- 17: terminale
def terminal() -> _Sprite:
    sp = _Sprite()
    g = sp.g
    # armadio-base
    _shade_cols(g, 2, 13, 15, 21, (M[3], M[2], M[2], M[2], M[2], M[1]))
    _r(g, 2, 15, 13, 15, M[4])
    _r(g, 2, 21, 13, 21, M[1])
    _r(g, 2, 15, 2, 21, M[4])
    _r(g, 4, 17, 11, 20, M[1])
    _r(g, 4, 17, 11, 17, S[0])
    for x in (5, 7, 9):                  # feritoie di aerazione
        _r(g, x, 18, x, 19, S[0])
    # tastiera: piano inclinato con tasti
    _r(g, 1, 11, 14, 14, M[3])
    _r(g, 1, 11, 14, 11, M[5])
    _r(g, 1, 14, 14, 14, M[1])
    _r(g, 14, 12, 14, 13, M[1])
    for y in (12, 13):
        for x in range(3, 13):
            g.set(x, y, M[4] if (x + y) % 2 == 0 else M[1])
    _r(g, 3, 12, 12, 12, M[4])
    _pts(g, ((6, 12), (7, 12), (8, 12), (9, 12)), M[5])
    # alloggiamento dello schermo
    _r(g, 2, 2, 13, 10, M[3])
    _r(g, 2, 2, 13, 2, M[5])
    _r(g, 2, 2, 2, 10, M[4])
    _r(g, 13, 3, 13, 10, M[1])
    _r(g, 3, 10, 12, 10, M[1])
    # schermo ciano con righe e barre astratte
    _r(g, 4, 3, 11, 9, S[0])
    sp.glow_rect(4, 3, 11, 9, C[1])
    for y in (4, 6, 8):
        sp.glow_rect(4, y, 11, y, C[2])
    sp.glow_rect(5, 4, 8, 4, C[4])
    sp.glow_rect(5, 6, 10, 6, C[3])
    sp.glow_rect(5, 8, 7, 8, C[4])
    sp.glow_pts(((4, 3), (5, 3)), C[5])
    sp.glow_pts(((11, 9),), C[0])
    # spie ambra attorno (basse, non lampada)
    sp.glow_pts(((3, 11), (12, 11)), A[3])
    sp.glow_pts(((3, 10), (12, 10)), A[2])
    _r(g, 3, 15, 12, 15, A[1])
    _outline(g)
    _ground_shadow(g, 1, 14)
    return sp


# ---------------------------------------------------------------- scenografia 18..23
_CRYSTAL_COLS = {  # larghezza -> tinte da sinistra a destra
    2: (C[4], C[2]),
    3: (C[4], C[3], C[2]),
    4: (C[4], C[3], C[3], C[2]),
    5: (C[5], C[4], C[3], C[2], C[1]),
}


def _crystal_prism(sp: _Sprite, cx: int, tip: int, base: int, width: int, lean: int = 0) -> None:
    """Prisma di cristallo emissivo: punta a 1 px, corpo largo `width`, inclinazione `lean`."""
    n = base - tip + 1
    cols = _CRYSTAL_COLS[width]
    for i in range(n):
        y = tip + i
        span = min(width, 1 + i // 2 + (1 if i > 0 else 0))
        shift = lean * (n - 1 - i) // max(1, n - 1)
        x0 = cx + shift - span // 2
        for k in range(span):
            c = cols[k * len(cols) // span]
            if i < 2:
                c = C[5] if k == 0 else C[4]
            sp.glow(x0 + k, y, c)
        if i % 3 == 2 and span >= 3:       # riflesso lungo la faccia chiara
            sp.glow(x0 + 1, y, C[5])


def _rock_mound(g: Grid, x0: int, x1: int, top: int) -> None:
    """Rialzo di roccia (3 righe) alla base di un grappolo."""
    for y in range(top, 22):
        inset = max(0, top + 2 - y)
        for x in range(x0 + inset, x1 - inset + 1):
            t = (x - x0) / max(1, x1 - x0)
            g.set(x, y, S[5] if t < 0.2 else M[3] if t < 0.4 and y == top else S[4] if t < 0.55 else S[3] if t < 0.8 else S[2])
    _pts(g, ((x0 + 3, top), (x0 + 7, top + 1)), S[1])


def crystal_cluster(var: int) -> _Sprite:
    sp = _Sprite()
    g = sp.g
    _rock_mound(g, 1, 14, 19)
    if var == 0:
        _crystal_prism(sp, 8, 1, 20, 5)
        _crystal_prism(sp, 4, 8, 21, 4, -1)
        _crystal_prism(sp, 12, 6, 21, 4, 1)
        _crystal_prism(sp, 6, 13, 21, 3)
        _crystal_prism(sp, 10, 14, 21, 3)
    else:
        _crystal_prism(sp, 6, 5, 21, 5, -2)
        _crystal_prism(sp, 11, 8, 21, 4, 2)
        _crystal_prism(sp, 3, 13, 21, 3, -1)
        _crystal_prism(sp, 9, 12, 21, 3)
        _crystal_prism(sp, 13, 14, 21, 2, 1)
    _outline(g)
    _ground_shadow(g, 1, 14)
    return sp


def _basalt(g: Grid, x0: int, x1: int, top: int, base: int = 21, chip: int = 0) -> None:
    """Prisma di basalto: cima scheggiata, facce a tre tinte, giunti orizzontali."""
    w = x1 - x0 + 1
    cols = (S[5], S[4], S[3], S[2]) if w >= 4 else (S[4], S[3], S[2])
    _shade_cols(g, x0, x1, top, base, cols)
    _r(g, x0, top, x1, top, M[3])
    _r(g, x0, top + 1, x1, top + 1, S[5])
    # cima obliqua: toglie un angolo e lo sostituisce con un facetta chiara
    for k in range(2):
        g.set(x1 - k, top + (0 if chip else 1) - (1 if chip else 0) + k, None)
    g.set(x1 - 2, top + 1, M[4])
    y = top + 5
    while y < base - 1:
        _r(g, x0 + 1, y, x1, y, S[1])
        _pts(g, ((x0, y - 1),), S[3])
        y += 5 if (y - top) % 2 else 4


def basalt_columns(var: int) -> _Sprite:
    sp = _Sprite()
    g = sp.g
    if var == 0:
        _basalt(g, 1, 4, 9, 21, 1)
        _basalt(g, 6, 10, 2)
        _basalt(g, 11, 14, 12, 21, 1)
        _pts(g, ((8, 8), (8, 9), (9, 14)), M[4])
    else:
        _basalt(g, 2, 6, 4)
        _basalt(g, 8, 12, 11)
        # sezione caduta di traverso
        _r(g, 9, 19, 15, 21, S[3])
        _r(g, 9, 19, 15, 19, S[5])
        _r(g, 9, 21, 15, 21, S[1])
        _pts(g, ((9, 20), (10, 20)), M[3])
        _pts(g, ((6, 16), (7, 17), (7, 18)), S[1])
    _outline(g)
    _ground_shadow(g, 1, 14)
    _pebbles(g, ((0, 22), (15, 23)))
    return sp


def _beam(g: Grid, x0: int, x1: int, y: int, rng: Rng, end_left: bool = True) -> None:
    """Trave squadrata orizzontale alta 3 px, con testa a fibre su un lato."""
    _r(g, x0, y, x1, y, E[5])
    _r(g, x0, y + 1, x1, y + 1, E[4])
    _r(g, x0, y + 2, x1, y + 2, E[2])
    for _ in range(3):
        gx = rng.rng(x0 + 2, x1 - 1)
        if g.get(gx, y + 1) == E[4]:
            g.set(gx, y + 1, E[3])
            g.set(gx + 1, y + 1, E[3])
    ex = x0 if end_left else x1
    _r(g, ex, y, ex + (1 if end_left else -1), y + 2, E[3])
    g.set(ex + (1 if end_left else -1), y + 1, E[1])
    g.set(ex, y, E[5])
    _pts(g, ((x1 if end_left else x0, y + 2),), E[1])


def beam_pile(var: int) -> _Sprite:
    sp = _Sprite()
    g = sp.g
    rng = Rng(9300 + var)
    if var == 0:
        for k, (x0, x1) in enumerate(((0, 11), (3, 15), (1, 12))):
            _beam(g, x0, x1, 18 - k * 3 if k else 19, rng, k != 1)
        _beam(g, 2, 10, 13, rng, True)
        _beam(g, 4, 15, 10, rng, False)
        _r(g, 13, 19, 15, 21, E[2])        # traversina d'appoggio
        _r(g, 13, 19, 15, 19, E[3])
        _pts(g, ((1, 22), (14, 22)), S[3])
    else:
        # assi appoggiate alla parete, parallele, e una trave a terra
        for k, (xb, xt, top) in enumerate(((2, 4, 3), (6, 7, 2), (10, 10, 6))):
            for y in range(top, 21):
                x = xb + (xt - xb) * (20 - y) // (20 - top)
                _r(g, x, y, x, y, E[5])
                _r(g, x + 1, y, x + 2, y, E[4] if k != 2 else E[3])
                _r(g, x + 3, y, x + 3, y, E[2])
            _pts(g, ((xt, top), (xt + 1, top), (xt + 2, top)), E[3])
            _pts(g, ((xt + 1, top + 1),), E[1])
        _beam(g, 0, 14, 19, rng, True)
        _r(g, 12, 20, 15, 21, S[3])
        _pts(g, ((1, 21),), S[2])
    _outline(g)
    _ground_shadow(g, 0, 15)
    return sp


def tank(var: int) -> _Sprite:
    sp = _Sprite()
    g = sp.g
    rng = Rng(9400 + var)

    def cyl(x0, x1, y0, y1):
        w = x1 - x0 + 1
        cols = (M[3], M[4], M[4], M[3], M[2], M[2], M[1])
        for i in range(w):
            c = cols[min(len(cols) - 1, i * len(cols) // w)]
            _r(g, x0 + i, y0, x0 + i, y1, c)

    if var == 0:
        cyl(3, 12, 4, 21)
        _r(g, 4, 3, 11, 3, M[3])           # calotta
        _r(g, 5, 2, 10, 2, M[4])
        _r(g, 7, 2, 8, 2, M[5])
        for y in (8, 16):                  # fasce di rinforzo
            _r(g, 3, y, 12, y, M[1])
            _r(g, 3, y + 1, 12, y + 1, M[2])
            _pts(g, ((4, y), (7, y), (10, y)), M[5])
        # manometro
        _r(g, 6, 11, 9, 14, M[5])
        _r(g, 7, 12, 8, 13, S[0])
        g.set(8, 12, A[2])
        _r(g, 5, 11, 5, 14, M[1])
        # tubo di sfogo sul lato
        _r(g, 12, 6, 14, 7, M[3])
        _r(g, 13, 7, 14, 12, M[2])
        g.set(14, 6, M[5])
        _rust(g, rng, 3, 4, 12, 21, 9)
        _pts(g, ((10, 18), (10, 19), (10, 20)), A[1])
    else:
        # serbatoio basso su gambe, con ruota di valvola
        cyl(2, 13, 9, 17)
        _r(g, 3, 8, 12, 8, M[3])
        _r(g, 5, 7, 10, 7, M[4])
        _r(g, 2, 13, 13, 13, M[1])
        _pts(g, ((3, 13), (7, 13), (11, 13)), M[5])
        for x in (3, 12):                   # gambe
            _r(g, x, 18, x + 1, 21, M[2])
            _r(g, x, 18, x, 21, M[4])
        _r(g, 7, 18, 8, 21, M[1])
        # ruota di valvola
        _r(g, 7, 3, 8, 7, M[3])
        _r(g, 4, 2, 11, 2, M[4])
        _r(g, 4, 3, 4, 3, M[5])
        _r(g, 11, 3, 11, 3, M[2])
        _r(g, 5, 4, 10, 4, M[1])
        _rust(g, rng, 2, 8, 13, 21, 8)
        _pts(g, ((9, 17), (9, 18), (9, 19)), A[1])
    _outline(g)
    _ground_shadow(g, 1, 14)
    return sp


_GEAR = (
    "....TTT....",
    ".T..BBB..T.",
    "..BBBBBBB..",
    ".BBDBBBDBB.",
    "TBBBHHHBBBT",
    "TBBBHSHBBBT",
    "TBBBHHHBBBT",
    ".BBDBBBDBB.",
    "..BBBBBBB..",
    ".T..BBB..T.",
    "....TTT....",
)


def _gear(g: Grid, x0: int, y0: int) -> None:
    """Ingranaggio 11x11 disegnato a mano (otto denti), luce da sinistra."""
    for dy, row in enumerate(_GEAR):
        for dx, ch in enumerate(row):
            if ch == ".":
                continue
            t = dx / 10.0
            body = M[4] if t < 0.3 else M[3] if t < 0.6 else M[2] if t < 0.85 else M[1]
            c = {"B": body, "T": M[4] if t < 0.5 else M[2], "D": S[0], "H": M[1], "S": M[5]}[ch]
            g.set(x0 + dx, y0 + dy, c)
    _pts(g, ((x0 + 5, y0 + 1), (x0 + 5, y0 + 9), (x0 + 1, y0 + 5), (x0 + 9, y0 + 5)), M[4])


def winch(var: int) -> _Sprite:
    sp = _Sprite()
    g = sp.g
    rng = Rng(9500 + var)
    if var == 0:
        # due montanti di legno e un grande ingranaggio
        for x0 in (0, 14):
            _r(g, x0, 3, x0 + 1, 21, E[3])
            _r(g, x0, 3, x0, 21, E[4])
            _r(g, x0 + 1, 3, x0 + 1, 21, E[1])
        _wood_grain(g, rng, 0, 4, 15, 20, 5)
        _r(g, 1, 10, 3, 11, M[2])          # asse nei montanti
        _r(g, 13, 10, 14, 11, M[2])
        _gear(g, 3, 5)
        _r(g, 5, 18, 10, 20, M[1])          # contrappeso a terra
        _r(g, 5, 18, 10, 18, M[3])
        _rust(g, rng, 3, 4, 13, 20, 4)
    else:
        # argano: tamburo con fune e manovella
        for x0 in (1, 12):
            _r(g, x0, 7, x0 + 2, 21, E[3])
            _r(g, x0, 7, x0, 21, E[4])
            _r(g, x0 + 2, 7, x0 + 2, 21, E[1])
        _wood_grain(g, rng, 1, 8, 14, 20, 5)
        shade = (E[5], E[4], E[4], E[3], E[3], E[2], E[2], E[1])
        for k, c in enumerate(shade):
            _r(g, 3, 8 + k, 12, 8 + k, c)
        for x in range(4, 12, 2):           # spire di fune
            _r(g, x, 8, x, 15, E[2])
            _r(g, x + 1, 8, x + 1, 9, E[5])
        _r(g, 2, 7, 3, 16, M[2])            # flange laterali del tamburo
        _r(g, 12, 7, 13, 16, M[2])
        _r(g, 2, 7, 3, 7, M[4])
        _r(g, 12, 7, 13, 7, M[3])
        _r(g, 13, 11, 15, 12, M[3])        # manovella
        g.set(15, 12, M[5])
        _r(g, 15, 13, 15, 15, M[4])
        # fune che pende
        _pts(g, ((4, 16), (4, 17), (5, 18), (5, 19), (5, 20), (6, 20)), E[5])
        _pts(g, ((5, 16), (5, 17), (6, 18), (6, 19)), E[3])
        _rust(g, rng, 1, 8, 15, 20, 3)
    _outline(g)
    _ground_shadow(g, 0, 15)
    return sp


def _pipe(g: Grid, x0: int, x1: int, y0: int, y1: int) -> None:
    w = x1 - x0 + 1
    cols = (M[4], M[5], M[3], M[2], M[1]) if w >= 4 else (M[4], M[3], M[2])
    _shade_cols(g, x0, x1, y0, y1, cols)


def _flange(g: Grid, x0: int, x1: int, y: int) -> None:
    _r(g, x0 - 1, y, x1 + 1, y + 1, M[3])
    _r(g, x0 - 1, y, x1 + 1, y, M[5])
    _r(g, x0 - 1, y + 1, x1 + 1, y + 1, M[1])
    _pts(g, ((x0 - 1, y + 1), (x1 + 1, y)), M[4])


def pipes(var: int) -> _Sprite:
    sp = _Sprite()
    g = sp.g
    rng = Rng(9600 + var)
    if var == 0:
        _pipe(g, 3, 6, 0, 21)
        _pipe(g, 9, 11, 0, 21)
        for y in (6, 15):
            _flange(g, 3, 6, y)
        _flange(g, 9, 11, 10)
        _r(g, 2, 19, 7, 21, M[2])           # base a terra
        _r(g, 2, 19, 7, 19, M[4])
        _r(g, 8, 19, 12, 21, M[2])
        _r(g, 8, 19, 12, 19, M[4])
        _r(g, 7, 3, 8, 3, M[1])             # staffa che li lega
        _r(g, 7, 12, 8, 12, M[1])
        _rust(g, rng, 2, 0, 12, 21, 10)
        _pts(g, ((5, 17), (5, 18)), A[1])
    else:
        # tubo che scende, gomito, tratto orizzontale e ruota di valvola
        _pipe(g, 3, 6, 0, 12)
        _flange(g, 3, 6, 4)
        _r(g, 3, 13, 14, 16, M[3])
        _r(g, 3, 13, 14, 13, M[5])
        _r(g, 3, 14, 14, 14, M[4])
        _r(g, 3, 16, 14, 16, M[1])
        _r(g, 13, 13, 14, 16, M[2])
        _flange(g, 12, 12, 13)
        # ruota di valvola sopra il tratto orizzontale
        _r(g, 9, 8, 9, 12, M[2])
        _r(g, 6, 7, 12, 7, M[4])
        _r(g, 7, 6, 11, 6, M[5])
        g.set(6, 7, M[5])
        g.set(12, 7, M[2])
        _r(g, 7, 8, 7, 8, M[3])
        # tubo di scarico in basso e gocce a terra
        _pipe(g, 9, 11, 17, 21)
        _flange(g, 9, 11, 18)
        _pts(g, ((5, 17), (5, 18), (5, 19)), A[1])
        _pts(g, ((4, 20), (5, 21), (6, 21)), S[2])
        _rust(g, rng, 3, 13, 14, 21, 6)
    _outline(g)
    _ground_shadow(g, 1, 14)
    return sp


# ---------------------------------------------------------------- fogli
def _builders():
    """Tessere per colonna: (riga 0, riga 1) di `_Sprite` o None (tessera vuota)."""
    return (
        (supply_crate(False), supply_crate(True)),        # 12 / 44
        (cell_rack(False), cell_rack(True)),              # 13 / 45
        (aid_locker(False), aid_locker(True)),            # 14 / 46
        (service_lamp(False), service_lamp(True)),        # 15 / 47
        (find_item(), None),                              # 16 / 48 (raccolto: niente)
        (terminal(), None),                               # 17 / 49 (mai usato)
        (crystal_cluster(0), crystal_cluster(1)),         # 18 A/B
        (basalt_columns(0), basalt_columns(1)),           # 19
        (beam_pile(0), beam_pile(1)),                     # 20
        (tank(0), tank(1)),                               # 21
        (winch(0), winch(1)),                             # 22
        (pipes(0), pipes(1)),                             # 23
    )


def _sheet(emissive: bool) -> Grid:
    out = Grid(PROP_W * OBJECT_COUNT, PROP_H * 2)
    for col, pair in enumerate(_builders()):
        for row, sp in enumerate(pair):
            if sp is not None:
                out.blit(sp.em if emissive else sp.g, col * PROP_W, row * PROP_H)
    return out


def objects_sheet() -> Grid:
    return _sheet(False)


def objects_glow_sheet() -> Grid:
    return _sheet(True)
