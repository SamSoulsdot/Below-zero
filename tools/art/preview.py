#!/usr/bin/env python3
"""Anteprime ingrandite del kit (nearest) per ispezione visiva.

Uso: python3 tools/art/preview.py PERCORSO_OUT [CARTELLA_ASSET]
Scrive fuori dal progetto; non modifica game/.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import png  # noqa: E402
from canvas import Grid, h32  # noqa: E402

ART = os.path.normpath(os.path.join(HERE, "..", "..", "game", "assets", "art"))
T = 16


def load(art, name):
    w, h, d = png.read_png(os.path.join(art, name))
    return w, h, bytearray(d)


def crop(img, x, y, w, h):
    iw, _ih, d = img
    out = bytearray()
    for yy in range(y, y + h):
        out += d[(yy * iw + x) * 4:(yy * iw + x + w) * 4]
    return (w, h, out)


def blank(w, h, rgb=(40, 40, 48)):
    return [w, h, bytearray(bytes(rgb + (255,)) * (w * h))]


def paste(dst, src, ox, oy, over=True):
    dw, dh, dd = dst
    sw, sh, sd = src
    for y in range(sh):
        for x in range(sw):
            i = (y * sw + x) * 4
            if sd[i + 3] == 0 and over:
                continue
            tx, ty = ox + x, oy + y
            if 0 <= tx < dw and 0 <= ty < dh:
                j = (ty * dw + tx) * 4
                dd[j:j + 4] = sd[i:i + 4]


def scale(img, k):
    w, h, d = img
    out = bytearray()
    for y in range(h):
        row = bytearray()
        for x in range(w):
            row += d[(y * w + x) * 4:(y * w + x) * 4 + 4] * k
        out += row * k
    return (w * k, h * k, out)


def save(path, img):
    png.write_png(path, img[0], img[1], bytes(img[2]))


def tile(atlas, col, row):
    return crop(atlas, col * T, row * T, T, T)


def lit(img, lamp, cx, cy, ambient=0.16):
    """Simula la lampada: moltiplica per maschera (centrata in cx,cy) e tinta ambra."""
    w, h, d = img
    lw, lh, ld = lamp
    out = bytearray(d)
    for y in range(h):
        for x in range(w):
            lx, ly = x - cx + lw // 2, y - cy + lh // 2
            if 0 <= lx < lw and 0 <= ly < lh:
                v = ld[(ly * lw + lx) * 4] / 255.0
            else:
                v = 0.0
            i = (y * w + x) * 4
            for c, tint in ((0, 1.0), (1, 0.82), (2, 0.55)):
                f = ambient * (0.8 + 0.2 * (1 if c == 2 else 0)) + v * tint
                out[i + c] = min(255, int(d[i + c] * f))
    return (w, h, out)


def build_map():
    W, H = 20, 12
    rows = [
        "####################",
        "#mmmm#####hh#####rr#",
        "#mm.......hh....#rr#",
        "#m..####....###.##r#",
        "#...#hh#....#rr#..##",
        "#...#hh###..#rr#...#",
        "##......#...####...#",
        "#hh..##.#...cc.....#",
        "#hh..#............##",
        "#....#..####...ddd.#",
        "#.rr....#dd#...ddd.#",
        "####################",
    ]
    mat_of = {"#": 3, "m": 0, "h": 1, "r": 2, "c": 3, "d": 3}
    solid = [[ch != "." for ch in r] for r in rows]
    # materiali: gruppi
    mats = [[2 if ch == "r" else (0 if ch == "m" else (1 if ch == "h" else (3 if ch in "#cd" else 2))) for ch in r] for r in rows]
    # riempimento: i '#' esterni variano per zona (terra in alto a sinistra, roccia, dura al fondo)
    for y in range(H):
        for x in range(W):
            if rows[y][x] == "#":
                mats[y][x] = 0 if y < 3 else (1 if y < 6 else (2 if y < 9 else 3))
    return rows, solid, mats


def corridor(atlas):
    rows, solid, mats = build_map()
    H, W = len(rows), len(rows[0])
    img = blank(W * T, H * T, (0, 0, 0))

    def s(x, y):
        return not (0 <= x < W and 0 <= y < H) or solid[y][x]

    for y in range(H):
        for x in range(W):
            if not solid[y][x]:
                m = (1 if s(x, y - 1) else 0) | (2 if s(x + 1, y) else 0) | (4 if s(x, y + 1) else 0) | (8 if s(x - 1, y) else 0)
                hh = h32(x, y, 7)
                if m == 0:
                    t = tile(atlas, hh % 16, 9 if hh % 7 == 0 else 8)
                else:
                    t = tile(atlas, m, 10)
                    if hh % 3 == 0:
                        t = tile(atlas, hh % 16, 8)
                        # occlusione solo dove serve
                        t = tile(atlas, m, 10)
                paste(img, t, x * T, y * T, over=False)
    for y in range(H):
        for x in range(W):
            if solid[y][x]:
                m = (0 if s(x, y - 1) else 1) | (0 if s(x + 1, y) else 2) | (0 if s(x, y + 1) else 4) | (0 if s(x - 1, y) else 8)
                var = h32(x, y, 3) & 1
                paste(img, tile(atlas, m, mats[y][x] * 2 + var), x * T, y * T, over=False)
    return img


def extra(out, art, atlas):
    """Anteprime dei nuovi asset (filoni, macerie, puntello, zaino, creatura, sagoma, icone)."""
    dep = load(art, "deposits.png")
    b = blank(64 * 2, 32 * 2, (21, 26, 36))
    for r in range(2):
        for v in range(4):
            paste(b, tile(atlas, 0, 2 * (v % 4)), v * 16, r * 16, over=False)
            paste(b, crop(dep, v * 16, r * 16, 16, 16), v * 16, r * 16)
            paste(b, tile(atlas, 5, 2 * (v % 4)), 64 + v * 16, r * 16, over=False)
            paste(b, crop(dep, v * 16, r * 16, 16, 16), 64 + v * 16, r * 16)
    save(os.path.join(out, "deposits_x6.png"), scale(tuple(b), 6))
    deb = load(art, "debris.png")
    b = blank(64 + 32, 32, (21, 26, 36))
    paste(b, deb, 0, 0, over=False)
    for i in range(2):
        paste(b, tile(atlas, 0, 9), 64 + i * 16, 0, over=False)
        paste(b, tile(atlas, 0, 2), 64 + i * 16, 16, over=False)
    paste(b, tile(atlas, 5, 2), 0, 16, over=False)
    save(os.path.join(out, "debris_x8.png"), scale(tuple(b), 8))
    sp, bp = load(art, "support.png"), load(art, "backpack.png")
    b = blank(60, 30, (31, 38, 51))
    paste(b, sp, 2, 3)
    paste(b, bp, 24, 8)
    paste(b, load(art, "crystal.png"), 40, 3)
    save(os.path.join(out, "support_backpack_x10.png"), scale(tuple(b), 10))
    cr = load(art, "creature.png")
    b = blank(cr[0], cr[1], (31, 38, 51))
    paste(b, cr, 0, 0)
    save(os.path.join(out, "creature_x5.png"), scale(tuple(b), 5))
    pl = load(art, "player.png")
    b = blank(24 + 32 + 4, 32, (31, 38, 51))
    paste(b, crop(pl, 0, 0, 24, 32), 0, 0)
    paste(b, crop(cr, 0, 32, 32, 32), 28, 0)
    save(os.path.join(out, "player_vs_creature_x10.png"), scale(tuple(b), 10))
    sh = load(art, "shade.png")
    b = blank(sh[0], sh[1], (31, 38, 51))
    paste(b, sh, 0, 0)
    save(os.path.join(out, "shade_x8.png"), scale(tuple(b), 8))
    ic = load(art, "hud_icons.png")
    b = blank(64, 32, (31, 38, 51))
    paste(b, ic, 0, 0)
    save(os.path.join(out, "hud_icons_x10.png"), scale(tuple(b), 10))
    # bianco e nero (solo forma)
    bw = [ic[0], ic[1], bytearray(ic[2])]
    for i in range(0, len(bw[2]), 4):
        v = (bw[2][i] + bw[2][i + 1] + bw[2][i + 2]) // 3
        v = 255 if v > 100 else 0
        bw[2][i:i + 3] = bytes((v, v, v))
    b = blank(64, 32, (128, 128, 128))
    paste(b, tuple(bw), 0, 0)
    save(os.path.join(out, "hud_icons_bw_x10.png"), scale(tuple(b), 10))


def main() -> int:
    out = sys.argv[1] if len(sys.argv) > 1 else "/tmp/claude-0/s/297172410266/scratchpad/art_preview2"
    art = sys.argv[2] if len(sys.argv) > 2 else ART
    os.makedirs(out, exist_ok=True)
    atlas = load(art, "cave_tiles.png")
    # 1. pareti: 8 righe x 16 colonne
    save(os.path.join(out, "walls_x3.png"), scale(crop(atlas, 0, 0, 256, 128), 3))
    # 2. pavimenti, detriti, occlusione
    save(os.path.join(out, "floors_x3.png"), scale(crop(atlas, 0, 128, 256, 64), 3))
    save(os.path.join(out, "occl_x3.png"), scale(crop(atlas, 0, 160, 256, 32), 3))
    # 2b. materiali: maschere 0, 4 (Sud aperto), 5, 15 per ogni riga parete
    mats = blank(4 * T, 8 * T, (0, 0, 0))
    for r in range(8):
        for i, m in enumerate((0, 4, 5, 15)):
            paste(mats, tile(atlas, m, r), i * T, r * T, over=False)
    save(os.path.join(out, "materials_x6.png"), scale(tuple(mats), 6))
    # 3. corridoio
    cor = corridor(atlas)
    save(os.path.join(out, "corridor_x4.png"), scale(cor, 4))
    lamp = load(art, "light_lamp.png")
    lampimg = lit(cor, lamp, 5 * T + 8, 7 * T + 8)
    save(os.path.join(out, "corridor_lit_x4.png"), scale(lampimg, 4))
    save(os.path.join(out, "corridor_dark_x4.png"), scale(lit(cor, lamp, 5 * T + 8, 7 * T + 8, 0.06), 4))
    # 4. giocatore
    pl = load(art, "player.png")
    bg = blank(pl[0], pl[1], (21, 26, 36))
    paste(bg, (pl[0], pl[1], pl[2]), 0, 0)
    save(os.path.join(out, "player_x5.png"), scale(tuple(bg), 5))
    # 5. crepe + cristalli su sfondo parete
    cr = load(art, "dig_cracks.png")
    cs = load(art, "crystal.png")
    sheet = blank(48 * 3 + 8 + 48, 48, (0, 0, 0))
    for mat in range(4):
        pass
    b = blank(200, 70, (21, 26, 36))
    for st in range(3):
        paste(b, tile(atlas, 0, 4), st * 16, 0, over=False)
        paste(b, crop(cr, st * 16, 0, 16, 16), st * 16, 0)
        paste(b, tile(atlas, 0, 2), st * 16, 16, over=False)
        paste(b, crop(cr, st * 16, 0, 16, 16), st * 16, 16)
        paste(b, tile(atlas, 0, 6), st * 16, 32, over=False)
        paste(b, crop(cr, st * 16, 0, 16, 16), st * 16, 32)
    for v in range(3):
        paste(b, tile(atlas, 3, 8), 60 + v * 16, 36, over=False)
        paste(b, crop(cs, v * 16, 0, 16, 24), 60 + v * 16, 14)
    save(os.path.join(out, "props_x6.png"), scale(tuple(b), 6))
    # 6. luci
    for name, k in (("light_lamp", 1), ("light_glow", 2)):
        save(os.path.join(out, name + "_x%d.png" % k), scale(load(art, name + ".png"), k))
    extra(out, art, atlas)
    print("Anteprime in", out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
