# BELOW ZERO — progetto Godot (`game/`)

Stato: **M1** (primo prototipo giocabile) più una **prima implementazione parziale di M2** (sopravvivenza, giacimenti, crolli, morte e zaino, una creatura, un evento orrorifico, HUD, accessibilità minima; elenco di ciò che manca in `docs/DEVELOPMENT_ROADMAP.md` §5.5), verificata **solo nel container** (headless + rendering software). Nessuna misura su dispositivo.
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
| Estrarre da un giacimento / recuperare uno zaino lasciato | E / Spazio (tenuto, azione contestuale) | pulsante ambra |
| Posare un puntello (davanti a sé) | Q | pulsante piccolo sopra il pulsante di scavo |
| Impostazioni (effetti ridotti, scala HUD 80–150%, volumi, nuova spedizione) | clic sul pulsante a tre barre | pulsante a tre barre in alto a destra |
| Salvare / azzerare il mondo / evento orrorifico (solo build di debug) | F5 / F9 / F6 | — |

Il personaggio scava la cella davanti a sé (la direzione è l'ultima di movimento); tenendo premuto lo scavo resta
fermo e orienta lo sguardo con lo stick. Il piccone base scava le durezze H1–H3; H4 produce scintille («troppo duro»).
Il salvataggio automatico avviene ogni ≈3 minuti [B-18], a ogni evento importante (morte, crollo, puntello, recupero dello zaino), in pausa/perdita del focus, al cambio di livello e alla chiusura (formato 3: livello attivo, piano congelato, mondo modificato e giacimenti esauriti per livello, statistiche, zaino, zaini lasciati con il loro livello, puntelli, creatura). I salvataggi precedenti (formato 2, `gen_version` 2) si caricano e continuano nel mondo a un livello con cui sono nati (Q-19); «Nuova spedizione» nelle impostazioni (due tocchi) archivia il salvataggio (`.prev`, poi `.prev2`…; mai sovrascritto) e avvia un mondo nuovo a due livelli con un seme diverso da quello archiviato (mostrato nelle impostazioni; `--seed=A3F2-91C4` o `--seed=12345` lo riproduce). Il formato 3 porta anche la memoria della mappa (campo facoltativo `map`).

Giocare M2: i giacimenti (vene ocra con scintillii) si estraggono tenendo premuta l'azione davanti a essi; le zone con crepe sul pavimento sono **fragili** (scavare vicino provoca un crollo dopo un avviso di 3 s: i puntelli lo evitano); se Salute arriva a 0 si torna alla base e lo zaino resta nel punto della morte (freccia al bordo dello schermo, tenere premuto l'azione sullo zaino per recuperarlo); la creatura alta nella camera lontana si ritira se la lampada la illumina (cono verso cui si guarda) e colpisce dopo un annuncio di 0,7 s.

Due livelli (ciclo 2, `gen_version` 3): il mondo nasce dal mini-piano (`world/plan/`, 22–26 nodi). In una camera del livello 0 c'è un pozzo con una scala: vicino al pozzo il pulsante d'azione mostra la scala e, tenuto premuto ≈0,6 s, si scende; al livello 1 si arriva alla stessa (x, y) e dal piede della scala si risale allo stesso modo. Le modifiche di ciascun livello restano; morendo al livello 1 lo zaino resta lì e si torna alla stazione del livello 0. Ciclo 3: il mondo è `gen_version` 4 (16 moduli neutri, 5 landmark per mondo, temi di area, oggetti di scena e decalcomanie); la discesa e la risalita sono animate (≈0,85 s); il pulsante mappa apre la mappa multilivello (mondo in pausa); una creatura per livello, che può seguire il giocatore dal pozzo con preavviso sonoro e si aggira a distanza (PROWL) senza attaccare direttamente.

Ciclo 4 (`gen_version` 5, nuovo predefinito): nella stazione c'è un **terminale** (azione tenuta ≈0,6 s) che apre il pannello «Stazione»: scorta di minerale e preparazione di un puntello (2 minerale), cavità rilevate (direzione, distanza, livello), registro. Uscendo dalla zona della stazione parte la spedizione, rientrando il minerale entra nella scorta e Salute ed Energia si ripristinano. Oggetti nei moduli, con la stessa pressione tenuta e un solo uso (stato salvato): cassa di rifornimenti (puntelli), colonnina (Energia), armadietto (Salute), lampada di servizio (accesa = **rifugio** dove la creatura non agisce), reperto anonimo. I **nascondigli** sono tasche chiuse raggiungibili solo scavando 2–3 celle in fondo a un cunicolo cieco. La creatura ascolta scavo e corsa, cerca, lascia tracce; luce e suono reagiscono alla minaccia; l'audio cambia per area. I mondi creati prima (gen ≤ 4) si caricano ma non hanno terminale né oggetti. Valori provvisori, nessuna misura su dispositivo.

Screenshot di uno scenario automatico (cammino, scavo a stadi, cristalli; rendering **software**, non indica le prestazioni):

