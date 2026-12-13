"""Palette bloccata di BELOW ZERO (docs/ART_DIRECTION.md par. 3.2).

Per il kit M1 sono usate solo le rampe: pietra fredda, pietra calda/terra,
ambra, ciano/turchese, metallo. Verde, rosso-rosa, acqua e viola-bianco
(anomalia, esclusivo) NON sono qui: hanno significati riservati.
"""


def _hex(s: str):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16))


def _ramp(*hexes):
    return tuple(_hex(h) for h in hexes)


STONE = _ramp("07080C", "0D1018", "151A24", "1F2633", "2B3445", "3F4B61")
EARTH = _ramp("120D0A", "1F1611", "33241A", "4E382A", "6F5340", "94735A")
AMBER = _ramp("2B1206", "5A2A0A", "A24F10", "E08A22", "FFC15E", "FFE9B0")
CYAN = _ramp("04222A", "0A4A5A", "138496", "20C2C6", "5FE6EE", "C8FCFF")
METAL = _ramp("14181C", "262E36", "3C4650", "6B7885", "A7B3BE", "D9E0E6")

RAMPS = (
    ("stone_cold", STONE),
    ("stone_warm_earth", EARTH),
    ("amber", AMBER),
    ("cyan_turquoise", CYAN),
    ("metal", METAL),
)

PALETTE_RGB = frozenset(c for _n, r in RAMPS for c in r)
PALETTE_LIST = tuple(c for _n, r in RAMPS for c in r)


def hexstr(c) -> str:
    return "#%02X%02X%02X" % c


def darken_map():
    """Mappa colore -> colore un passo piu' scuro nella stessa rampa."""
    m = {}
    for _n, r in RAMPS:
        for i, c in enumerate(r):
            m[c] = r[i - 1] if i > 0 else STONE[0]
    return m


DARKEN = darken_map()


def gpl_text() -> str:
    lines = ["GIMP Palette", "Name: BelowZero-M1-bozza", "Columns: 6",
             "# Palette bloccata (ART_DIRECTION par. 3.2). Generata da tools/art/gen_kit.py"]
    for name, ramp in RAMPS:
        for i, c in enumerate(ramp):
            lines.append("%3d %3d %3d\t%s_%d %s" % (c[0], c[1], c[2], name, i, hexstr(c)))
    return "\n".join(lines) + "\n"
