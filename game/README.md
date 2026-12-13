# BELOW ZERO — progetto Godot (`game/`)

Stato: **M1** — primo prototipo giocabile (miniera procedurale, scavo, luci, touch, salvataggio), verificato **solo nel container** (headless + rendering software). Nessuna misura su dispositivo.
Motore: **Godot 4.8-stable**, renderer **Compatibility**, GDScript tipizzato (`untyped_declaration` = errore).
Regole: `.claude/rules/` e `docs/TECHNICAL_DESIGN.md`. Testi di gioco solo tramite chiavi di localizzazione.

## Ricostruire l'ambiente (da un clone pulito)

Requisiti: Python 3 (solo libreria standard) e accesso a `github.com`. Nessun altro strumento.

```bash
python3 tools/setup_godot.py        # scarica Godot 4.8-stable in tools/.bin/ e verifica lo SHA-512
python3 tools/setup_lint.py         # (opzionale) gdtoolkit 4.8.0 in tools/.venv/ per gdlint/gdformat
python3 tools/check_game.py         # importazione, lint, test, avvio, apertura dell'editor
python3 tools/check_game.py --visual shot.png   # in più: screenshot della scena principale
```

- `GODOT_BIN=/percorso/godot` usa un binario già presente (ne viene controllata la versione, non il checksum).
- SHA-512 fissati in `tools/setup_godot.py` (valori ufficiali di `SHA512-SUMS.txt` della release 4.8-stable):
  - Linux x86_64: `3b56f9fe…2193b`
  - Windows x86_64: `77434f77…dd9b7a`
- Su **Windows** (PC con GPU) gli script sono predisposti (download dello zip win64 e uso del binario `console`; **non verificato**: nessun PC Windows raggiungibile da questa sessione); `--visual` usa la GPU
  reale invece di Xvfb. Su Linux senza display usa `xvfb-run` (rendering software Mesa: vale per la
  resa, **non** per le prestazioni).
- Aprire l'editor: `tools/.bin/godot-4.8-stable/<eseguibile> --editor --path game`.

## Test

Runner interno (`tests/run_tests.gd`), nessuna dipendenza esterna:

```bash
GODOT=$(python3 tools/setup_godot.py --print-path)
$GODOT --headless --path game --script res://tests/run_tests.gd
$GODOT --headless --path game --script res://tests/run_tests.gd -- --filter=test_player_input
$GODOT --headless --path game --script res://tests/run_tests.gd -- --dir=res://tests/fixtures   # deve uscire con 1
```

- File `tests/unit/test_*.gd` che estendono `TestCase`; metodi `test_*` (anche con `await`).
- Un test senza asserzioni è un fallimento; nessun test trovato = codice di uscita 1.
- Gli errori di script non fanno fallire il runner da soli: `tools/check_game.py` legge anche
  `SCRIPT ERROR` / `Parse Error` dall'output e li tratta come fallimenti.
- `tests/fixtures/` contiene test che **devono** fallire: verificano che il runner segnali i fallimenti.

## Provare il prototipo

```bash
GODOT=$(python3 tools/setup_godot.py --print-path)
$GODOT --path game                      # finestra 540×1200 (portrait); salva in user://saves/
$GODOT --path game -- --ephemeral       # senza lettura/scrittura del salvataggio
$GODOT --path game -- --seed=1234       # altro mondo (stesso seed = stesso mondo)
```

| Comando | Tastiera | Touch |
|---|---|---|
| Muoversi (360°) | WASD / frecce | joystick fluttuante: tocca a sinistra e trascina |
| Scavare | E / Spazio (tenuto) | pulsante ambra (piccone) |
| Correre | Maiusc | pulsante turchese (doppia freccia) |
| Salvare / azzerare il mondo (solo build di debug) | F5 / F9 | — |

Il personaggio scava la cella davanti a sé (la direzione è l'ultima di movimento); tenendo premuto lo scavo resta
fermo e orienta lo sguardo con lo stick. Il piccone base scava le durezze H1–H3; H4 produce scintille («troppo duro»).
Il salvataggio automatico avviene ogni ~20 s se ci sono modifiche, in pausa/perdita del focus e alla chiusura.

Screenshot di uno scenario automatico (cammino, scavo a stadi, cristalli; rendering **software**, non indica le prestazioni):

```bash
xvfb-run -a -s "-screen 0 540x1200x24" $GODOT --path game --rendering-driver opengl3 \
  res://tests/integration/capture_gameplay.tscn -- --ephemeral --outdir=/percorso/cartella
```

Il kit grafico (`assets/art/`) è prodotto da `tools/art/` (`python3 tools/art/gen_kit.py`; `check_kit.py` lo verifica):
è **procedurale, categoria 2 di Q-21, in bozza**; il giudizio finale è del proprietario in scena (D-05).

## Struttura

`core/` (autoload `Game`, `EventBus`; `Rng`, `ViewScale`) · `world/gen/` (generazione pura e validatore) · `world/runtime/`
(`WorldModel`, `ChunkData`, delta, salvataggio, collisioni, viste dei chunk, tileset) · `world/fx/` (effetti di scavo) ·
`world/world_root.gd` (grafo di nodi, luci, autosalvataggio) · `player/` (input, cinematica, scavo, camera, `Player`) ·
`ui/` (controlli touch) · `shaders/` (post-elaborazione) · `assets/art/` · `tests/` (unit, fixtures, integration).
Le altre cartelle di `docs/TECHNICAL_DESIGN.md` §2.5 contengono solo `.gitkeep`.

`main.tscn`: `SubViewportContainer` (NEAREST, scala intera `k` da `ViewScale`, P-01) con `SubViewport` dove vive
`WorldRoot`; `UILayer` con i controlli touch a risoluzione nativa; `Overlay`. La scala definitiva per formato è lo spike S6 (non eseguito).

## Limiti noti

- **Export Android non eseguito**: mancano SDK/NDK/build-tools e `dl.google.com` non è raggiungibile.
- Nessuna misura su dispositivo; ogni prestazione resta «non eseguita» (spike S1–S10). I tempi misurati nel container
  (generazione ≈6 ms/chunk, costruzione vista ≈3 ms/chunk headless) **non** valgono per un telefono.
- Controlli touch verificati con eventi simulati e con il mouse emulato, **non** su touchscreen reale.
- Nessun audio, nessun menu, nessun HUD testuale, nessuna creatura: fuori dal perimetro di M1.
- Una sola sezione di mondo (4×6 chunk = 128×192 celle) per il prototipo; le viste dei chunk non usano ancora un pool.
- Sfarfallio della lampada ≤ 2,3 Hz con interruttore `reduced_effects` (non ancora esposto in un menu impostazioni).
