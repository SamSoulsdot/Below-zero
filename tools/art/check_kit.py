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
import props_objects  # noqa: E402

ART = gen_kit.DEFAULT_OUT
SPRITES = {"cave_tiles.png": (256, 192), "player.png": (144, 192),
           "dig_cracks.png": (48, 16), "crystal.png": (48, 24),
           "deposits.png": (64, 32), "debris.png": (64, 16), "support.png": (16, 24),
           "backpack.png": (16, 16), "creature.png": (192, 160), "shade.png": (96, 32),
           "hud_icons.png": (64, 32),
           "props_crosta.png": (128, 48), "floor_decals.png": (96, 16),
           "props_objects.png": (192, 48), "props_objects_glow.png": (192, 48)}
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

    # nuovi asset
    if "deposits.png" in imgs:
        d = imgs["deposits.png"]
        for r in range(2):
            for v in range(4):
                n, tot = region_alpha(d, v * 16, r * 16, 16, 16)
                check(10 < n < tot * 0.6, "deposits r%d v%d: copertura inattesa (%d px)" % (r, v, n))
        ochre = {palette.EARTH[4], palette.EARTH[5], palette.METAL[5]}
        for v in range(4):
            has = lambda row: any(px(d, v * 16 + x, row * 16 + y)[:3] in ochre  # noqa: E731
                                  for y in range(16) for x in range(16) if px(d, v * 16 + x, row * 16 + y)[3])
            check(has(0), "deposits: filone intatto %d senza tinta ocra" % v)
            check(not has(1), "deposits: filone esaurito %d con tinte chiare" % v)
        check(any(px(d, v * 16 + x, y)[:3] == palette.METAL[5] for v in range(4) for x in range(16) for y in range(16)),
              "deposits: scintillii assenti")
    if "debris.png" in imgs:
        d = imgs["debris.png"]
        for v in range(4):
            n, tot = region_alpha(d, v * 16, 0, 16, 16)
            check(n == tot, "debris variante %d non opaca" % v)
        tiles_ = [b"".join(bytes(d[2][((y * 64) + v * 16) * 4:((y * 64) + v * 16 + 16) * 4]) for y in range(16)) for v in range(4)]
        check(len(set(tiles_)) == 4, "debris: varianti non distinte")
    if "support.png" in imgs:
        check(px(imgs["support.png"], 8, 23)[3] == 255, "support: ancora (8,23) non opaca")
    if "backpack.png" in imgs:
        b = imgs["backpack.png"]
        check(px(b, 8, 15)[3] == 255, "backpack: ancora (8,15) non opaca")
        amb = [(x, y) for y in range(16) for x in range(16) if px(b, x, y)[:3] in set(palette.AMBER) and px(b, x, y)[3]]
        check(len(amb) >= 9, "backpack: bagliore ambra troppo piccolo (%d px)" % len(amb))
        check(all(y <= 4 for _x, y in amb), "backpack: ambra fuori dal bagliore")
    if "props_crosta.png" in imgs:
        p = imgs["props_crosta.png"]
        tiles_ = set()
        for row in range(2):
            for col in range(8):
                n, _t = region_alpha(p, col * 16, row * 24, 16, 24)
                check(60 < n < 16 * 24 * 0.99, "props_crosta r%d c%d: copertura inattesa (%d px)" % (row, col, n))
                base, _t2 = region_alpha(p, col * 16, row * 24 + 20, 16, 4)
                check(base >= 12, "props_crosta r%d c%d: nessun appoggio nelle ultime righe" % (row, col))
                tiles_.add(b"".join(bytes(p[2][((row * 24 + y) * 128 + col * 16) * 4:((row * 24 + y) * 128 + col * 16 + 16) * 4]) for y in range(24)))
        check(len(tiles_) == 16, "props_crosta: tessere (varianti) non tutte distinte (%d/16)" % len(tiles_))
        amb = {palette.AMBER[4], palette.AMBER[5]}
        for row in range(2):
            n_amb = sum(1 for y in range(24) for x in range(16)
                        if px(p, 2 * 16 + x, row * 24 + y)[:3] in amb and px(p, 2 * 16 + x, row * 24 + y)[3])
            check(n_amb >= 6, "props_crosta: lampada riga %d senza lampadina ambra accesa" % row)
        # la sola lampada ha ambra brillante (luce); gli altri oggetti non la usano (P-39)
        for col in range(8):
            if col == 2:
                continue
            for row in range(2):
                bad = [1 for y in range(24) for x in range(16)
                       if px(p, col * 16 + x, row * 24 + y)[:3] in amb and px(p, col * 16 + x, row * 24 + y)[3]]
                check(not bad, "props_crosta c%d r%d: ambra brillante fuori dalla lampada" % (col, row))
    if "props_objects.png" in imgs:
        p = imgs["props_objects.png"]
        empty = set(props_objects.EMPTY_TILES)
        tiles_ = set()
        for row in range(2):
            for col in range(12):
                n, _t = region_alpha(p, col * 16, row * 24, 16, 24)
                if (col, row) in empty:
                    check(n == 0, "props_objects c%d r%d: tessera che dovrebbe essere vuota (%d px)" % (col, row, n))
                    continue
                check(35 < n < 16 * 24 * 0.99, "props_objects c%d r%d: copertura inattesa (%d px)" % (col, row, n))
                base, _t2 = region_alpha(p, col * 16, row * 24 + 20, 16, 4)
                check(base >= 8, "props_objects c%d r%d: nessun appoggio nelle ultime righe" % (col, row))
                # niente sprite che esca dal riquadro 16x24 con pixel sul bordo alto/laterale oltre la sagoma attesa
                tiles_.add(b"".join(bytes(p[2][((row * 24 + y) * 192 + col * 16) * 4:((row * 24 + y) * 192 + col * 16 + 16) * 4]) for y in range(24)))
        check(len(tiles_) == 24 - len(empty), "props_objects: tessere non tutte distinte (%d/%d)" % (len(tiles_), 24 - len(empty)))
        amb = {palette.AMBER[4], palette.AMBER[5]}
        # l'ambra brillante (luce) compare solo nella lampada di servizio accesa (colonna 3, riga 1)
        for row in range(2):
            for col in range(12):
                n_amb = sum(1 for y in range(24) for x in range(16)
                            if px(p, col * 16 + x, row * 24 + y)[:3] in amb and px(p, col * 16 + x, row * 24 + y)[3])
                if (col, row) == (3, 1):
                    check(n_amb >= 6, "props_objects: lampada di servizio accesa senza lampadina ambra")
                else:
                    check(n_amb == 0, "props_objects c%d r%d: ambra brillante fuori dalla lampada accesa" % (col, row))
        n_off = sum(1 for y in range(24) for x in range(16)
                    if px(p, 3 * 16 + x, y)[:3] in {palette.AMBER[3], palette.AMBER[4], palette.AMBER[5]} and px(p, 3 * 16 + x, y)[3])
        check(n_off == 0, "props_objects: la lampada di servizio spenta ha ambra luminosa")
        # la colonnina scarica non ha ciano luminoso (spie spente)
        cy = {palette.CYAN[3], palette.CYAN[4], palette.CYAN[5]}
        n_cy_on = sum(1 for y in range(24) for x in range(16) if px(p, 1 * 16 + x, y)[:3] in cy and px(p, 1 * 16 + x, y)[3])
        n_cy_off = sum(1 for y in range(24) for x in range(16) if px(p, 1 * 16 + x, 24 + y)[:3] in cy and px(p, 1 * 16 + x, 24 + y)[3])
        check(n_cy_on >= 12 and n_cy_off == 0, "props_objects: colonnina carica/scarica senza contrasto (%d/%d)" % (n_cy_on, n_cy_off))
    if "props_objects_glow.png" in imgs and "props_objects.png" in imgs:
        gl = imgs["props_objects_glow.png"]
        p = imgs["props_objects.png"]
        # lo strato luminoso e' un sottoinsieme esatto dello sprite (stessi pixel, stesso colore)
        sub = all(px(gl, x, y)[3] == 0 or px(gl, x, y) == px(p, x, y) for y in range(48) for x in range(192))
        check(sub, "props_objects_glow: pixel non coincidenti con props_objects")
        # parti emissive solo dove servono: colonnina carica, reperto, terminale, grappolo di cristalli
        lit_cols = {(1, 0), (4, 0), (5, 0), (6, 0), (6, 1)}
        for row in range(2):
            for col in range(12):
                n, _t = region_alpha(gl, col * 16, row * 24, 16, 24)
                if (col, row) in lit_cols:
                    check(n >= 4, "props_objects_glow c%d r%d: nessun pixel emissivo (%d)" % (col, row, n))
                else:
                    check(n == 0, "props_objects_glow c%d r%d: pixel emissivi inattesi (%d)" % (col, row, n))
    if "floor_decals.png" in imgs:
        d = imgs["floor_decals.png"]
        for i in range(6):
            n, tot = region_alpha(d, i * 16, 0, 16, 16)
            check(25 < n <= tot, "floor_decals[%d]: copertura inattesa (%d px)" % (i, n))
        # rotaie e cavo ripetibili: colonne/righe opposte con la stessa maschera alfa
        for i in (0, 4):
            check(all((px(d, i * 16, y)[3] != 0) == (px(d, i * 16 + 15, y)[3] != 0) for y in range(16)),
                  "floor_decals[%d]: bordi sinistro/destro non combaciano" % i)
        check(all((px(d, 16 + x, 0)[3] != 0) == (px(d, 16 + x, 15)[3] != 0) for x in range(16)),
              "floor_decals[1]: bordi alto/basso non combaciano")
        # la pozzanghera (3) non tocca i bordi: resta una macchia isolata
        check(all(px(d, 3 * 16 + x, 0)[3] == 0 and px(d, 3 * 16 + x, 15)[3] == 0 for x in range(16)),
              "floor_decals[3]: la pozzanghera tocca il bordo")
    if "creature.png" in imgs:
        c = imgs["creature.png"]
        used = [(0, 0), (0, 1)] + [(r, k) for r in (1, 2, 3, 4) for k in range(4)]
        for r in range(5):
            for k in range(6):
                n, _t = region_alpha(c, k * 32, r * 32, 32, 32)
                if (r, k) in used:
                    check(n > 150, "creature r%d c%d quasi vuoto (%d px)" % (r, k, n))
                else:
                    check(n == 0, "creature r%d c%d dovrebbe essere trasparente" % (r, k))
        for r, k in used:
            check(px(c, k * 32 + 16, r * 32 + 31)[3] == 255, "creature r%d c%d: ancora (16,31) non opaca" % (r, k))
        # niente tinte riservate: ambra/ciano esclusi
        res = set(palette.AMBER) | set(palette.CYAN)
        check(not any(px(c, x, y)[:3] in res and px(c, x, y)[3] for x in range(192) for y in range(160)),
              "creature: usa ambra/ciano (riservati)")
        def sil(r, k):
            return {(x, y) for y in range(32) for x in range(32) if px(c, k * 32 + x, r * 32 + y)[3]}
        check(len(sil(4, 0) ^ sil(4, 1)) >= 8, "creature: telegraph A/B troppo simili")
        check(len(sil(4, 1) ^ sil(0, 0)) >= 30, "creature: telegraph vs agguato troppo simili")
    if "shade.png" in imgs:
        s_ = imgs["shade.png"]
        counts = [region_alpha(s_, k * 24, 0, 24, 32)[0] for k in range(4)]
        check(all(counts[i] < counts[i + 1] for i in range(3)), "shade: livelli non crescenti %s" % counts)
        sets = [{(x, y) for y in range(32) for x in range(24) if px(s_, k * 24 + x, y)[3]} for k in range(4)]
        check(all(sets[i] <= sets[i + 1] for i in range(3)), "shade: livelli non annidati")
    if "hud_icons.png" in imgs:
        h = imgs["hud_icons.png"]
        shapes = []
        for i in range(8):
            x0, y0 = (i % 4) * 16, (i // 4) * 16
            n, _t = region_alpha(h, x0, y0, 16, 16)
            check(30 < n < 230, "hud_icons[%d]: copertura inattesa (%d px)" % (i, n))
            shapes.append(frozenset((x, y) for y in range(16) for x in range(16) if px(h, x0 + x, y0 + y)[3]))
        check(len(set(shapes)) == 8, "hud_icons: forme duplicate")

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
