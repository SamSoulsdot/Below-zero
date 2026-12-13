#!/usr/bin/env python3
"""Verifica del kit di pixel art (exit code 1 se un controllo fallisce).

Uso: python3 tools/art/check_kit.py [CARTELLA_ASSET]
"""
import csv
import os
import sys
import tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import png  # noqa: E402
import palette  # noqa: E402
import gen_kit  # noqa: E402
import props  # noqa: E402

ART = gen_kit.DEFAULT_OUT
SPRITES = {"cave_tiles.png": (256, 192), "player.png": (144, 192),
           "dig_cracks.png": (48, 16), "crystal.png": (48, 24)}
LIGHTS = {"light_lamp.png": (320, 320), "light_glow.png": (96, 96)}

fails = []
checks = 0


def check(cond: bool, msg: str) -> None:
    global checks
    checks += 1
    if not cond:
        fails.append(msg)
        print("FAIL:", msg)


def px(img, x, y):
    w, _h, d = img
    i = (y * w + x) * 4
    return d[i], d[i + 1], d[i + 2], d[i + 3]


def region_alpha(img, x0, y0, w, h):
    """(n_opachi, n_totale)."""
    n = 0
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            if px(img, x, y)[3] != 0:
                n += 1
    return n, w * h


def main() -> int:
    art = sys.argv[1] if len(sys.argv) > 1 else ART
    imgs = {}
    for name, (w, h) in {**SPRITES, **LIGHTS}.items():
        path = os.path.join(art, name)
        if not os.path.isfile(path):
            check(False, "file mancante: " + name)
            continue
        img = png.read_png(path)
        imgs[name] = img
        check((img[0], img[1]) == (w, h), "%s: dimensioni %dx%d (attese %dx%d)" % (name, img[0], img[1], w, h))

    # palette + alpha a 1 bit
    for name in SPRITES:
        if name not in imgs:
            continue
        w, h, d = imgs[name]
        bad = set()
        badalpha = 0
        opaque = 0
        for i in range(0, len(d), 4):
            a = d[i + 3]
            if a not in (0, 255):
                badalpha += 1
            if a == 255:
                opaque += 1
                c = (d[i], d[i + 1], d[i + 2])
                if c not in palette.PALETTE_RGB:
                    bad.add(c)
        check(not bad, "%s: colori fuori palette: %s" % (name, sorted(palette.hexstr(c) for c in bad)[:8]))
        check(badalpha == 0, "%s: %d pixel con alpha parziale" % (name, badalpha))
        check(opaque > 0, name + ": nessun pixel opaco")

    # atlante
    if "cave_tiles.png" in imgs:
        a = imgs["cave_tiles.png"]
        for row in range(12):
            n, tot = region_alpha(a, 0, row * 16, 256, 16)
            if row == 11:
                check(n == 0, "atlante riga 11 non trasparente (%d px opachi)" % n)
            else:
                check(n == tot, "atlante riga %d non completamente opaca (%d/%d)" % (row, n, tot))
        # sentinelle di layout: maschera 0 senza bordi scuri sul fronte, fronte presente se Sud aperto
        for mat in range(4):
            for var in range(2):
                row = mat * 2 + var
                full = [px(a, 0 * 16 + x, row * 16 + 14) for x in range(16)]
                s_open = [px(a, 4 * 16 + x, row * 16 + 14) for x in range(16)]
                lum = lambda c: c[0] + c[1] + c[2]  # noqa: E731
                check(sum(map(lum, s_open)) < sum(map(lum, full)),
                      "atlante riga %d: il fronte (Sud aperto) non e' piu' scuro della faccia" % row)
        # pavimento piu' scuro della parete maschera 0 (luminanza media)
        def mean_lum(row, col):
            t = 0
            for y in range(16):
                for x in range(16):
                    c = px(a, col * 16 + x, row * 16 + y)
                    t += c[0] + c[1] + c[2]
            return t / 256.0
        floor_l = sum(mean_lum(8, c) for c in range(16)) / 16.0
        for row in range(8):
            check(mean_lum(row, 0) > floor_l, "atlante riga %d: parete non piu' chiara del pavimento" % row)
        check(mean_lum(0, 0) < mean_lum(2, 0) + 400 and mean_lum(4, 0) > 0, "atlante: sanita' luminanze")
        # occlusione: colonna 0 identica al pavimento variante 0
        same = all(px(a, x, 10 * 16 + y) == px(a, x, 8 * 16 + y) for y in range(16) for x in range(16))
        check(same, "atlante: occlusione maschera 0 diversa dal pavimento var. 0")
        # texture ripetibili: bordi opposti delle tessere di roccia piena e pavimento sono continui? (solo statistica)
        for row in (0, 2, 4, 6):
            for col in (0,):
                top = [px(a, col * 16 + x, row * 16) for x in range(16)]
                check(len(set(top)) >= 2, "atlante riga %d: bordo superiore piatto" % row)

    # player
    if "player.png" in imgs:
        p = imgs["player.png"]
        for r in range(6):
            for c in range(6):
                n, tot = region_alpha(p, c * 24, r * 32, 24, 32)
                empty_expected = r >= 3 and c >= 4
                if empty_expected:
                    check(n == 0, "player riga %d col %d dovrebbe essere trasparente" % (r, c))
                else:
                    check(n > 120, "player riga %d col %d quasi vuoto (%d px)" % (r, c, n))
        for r in range(3):
            for c in (0, 1):
                check(px(p, c * 24 + 12, r * 32 + 31)[3] == 255 or px(p, c * 24 + 11, r * 32 + 31)[3] == 255,
                      "player riga %d idle %d: nessun appoggio presso (12,31)" % (r, c))
        # lampada ambra presente nelle righe frontali/profilo
        amber = {palette.AMBER[4], palette.AMBER[5]}
        for r, c in ((0, 0), (2, 0), (3, 0)):
            found = any((px(p, c * 24 + x, r * 32 + y)[:3] in amber) for y in range(32) for x in range(24))
            check(found, "player riga %d: lampada ambra assente" % r)

    # cristalli: ancora
    if "crystal.png" in imgs:
        cs = imgs["crystal.png"]
        for v in range(3):
            check(px(cs, v * 16 + 8, 23)[3] == 255, "crystal variante %d: pixel di ancora (8,23) non opaco" % v)

    # luci
    for name, levels in (("light_lamp.png", props.LAMP_LEVELS), ("light_glow.png", props.GLOW_LEVELS)):
        if name not in imgs:
            continue
        w, h, d = imgs[name]
        vals = set()
        gray = True
        alpha = True
        for i in range(0, len(d), 4):
            if not (d[i] == d[i + 1] == d[i + 2]):
                gray = False
            if d[i + 3] != 255:
                alpha = False
            vals.add(d[i])
        check(gray, name + ": non in scala di grigi")
        check(alpha, name + ": alpha non 255 ovunque")
        check(vals <= set(levels), "%s: valori inattesi %s" % (name, sorted(vals - set(levels))))
        check(vals == set(levels), "%s: bande mancanti %s" % (name, sorted(set(levels) - vals)))
        check(px(imgs[name], w // 2, h // 2)[0] == 255, name + ": centro non a 255")
        check(px(imgs[name], 0, 0)[0] == 0 and px(imgs[name], w - 1, h // 2)[0] == 0, name + ": bordo non nero")

    # assets.csv
    csv_path = os.path.join(art, "assets.csv")
    ids = set()
    if not os.path.isfile(csv_path):
        check(False, "assets.csv mancante")
    else:
        with open(csv_path, newline="") as f:
            rows = list(csv.DictReader(f))
        check(rows and list(rows[0].keys()) == ["id", "file", "category", "status", "notes"], "assets.csv: intestazione errata")
        listed = set()
        for r in rows:
            ids.add(r["id"])
            listed.add(r["file"])
            check(os.path.isfile(os.path.join(art, r["file"])), "assets.csv: file inesistente " + r["file"])
            check(r["category"] == "procedural" and r["status"] == "draft", "assets.csv: categoria/stato inattesi per " + r["id"])
        pngs = {f for f in os.listdir(art) if f.endswith(".png")}
        check(pngs == listed, "assets.csv non coerente coi PNG: %s" % sorted(pngs ^ listed))
        check(len(ids) == len(rows), "assets.csv: id duplicati")
    check(os.path.isfile(os.path.join(art, "palette.gpl")), "palette.gpl mancante")

    # determinismo: rigenera in cartella temporanea e confronta i byte
    with tempfile.TemporaryDirectory() as tmp:
        gen_kit.generate(tmp)
        for fn in sorted(os.listdir(tmp)):
            a = os.path.join(art, fn)
            ok = os.path.isfile(a)
            if ok:
                with open(a, "rb") as f1, open(os.path.join(tmp, fn), "rb") as f2:
                    ok = f1.read() == f2.read()
            check(ok, "determinismo: %s differisce dalla rigenerazione" % fn)

    print("check_kit: %d controlli, %d falliti" % (checks, len(fails)))
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