```bash
xvfb-run -a -s "-screen 0 540x1200x24" $GODOT --path game --rendering-driver opengl3 \
  res://tests/integration/capture_gameplay.tscn -- --ephemeral --outdir=/percorso/cartella
```

Il kit grafico (`assets/art/`) è prodotto da `tools/art/` (`python3 tools/art/gen_kit.py`; `check_kit.py` lo verifica):
è **procedurale, categoria 2 di Q-21, in bozza**; il giudizio finale è del proprietario in scena (D-05).

## Build Android di debug

`game/export_presets.cfg` (preset «Android Debug», arm64-v8a, Compatibility, portrait, senza Gradle) e
`.github/workflows/android-debug.yml` compilano un APK **di debug** per le prove su dispositivo: controlli
(`check_docs`, `check_game`, lint, test) → template ufficiali 4.8-stable (SHA-512 fissato) → export → verifica
(`tools/android/verify_apk.py`: ZIP, package, ABI, orientamento, renderer, firma) → Artifact; un secondo job prova
l'avvio su emulatore x86_64 (GPU software, nessuna prestazione). Il job `publish-apk` allega il pacchetto (APK, sha256, report, esito e screenshot dell'emulatore) come **nota Git** `refs/notes/apk` al commit sorgente, senza branch: si recupera con `git fetch origin +refs/notes/apk:refs/notes/apk` e `git cat-file blob "$(git notes --ref=apk list <commit>)"`; il repository è pubblico, quindi l'APK di debug lo è. Il test su emulatore usa ANGLE (`-gpu swangle_indirect`) e fallisce se uno shader non si collega o se la sonda di rendering `RENDER_CHECK` (build di debug, `core/render_probe.gd`) non vede disegnato un elemento 2D illuminato. Nessun segreto: la chiave di firma è effimera, quindi
una nuova build va installata dopo aver **disinstallato** la precedente. Identificativo, versione e firma sono
provvisori (**Q-26**; la firma di release è in Q-23). La pipeline è eseguita in CI e l'APK è provato **solo su emulatore**: su un
dispositivo reale **nulla è verificato**; `tools/test_android_tools.py` prova i parser.

## Struttura

`core/` (autoload `Game`, `EventBus`; `Rng`, `ViewScale`) · `world/gen/` (generazione pura e validatore) · `world/runtime/`
(`WorldModel`, `ChunkData`, delta, salvataggio, collisioni, viste dei chunk, tileset) · `world/fx/` (effetti di scavo) ·
`world/world_root.gd` (grafo di nodi, luci, autosalvataggio) · `player/` (input, cinematica, scavo, camera, `Player`) ·
`ui/` (controlli touch, HUD, pannello impostazioni) · `systems/` (statistiche, zaino, crolli, zaini lasciati, tensione) · `creatures/` (cervello, mappa di distanze, attore) · `shaders/` (post-elaborazione, materiale del contenitore del viewport) · `world/plan/` (mini-piano) · `assets/art/` · `tests/` (unit, fixtures, integration).
Le altre cartelle di `docs/TECHNICAL_DESIGN.md` §2.5 contengono solo `.gitkeep`.

`main.tscn`: `SubViewportContainer` (NEAREST, scala intera `k` da `ViewScale`, P-01) con `SubViewport` dove vive
`WorldRoot`; `UILayer` con i controlli touch a risoluzione nativa; `Overlay`. La scala definitiva per formato è lo spike S6 (non eseguito).

## Limiti noti

- **Export Android solo in CI**: nel container mancano SDK/NDK/build-tools e `dl.google.com` non è raggiungibile; l'APK è costruito dalla pipeline in `.github/workflows/` e provato solo su emulatore (vedi sopra).
- Nessuna misura su dispositivo; ogni prestazione resta «non eseguita» (spike S1–S10). I tempi misurati nel container
  (generazione ≈6 ms/chunk, costruzione vista ≈3 ms/chunk headless) **non** valgono per un telefono.
- Controlli touch verificati con eventi simulati e con il mouse emulato, **non** su touchscreen reale.
- **Audio solo segnaposto** generato dal codice (nessuna musica: il cursore «Musica» regola un bus vuoto, Q-06); nessun menu principale; scena narrativa **non implementata**. Due livelli giocabili dal mini-piano: raggiungibilità verificata sulla geometria reale (200 seed) e percorsa camminando su 5 seed, non su dispositivo; le altre quattro regioni non esistono; i moduli sono 16 e neutri (nessun contenuto narrativo); mappa senza marcatori né scanner. Tutti i valori di bilanciamento (B-xx) sono provvisori. Q-24 (luce direzionale vs lampada circolare) e Q-25 (scavo di un giacimento intatto, P-35) sono aperte.
- Una sola sezione di mondo (4×6 chunk = 128×192 celle) per il prototipo; le viste dei chunk non usano ancora un pool.
- Sfarfallio della lampada ≤ 2,3 Hz; effetti ridotti, scala HUD e volumi (generale, musica, effetti) si cambiano dal pannello impostazioni (salvati in `user://settings.cfg`).
