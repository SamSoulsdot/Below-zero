#!/usr/bin/env python3
"""Genera il kit di pixel art procedurale M1 (bozza) in game/assets/art/.

Uso: python3 tools/art/gen_kit.py [CARTELLA_OUTPUT]
Tutto e' codice deterministico (nessun modello di immagine, C-28): asset
«originali generati proceduralmente» (Q-21 cat. 2), stato bozza.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import png  # noqa: E402
import palette  # noqa: E402
import tiles  # noqa: E402
import player  # noqa: E402
import props  # noqa: E402
import extras  # noqa: E402
import props_crosta  # noqa: E402
import props_objects  # noqa: E402
import creature  # noqa: E402

DEFAULT_OUT = os.path.normpath(os.path.join(HERE, "..", "..", "game", "assets", "art"))

ASSETS = (
    ("cave_tiles", "cave_tiles.png", "Atlante 16x12 tessere 16x16: pareti (righe 0-7), pavimento, detriti, occlusione, riga 11 vuota"),
    ("player", "player.png", "Protagonista 24x32, 6x6 fotogrammi; ancora (12,31); profilo Est (Ovest = specchio)"),
    ("dig_cracks", "dig_cracks.png", "Crepe di scavo, 3 stadi 16x16"),
    ("crystal", "crystal.png", "Cristalli ciano, 3 varianti 16x24; ancora (8,23)"),
    ("deposits", "deposits.png", "Filoni 64x32: 4x2 tessere 16x16 trasparenti da sovrapporre alla parete; riga 0 filone intatto (ocra con scintillii a losanga), riga 1 esaurito = roccia sterile"),
    ("debris", "debris.png", "Macerie di crollo 64x16: 4 varianti 16x16 opache"),
    ("support", "support.png", "Puntello di legno 16x24; ancora (8,23)"),
    ("backpack", "backpack.png", "Zaino a terra 16x16 con bagliore ambra a stella; ancora (8,15)"),
    ("props_crosta", "props_crosta.png", "Oggetti di scena della Crosta 128x48: 8 colonne (codici decor 4..11: montante, telaio, lampada, cassa, barile, carrello, stalagmite, rastrelliera) x 2 righe (varianti A/B) di tessere 16x24; ancora (8,23)"),
    ("props_objects", "props_objects.png", "Oggetti interagibili e scenografia 192x48: 12 colonne (codici decor 12..23: cassa di rifornimenti, colonnina di carica, armadietto, lampada di servizio, reperto, terminale, grappolo di cristalli, colonne di basalto, pila di travi, serbatoio, argano, tubature) x 2 righe (colonne 0..3: intatto/usato = codici 12..15 e 44..47; colonna 4 e 5 riga 1 vuote; scenografia: varianti A/B) di tessere 16x24; ancora (8,23); oggetti neutri senza scritte"),
    ("props_objects_glow", "props_objects_glow.png", "Strato luminoso di props_objects 192x48: solo i pixel emissivi (spie, schermo, brillii, cristalli) da disegnare non illuminati sopra lo sprite"),
    ("floor_decals", "floor_decals.png", "Decalcomanie del pavimento 96x16: 6 tessere 16x16 (codici decor 32..37: rotaia H, rotaia V, assi, pozzanghera, cavo, fuliggine)"),
    ("creature", "creature.png", "Creatura da imboscata 32x32, 6x5 fotogrammi; riga 0 agguato (2), 1 Sud (4), 2 Nord (4), 3 Est (4; Ovest = specchio), 4 telegraph (2) + attacco (2) verso Sud; ancora (16,31)"),
    ("shade", "shade.png", "Sagoma ambigua 24x32, 4 livelli di dissolvenza a dither Bayer affiancati (96x32); alpha 0/255; ancora (12,31)"),
    ("hud_icons", "hud_icons.png", "Icone HUD 4x2 16x16: salute, energia, peso, corsa, picconata, estrazione, zaino lasciato (freccia verso Est), suono senza fonte (freccia verso Est)"),
    ("light_lamp", "light_lamp.png", "Maschera PointLight2D lampada 320x320, 6 bande dither Bayer; fuori controllo palette"),
    ("light_glow", "light_glow.png", "Maschera alone 96x96, 3 bande dither Bayer; fuori controllo palette"),
)


def generate(out_dir: str) -> None:
    os.makedirs(out_dir, exist_ok=True)

    def wr(name, w, h, rgba):
        png.write_png(os.path.join(out_dir, name), w, h, rgba)

    atlas = tiles.build_atlas()
    wr("cave_tiles.png", atlas.w, atlas.h, atlas.to_rgba())
    sheet = player.build_sheet()
    wr("player.png", sheet.w, sheet.h, sheet.to_rgba())
    cr = props.dig_cracks()
    wr("dig_cracks.png", cr.w, cr.h, cr.to_rgba())
    cs = props.crystals()
    wr("crystal.png", cs.w, cs.h, cs.to_rgba())
    for fn, grid in (("deposits.png", extras.deposits()), ("debris.png", extras.debris()),
                     ("support.png", extras.support()), ("backpack.png", extras.backpack()),
                     ("creature.png", creature.build_creature()), ("shade.png", creature.build_shade()),
                     ("hud_icons.png", extras.hud_icons()),
                     ("props_crosta.png", props_crosta.props_atlas()),
                     ("props_objects.png", props_objects.objects_sheet()),
                     ("props_objects_glow.png", props_objects.objects_glow_sheet()),
                     ("floor_decals.png", props_crosta.floor_decals())):
        wr(fn, grid.w, grid.h, grid.to_rgba())
    wr("light_lamp.png", 320, 320, props.lamp())
    wr("light_glow.png", 96, 96, props.glow())
    with open(os.path.join(out_dir, "palette.gpl"), "w", newline="\n") as f:
        f.write(palette.gpl_text())
    with open(os.path.join(out_dir, "assets.csv"), "w", newline="\n") as f:
        f.write("id,file,category,status,notes\n")
        for aid, fn, notes in ASSETS:
            f.write('%s,%s,procedural,draft,"%s"\n' % (aid, fn, notes))


def main() -> int:
    out = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_OUT
    generate(out)
    print("Kit generato in", out)
    return 0


if __name__ == "__main__":
    sys.exit(main())
