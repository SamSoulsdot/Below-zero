# BELOW ZERO — Technical Design (Godot 4 / GDScript)

> Versione 0.2 — baseline (2026-12-13). Le decisioni sono tracciate in `OPEN_QUESTIONS.md`; il tag `[P-nn]` indica una scelta di progetto con stato di valutazione nel registro (non più «proposta non esaminata»).
> **Nessun codice di produzione è definito qui**: solo architettura, strutture dati, interfacce e algoritmi in forma di schizzo. Il progetto Godot è in `game/` (M0, 2026-12-13): contiene l'ossatura e il prototipo M1 (chunk, generazione, scavo, luce, salvataggio, touch); lo stato di implementazione e di verifica è in `DEVELOPMENT_ROADMAP.md` §3.3.
> Legenda: **[C-nn]** confermato · **[P-nn]** proposta · **[T-nn]** da verificare con uno *spike* tecnico · **[B-nn]** da bilanciare. Registro in `OPEN_QUESTIONS.md`.

---

## 1. Principi e vincoli

### 1.1 Vincoli confermati
Godot 4, GDScript, Android, portrait, offline [C-01][C-02]; 2D top-down inclinata [C-03]; generazione ibrida deterministica da seed con validazione e delta separato [C-12]; caricamento per chunk; persistenza completa [C-32]; compatibilità Android per effetti e illuminazione [C-28].

### 1.2 Principi architetturali

1. **Semplicità prima di tutto.** Pochi sistemi, ognuno con una responsabilità, comunicazione via segnali. Niente framework interni, niente ECS generico (§22).
2. **Dati come Risorse.** Il contenuto è nei file `Resource` (`.tres`) e in moduli di scena: aggiungere un oggetto/creatura/beat non richiede codice.
3. **Simulare poco, rappresentare bene.** Griglia di celle, zone discrete per gas/acqua, FSM per creature.
4. **Il mondo è dati + vista.** `ChunkData` (puro dato, thread-safe) è separato dai nodi che lo mostrano. Ciò abilita test headless, thread e salvataggi.
5. **Determinismo come proprietà testata.** Ogni funzione che entra nella generazione è pura e coperta da test d'hash.
6. **Android reale come riferimento**, non l'emulatore: spike su dispositivo prima di decisioni (§18).

### 1.3 Target e budget (da validare [T-05][T-09])

| Voce | Target proposto |
|---|---|
| **Requisito minimo di riferimento** (provvisorio, Q-13) | **3 GB di RAM** (decisione provvisoria del proprietario); parametri tecnici provvisori del responsabile: Android 8+ (API 26, da confermare in T-14), arm64, GPU classe Mali-G52 / Adreno 610. **Non è una garanzia di compatibilità** |
| **Target principale** | Dispositivi Android di fascia media |
| **Dispositivo di riferimento per i test** | **Non ancora identificato**; la scelta resta aperta e va confermata esplicitamente (Q-22). I test sono obbligatori su hardware fisico reale; finché non c'è un dispositivo le misure sono «non eseguite» |
| **Consigliati** | ≈6 GB RAM, GPU classe Adreno 619 / Mali-G77 o superiore |
| Frame rate | 60 fps target; modalità risparmio 30 fps |
| RAM (PSS) | ≤450 MB a regime, picco ≤600 MB |
| Texture (VRAM) | ≤150 MB |
| Dimensione AAB | <150 MB [T-13] |
| Avvio a freddo | ≤6 s |
| Caricamento nuovo chunk visibile | nessun hitch >33 ms |
| Frame time (picco) | 95° percentile <16,6 ms; mai >33 ms |

### 1.4 Versione del motore
Serie **Godot 4.x stabile più recente** al momento dell'avvio (**4.8-stable**, scelta in M0), **bloccata per progetto** (nessun aggiornamento a metà sviluppo senza test di regressione sulla generazione, [T-03]). Uso di `TileMapLayer` (non il vecchio `TileMap`), tipizzazione statica GDScript ovunque.

---

## 2. Architettura generale

### 2.1 Livelli

```
┌───────────────────────────────────────────────────────────────┐
│ PRESENTAZIONE   UI/HUD · Mappa · Inventario · Schermate base  │  Control (risoluzione nativa)
├───────────────────────────────────────────────────────────────┤
│ MONDO VISTO     World (Node2D) in SubViewport a bassa risol.  │  Chunk views · Player · Creature · Luci · FX
├───────────────────────────────────────────────────────────────┤
│ SISTEMI         Dig · Light/Energy · Inventory · AI · Hazards │  Node/RefCounted di dominio
│                 Story/Tension · Map/Explore · Audio           │
├───────────────────────────────────────────────────────────────┤
│ DATI / DOMINIO  WorldPlan · ChunkData · Delta · GameState     │  RefCounted/Resource (no nodi)
│                 Content registry (ItemDef, CreatureDef, …)    │
├───────────────────────────────────────────────────────────────┤
│ SERVIZI         SaveSystem · Settings · RNG · Threading       │  Autoload / RefCounted
└───────────────────────────────────────────────────────────────┘
```

**Regola di dipendenza**: i livelli superiori conoscono quelli inferiori; i sistemi comunicano tra loro **tramite segnali dell'`EventBus`** (o segnali locali), mai via riferimenti incrociati diretti.

### 2.2 Autoload (massimo 6)

| Autoload | Responsabilità |
|---|---|
| `Game` | Macchina a stati globale (Menu, Base, Spedizione, Mappa, Pausa), caricamento/scambio scene, orchestrazione avvio/salvataggio |
| `EventBus` | Segnali globali tipizzati (vedi §2.4) |
| `Content` | Registro di tutte le definizioni (`ItemDef`, `ToolDef`, `CreatureDef`, `ModuleDef`, `BeatDef`, ecc.), caricate all'avvio da cartelle |
| `SaveSystem` | Salvataggio/caricamento, migrazioni, backup, autosave scheduling (§16) |
| `Settings` | Impostazioni, accessibilità, difficoltà, layout controlli (persistite) |
| `AudioDirector` | Bus, cue musicali, ambienti, indicatori sonori (§17) |

`WorldState` (flag narrativi, progressione, inventario) **non è un autoload**: è un oggetto `GameState` (RefCounted) posseduto da `Game`, passato per riferimento; ciò facilita test e salvataggio.

### 2.3 Convenzioni

- Tipizzazione statica obbligatoria (`var x: int`, `func f(a: Vector2i) -> bool`); `class_name` per i tipi condivisi.
- File = una responsabilità; nome snake_case; classi PascalCase; costanti MAIUSCOLE.
- Niente `get_node("../..")`: riferimenti esportati o iniettati.
- Segnali verbo-passato (`chunk_loaded`, `cell_dug`); funzioni pubbliche con docstring (`##`).
- Nessuna allocazione per frame nei percorsi caldi (array tipizzati, pool).
- **Tempo di gioco**: tutto ciò che dipende dal tempo di spedizione usa il `GameClock` (§4.5), mai `Time` direttamente.

### 2.4 EventBus (segnali principali)

`cell_dug(level, cell)` · `deposit_extracted(level, cell, id, qty)` · `item_picked(item_id, qty)` · `document_read(id)` · `sample_analyzed(id)` · `area_entered(area_id)` · `region_entered(region_id)` · `station_activated(id)` · `player_damaged(src, amount)` · `player_died(pos)` · `backpack_dropped(id, pos)` · `noise_emitted(pos, loudness, kind)` · `flag_set(key, value)` · `beat_fired(id)` · `tension_changed(v)` · `level_changed(old, new)` · `chunk_loaded/unloaded(key)` · `setting_changed(key)`.

### 2.5 Struttura cartelle del progetto (proposta)

```
res://
  core/            game.gd, event_bus.gd, game_state.gd, clock.gd, rng.gd, settings.gd
  data/            definizioni (.tres): items/ tools/ creatures/ modules/ beats/ docs/ regions/ recipes/ analyses/
  world/
    plan/          world_plan.gd, plan_generator.gd, plan_validator.gd, progression_sim.gd
    gen/           chunk_generator.gd, cave_carver.gd, geology.gd, deposits.gd, module_stamper.gd
    runtime/       chunk_manager.gd, chunk_view.gd, chunk_data.gd, delta_store.gd, grid_collision.gd
  player/          player.tscn, player.gd, player_input.gd, tools/
  creatures/       creature.tscn, brains/, perception.gd, noise_bus.gd
  hazards/         collapse.gd, gas_zone.gd, water_volume.gd
  systems/         dig.gd, extraction.gd, energy.gd, inventory.gd, interaction.gd, map_explore.gd, tension.gd, story.gd
  base/            base.tscn + stanze, lab, workbench, furnace, archive
  ui/              hud/, inventory/, map/, archive/, menus/, theme/
  fx/              lighting/, particles/, shaders/
  audio/           music/, ambience/, sfx/
  assets/          art/ (atlas, tilesets, sprites), fonts/
  modules/         (moduli ambientali autoriali: .tscn)
  tests/           unit/, integration/, perf/
  tools/           (script da editor: validazione moduli, export seed report)
```

---

## 3. Scene e nodi

### 3.1 Scena principale e rendering a bassa risoluzione [P-01][T-06]

```
Main (Node)
├── WorldViewportContainer (SubViewportContainer, stretch=true, scala intera, filtro NEAREST)
│   └── WorldViewport (SubViewport, ~270×600 logico)
│       └── WorldRoot (Node2D)  ← istanziato per la spedizione
├── UILayer (CanvasLayer)        ← HUD, menu, mappa: risoluzione nativa, scaling per dp
└── Overlay (CanvasLayer)        ← transizioni, fade, avvisi
```

- Il **mondo** è renderizzato in un `SubViewport` a risoluzione logica ridotta con **scala intera `k`**; la larghezza logica è **derivata** (`W_log = floor(W_fisica / k)`, `k` scelto in modo che `W_log` cada in 240–320 px), l'altezza è `floor(H_fisica / k)` con un tetto; l'eventuale eccedenza (<k pixel fisici) è assorbita da bordo o sfondo. Dettagli e analisi in §3.6.
- **UI nativa**: font e controlli in risoluzione fisica con scaling per densità (dp), garantendo target tattili ≥48 dp. Il pixel art della UI è scalato a multipli interi.
- Gestione di notch, safe area, aspect ratio estremi (19,5:9 – 21:9), tablet in portrait, pieghevoli: spike [T-06].

### 3.2 Spedizione (WorldRoot)

```
WorldRoot (Node2D)
├── ChunkLayer (Node2D)            ← ChunkView per chunk attivi
│   └── ChunkView ×N               ← TileMapLayer (floor) + TileMapLayer (walls, y-sort) + Node2D props/deco
├── EntityLayer (Node2D, y_sort)   ← Player, Creature, Pickups, Zaini, Strutture
├── FxLayer (Node2D)               ← Particelle, decal temporanei, razzi
├── LightingLayer                  ← CanvasModulate (ambiente scuro) + PointLight2D (lampada, razzi, cristalli)
├── PostFx (CanvasLayer nel viewport) ← ColorRect con shader di quantizzazione/dither/distorsioni percettive
├── Camera2D (script camera)
└── Systems (Node)                 ← ChunkManager, DigSystem, Explorer, TensionDirector, StoryDirector, NoiseBus, HazardManager
```

### 3.3 Player

```
Player (Node2D con movimento custom su griglia)
├── Sprite (AnimatedSprite2D / sprite layer: corpo + strumento)
├── Lamp (PointLight2D, texture a bande, shadow abilitato [T-02])
├── InteractionProbe (logica di bersaglio: nessuna fisica, query su griglia/entità)
├── AudioStepPlayer
└── Components: Mover · Health · EnergyComp · InventoryComp · Toolbelt · Noise
```

**Nota**: il giocatore **non** usa `CharacterBody2D` con fisica del terreno: collisione su griglia custom [P-07] (§9.5).

### 3.4 Base

La base è una **scena autoriale** (non procedurale) a risoluzione/scala identica, con stanze come sotto-scene (`BaseRoom`) che si **sbloccano** per flag. Contiene: console di salvataggio, stazione di calata, banco, fornace, laboratorio, archivio, deposito, scambio. L'entrata/uscita avviene tramite `Game`. In base il `GameClock` è fermo.

### 3.5 UI

`HUD` (Control), `InventoryScreen`, `MapScreen`, `ArchiveScreen`, `PrepScreen`, `LabScreen`, `WorkbenchScreen`, `SettingsScreen`, `DeathOverlay`. Tutte caricate on-demand; HUD sempre presente in spedizione.

### 3.6 Analisi di fattibilità di P-01 (risoluzione e leggibilità mobile)

| Larghezza fisica | `k` | `W_log` | Altezza tipica | Tile 16 px in mm* | Note |
|---|---|---|---|---|---|
| 720 | 3 | 240 | 1600 → 533 | ≈2,9 | Minimo accettabile: verificare leggibilità |
| 1080 | 4 | 270 | 2400 → 600 | ≈3,9 | Caso di riferimento |
| 1080 (2340) | 4 | 270 | 585 | ≈3,9 | |
| 1440 | 5 | 288 | 3200 → 640 | ≈3,9 | Regola: `k` minimo con `W_log ≤ 320` (qui k=5; k=6 darebbe 240) |
| 1200 (tablet portrait 1920) | 4 | 300 | 480 | ≈5,5 | Tablet: più spazio, nessun ingrandimento |

\* stima su densità tipiche; **da misurare** su schermi reali (T-06).

- **Rischi**: personaggio troppo piccolo a 720 px; rapporti di aspetto molto allungati; notch/safe area. **Mitigazioni**: tetto all'altezza logica, UI nativa separata (target ≥48 dp), tile/protagonista congelati solo dopo S9 (P-02).
- **Test di accettazione (S6/S9)**: pareti, passaggi e pericoli distinguibili a 3 celle su ≥3 formati e a 3 luminosità; nessun mixel durante il movimento; HUD fuori da notch e barre.
- **Esito**: P-01 approvato con modifiche; i numeri restano provvisori fino a G0.

---

## 4. Struttura dei sistemi

### 4.1 Responsabilità e relazioni

| Sistema | Responsabilità | Dipende da | Pubblica |
|---|---|---|---|
| `ChunkManager` | Anello di chunk attivi, generazione, scaricamento, applicazione dei delta | `WorldPlan`, `ChunkGenerator`, `DeltaStore` | `chunk_loaded/unloaded` |
| `DigSystem` | Scavo, estrazione, aggiornamento celle e vicini, stabilità | `ChunkManager`, `Content` | `cell_dug`, `deposit_extracted`, `noise_emitted` |
| `HazardManager` | Crolli, gas, acqua | `ChunkManager`, `Clock` | `player_damaged`, eventi di pericolo |
| `Explorer` | LOS e celle esplorate, snapshot della mappa | `ChunkManager`, `Lamp` | `cells_explored` |
| `InteractionSystem` | Bersaglio contestuale, azioni standard/importanti | `ChunkManager`, entità | `interacted` |
| `Inventory` | Peso, stack, limiti, protezioni | `Content` | `inventory_changed` |
| `EnergySystem` | Energia, consumi, soglie, emergenza | `Clock`, `Settings` | `energy_changed` |
| `CreatureManager` | Creazione/scaricamento di creature, IA tick | `NoiseBus`, `LightField`, `ChunkManager` | `creature_*` |
| `NoiseBus` | Eventi di rumore con propagazione semplice | — | consumatore: creature, UI audio |
| `LightField` | Elenco sorgenti luminose per query di gameplay | luci | `is_lit(pos)` |
| `TensionDirector` | Valore di tensione, programmazione eventi | `Clock`, `Explorer`, `EnergySystem` | `tension_changed`, eventi |
| `StoryDirector` | Valutazione beat, flag, stati alternativi | `EventBus`, `GameState` | `beat_fired` |
| `MapSystem` | Aggregazione dati per UI mappa multilivello | `Explorer`, `DeltaStore` | — |
| `SaveSystem` | Serializzazione, autosave | tutto (via `GameState`) | `saved`, `loaded` |

### 4.2 Flusso dati di un'azione (esempio: scavo)

```
Input (pulsante azione) → InteractionSystem sceglie bersaglio → DigSystem.begin(cell)
  → timer di scavo (Clock) con feedback (crepe/audio) → DigSystem.finish():
     ChunkData.set_cell(…) + DeltaStore.record(…) + aggiornamento autotile dei 9 vicini (ChunkView)
     → EventBus.cell_dug → Explorer(rivela), NoiseBus(rumore), Story(trigger), Hazard(stabilità)
```

### 4.3 Stato di gioco (`GameState`)

`flags: Dictionary[String, Variant]`, `inventory: InventoryState`, `equipment`, `hotbar`, `unlocks (blueprints, rooms, stations)`, `archive (documents, samples, leads, hypotheses)`, `player (pos, level, health, energy)`, `backpacks: Array[BackpackRecord]`, `world_seed`, `gen_version`, `plan` (congelato), `explored/maps`, `settings snapshot`, `clock totals`.

### 4.4 Stati globali (`Game`)

`BOOT → MENU → BASE ⇄ EXPEDITION ⇄ (MAP | INVENTORY | PAUSE)`; `DEATH` transita verso `BASE`. L'ingresso in `MAP/INVENTORY/PAUSE/BASE` **ferma** il `GameClock` [C-31].

### 4.5 `GameClock`

Fornisce `delta` di spedizione (0 se in pausa/base/menu). Tutti i sistemi dipendenti dal tempo (Energia, IA, hazard, tensione, timer di scavo) usano `GameClock.delta` o ascoltano `clock_tick`. Su `NOTIFICATION_APPLICATION_PAUSED` e `FOCUS_OUT` il clock si ferma e si innesca un autosave.

---

## 5. Dati e contenuti

### 5.1 Definizioni come `Resource`

| Classe | Campi principali |
|---|---|
| `ItemDef` | id, nome (chiave l10n), tipo (materiale/consumabile/strumento/reperto/chiave), peso, stack, icona, protezione (non scartabile), tag |
| `ToolDef` | estende ItemDef: slot, potenza, durezza massima, consumo di Energia, effetti |
| `RecipeDef` | id, stazione (fornace/banco), input, output, requisito (progetto sbloccato) |
| `BlueprintDef` | id, ricetta/strumento sbloccato, condizione di sblocco (analisi/documento) |
| `TileDef` | id, tipo (solido/aperto/liquido), durezza, loot table, atlante, variante autotile, suono |
| `DepositDef` | id, materiale, durezza, rese, sprite, colore semantico |
| `CreatureDef` | id, sprite set, statistiche, `perception` (vista/udito/luce), `behaviors[]`, telegraph, audio, persistenza, regione, ruolo narrativo |
| `ModuleDef` | id, scena (`.tscn`) o dati compatti, dimensioni, porte, tag, regione, peso di scelta, vincoli di posizionamento, marker (documenti, spawn, loot, ancore) |
| `BeatDef` | id, condizioni, effetti, priorità, ripetibilità, ancoraggio (nodo del plan) |
| `DocumentDef` | id, tipo, autore, testo (chiave l10n), regione, beat collegato, contraddizione, compatibilità interpretativa (metadati interni) |
| `AnalysisDef` | id, campione, strumento richiesto, varianti di risultato per stato |
| `RegionDef` | id, palette, set di tile, parametri di generazione, ambienti sonori, musica |
| `HazardDef` | id, tipo, segnali, danno, contromisure |

### 5.2 ID e versioni
ID stringa stabili `snake_case`; mai riutilizzati. Un `content_version` globale e un `gen_version` per la generazione (§6.9). I contenuti sono caricati da `Content` all'avvio con validazione (id duplicati, riferimenti rotti).

### 5.3 Moduli ambientali (`ModuleDef` + scena)

Un modulo è una **scena editor** con uno o più `TileMapLayer` e **marker** (`Marker2D` con tipo: `port`, `doc_slot`, `spawn_creature`, `loot`, `light`, `anchor`, `hazard`). In fase di build viene **compilato** in un formato compatto (`PackedInt32Array` per celle, lista di marker) per lo stamping a runtime senza istanziare nodi. Regole [P-31]: dimensione ≤32×32 (set piece multi-chunk fino a 64×64); **specchiatura orizzontale** consentita, **nessuna rotazione** (il 3/4 e l'illuminazione non reggono rotazioni).

### 5.4 Localizzazione [P-34]
Tutti i testi sono chiavi (`tr()` / CSV o PO di Godot); italiano come lingua primaria di scrittura, inglese come localizzazione prevista (Q-05, conferma commerciale aperta); UI con +30% di spazio per l'espansione del testo. I documenti lunghi stanno in file di testo per chiave, non nel codice.

---

## 6. Generazione procedurale deterministica

### 6.1 Panoramica a due fasi [P-04]

```
FASE A (una volta, nuova partita)           FASE B (continua, on-demand)
SEED ─► WorldPlan ─► validazione ─► FREEZE   (plan, coord chunk) ─► ChunkData ─► (+Delta) ─► ChunkView
         (grafo di nodi/connettori)   │       generazione locale, pura, senza stato globale
                                      └─► salvato nel salvataggio
```

**Perché due fasi**: il plan è piccolo (KB), controlla *tutto ciò che deve essere garantito* (raggiungibilità, beat, risorse, ritmo) ed è **salvato**; la geometria di dettaglio è derivata e *rigenerabile*. Questo isola il rischio di non-determinismo cross-device/versione: se la geometria di un chunk non è mai stata visitata, non esiste nulla da rompere; se è stata visitata, il delta è relativo a una versione di generazione registrata (§6.9).

### 6.2 RNG e determinismo [P-06][T-03]

- **RNG proprio** basato su hash intero a 64 bit (es. SplitMix64/PCG con aritmetica a interi), implementato in GDScript; **non** si usa `RandomNumberGenerator`/`FastNoiseLite` per decisioni *strutturali* (le loro implementazioni possono variare tra versioni del motore o piattaforme).
- Funzioni pure: `hash(seed, level, x, y, salt) -> int`; `rand_range_int(h, a, b)`.
- **Rumore intero**: value-noise e rumori derivati con soli interi/fixed-point (nessun `float` nelle decisioni che alterano la topologia). I `float` sono ammessi solo per effetti puramente visivi non salvati.
- **Seed derivati**: `seed_plan = H(seed, "plan", attempt)`, `seed_chunk = H(seed, level, cx, cy, gen_version)`, `seed_feature = H(seed_chunk, feature_id)`.
- **Indipendenza dall'ordine**: il contenuto di un chunk dipende **solo** da `(seed, plan, coordinate, gen_version)` e da una **finestra di alone** (halo) di ≤16 celle calcolata a partire da funzioni pure di coordinate globali. **Test**: generare i chunk in ordini casuali produce gli stessi byte.

### 6.3 Il World Plan

**Dati**:
- `levels`: lista di quote con regione dominante e fascia di transizione.
- `nodes`: `{id, level, pos(tile), size, kind, region, tags, module_id?, anchor?}`; `kind` ∈ `station | chamber | junction | landmark | set_piece | secret | shaft_head | …`.
- `edges`: `{a, b, kind, width, gate?, one_way?}`; `kind` ∈ `gallery | shaft | ramp | stairs | lift | hidden | flooded | collapsed`. `gate` = capacità richiesta (strumento/flag).
- `anchors`: beat, documenti, scene, set piece assegnati ai nodi.
- `resources`: bilancio per materiale/regione.
- `veins`: origini di giacimenti (posizione + tipo + quantità) *in coordinate globali*.
- Dimensione attesa: 300–800 nodi, ~100–300 KB serializzati; compressione ZSTD.

**Pipeline** (deterministica):
1. **Disposizione**: fasce di profondità per regione, «distretti» orizzontali per livello.
2. **Ancore**: posizionamento di stazioni, beat obbligatori, set piece, aree memorabili con vincoli (§`NARRATIVE_DESIGN.md` §10).
3. **Nodi minori**: Poisson-disk per camere e giunzioni, tipologia per regione.
4. **Grafo**: Delaunay semplificato/MST + archi extra per cicli (obiettivo: 25–35% di archi non-ponte), connettori verticali (rampe, scale, pozzi, ascensori) tra livelli.
5. **Gating**: assegnazione di ostacoli (§GDD 5.18) con **regola dell'antecedente** e **dei permanenti**.
6. **Risorse e POI**: giacimenti, depositi, documenti nei loro slot, creature, pericoli (budget per area).
7. **Validazione** (§6.5). Se fallisce → `attempt += 1` (deterministico) fino a N=20 (limite tecnico; criterio di accettazione ≥99% entro 10, S10); se tutti falliscono è un *bug* del generatore (log + fallback a plan statico di emergenza).

### 6.4 Generazione dei chunk (Fase B)

Input: `(level, cx, cy)`. Output: `ChunkData`. Passi:

1. **Query del plan**: nodi/archi che intersecano il chunk (indice spaziale a griglia).
2. **Base**: tutto solido; **geologia** a strati: `rock_type` e durezza da rumore intero a bande + fratture (zone «fragili»), dipendenti dalla regione (con blending in transizione).
3. **Scavo naturale**: per ogni arco → corridoio (polilinea rasterizzata di waypoint interi + larghezza + jitter intero); per ogni nodo → caverna: *cellular automata* intero su regione (chunk + alone) con seed derivato dal nodo; oppure **stamping di modulo**.
4. **Smoothing**: 2 iterazioni di CA con alone (garantisce continuità ai bordi).
5. **Moduli**: stamping (con specchiatura) e fusione con la geometria circostante; i marker generano spawn, documenti, luci, ancore.
6. **Caratteristiche**: vene (da `veins` globali del plan e da *feature points* su griglia hash per le vene minori), sacche di gas, bacini, tane, decorazioni, tessuti biologici (regione 4), rovine (regione 5).
7. **Pericoli**: zone fragili, gas, volumi d'acqua, trappole ambientali (budget per area).
8. **Validazione locale**: porte/connettori del plan aperti e collegati al centro del nodo (flood-fill nel chunk); eventuale *riparazione deterministica* (scavo di corridoi minimi).
9. **Output**: `ChunkData` (array piatti, §7.2) + lista di entità iniziali (spawn point).

**Costo atteso**: ~1024 celle × (CA 2 iterazioni × 9 vicini) ≈ 20–50k operazioni → **worker thread oppure single-thread a tempo spalmato** (la seconda modalità è requisito, il worker un'ottimizzazione [P-05]); budget ≤50 ms [T-04].

### 6.5 Validazione

**A livello di plan (completa, a nuova partita; ≤2 s)**:
- Connessione, raggiungibilità di ogni nodo obbligatorio dalla base.
- **Simulazione di progressione**: stato = `(capacità, flag)`; espande archi con `gate ⊆ capacità`; le capacità si ottengono in nodi/ricette dichiarati. Verifica: tutti i beat M raggiungibili; ordine parziale rispettato; **nessuno stato morto** (da ogni stato raggiunto è possibile tornare a una stazione).
- **Regola del ritorno** per ogni arco unidirezionale.
- **Alternative**: tra regioni consecutive ≥1 ciclo; per ogni gate non essenziale, via alternativa.
- **Budget risorse**: Σ materiale ≥150% del fabbisogno (verificato anche con il moltiplicatore minimo ×0,7).
- **Sommersione** [P-21]: il costo della sommersione continua massima di ogni passaggio, calcolato con consumo di attrezzatura **e lampada** al moltiplicatore peggiore (×1,4), non supera il 60% (provvisorio, da bilanciare con B-05) dell'Energia disponibile **alla soglia d'ingresso** (B-05), così che chi entra al minimo consentito abbia sempre margine; ogni passaggio lungo ha sacche d'aria.
- **Evasione** [P-41]: ogni incontro/set piece obbligatorio sul percorso ha un'annotazione di via di evasione.
- **Budget narrativo**: documenti/scene/beat nei numeri attesi; distribuzione temporale (≥1 elemento ogni ≈2 chunk del percorso critico).
- **Metrica del ritmo**: lunghezza del percorso critico tra beat consecutivi entro finestre (evita sezioni vuote o troppo dense).

**A livello di chunk (a runtime, leggera)**: le assunzioni del plan sono rispettate (porte aperte, collegamenti), moduli stampati correttamente, nessuna cella obbligatoria in roccia H∞. In build di debug: asserzioni; in release: riparazione silenziosa deterministica.

**Strumento di sviluppo**: comando headless `godot --headless --script tools/validate_seeds.gd -- --count 1000` che genera plan + un campione di chunk per N seed e produce un report (tassi di fallimento, tempi, hash). Eseguito in CI.

### 6.6 Percorsi alternativi e passaggi nascosti
Archi `hidden` (richiedono scoperta: scanner, indizio ambientale, scavo mirato) e archi *alternativi* sono inseriti dal plan; non sono mai gli unici archi del percorso critico.

### 6.7 Stanze mutevoli e mutazioni [P-24]
Un **modulo autoriale** può avere fino a **2 stati alternativi** (variante di modulo + parametri; mai geometria procedurale libera): lo stato attuale è un valore nel delta (`room_state[node_id]`). La transizione di stato avviene per beat o per condizione, **mai** mentre il giocatore guarda la cella interessata; il plan valida che *ogni stato* mantenga raggiungibilità e regola del ritorno.

### 6.8 Transizioni tra regioni
Ogni chunk ha pesi di regione `w[r]` interpolati nelle fasce di transizione; i parametri (tile, rumore, densità, ambient) sono miscelati tramite scelta pesata *deterministica* per cella (hash), non interpolazione continua.

### 6.9 Versionamento della generazione [T-03]
- **Strategia versionata [Q-19, chiusa]**: il salvataggio registra `save_version`, `gen_version`, `content_version` e il **plan congelato**.
- Dopo la 1.0 `gen_version` è **immutabile**: una modifica che altera l'output richiede una nuova `gen_version`; il generatore precedente resta nel repository (`world/gen/v{N}/`) con i test golden e continua a servire le campagne esistenti; la nuova versione si applica a nuove campagne.
- Salvataggi **alpha/beta non garantiti** compatibili (avviso esplicito).
- Contenuti aggiunti dopo il rilascio non entrano in campagne esistenti, salvo **slot riservati** previsti nel plan.
- Il determinismo cross-device è da dimostrare con S4 (T-03).

### 6.10 Cosa NON fa la generazione
Non decide i beat narrativi, non cambia con la difficoltà [P-18], non dipende dal tempo, dal dispositivo né dall'ordine di visita.

---

## 7. Gestione dei chunk

### 7.1 Parametri [P-05]
- **Dimensione**: 32×32 celle (512×512 px logici).
- **Anello di attivazione**: chunk entro raggio di Chebyshev 1 dal chunk del giocatore (3×3 = 9) *visibili e simulati*; **anello di precaricamento** raggio 2 in sola generazione dati (nessun nodo); scaricamento a raggio ≥3 con isteresi.
- Su schermo portrait (≈17×38 celle) la finestra visibile intersecherà tipicamente 2×3 chunk; l'anello 3×3 copre il movimento fino a ≥16 celle senza attese di generazione (single-thread spalmato o worker [P-05]).
- **Livelli**: il manager gestisce **un solo livello attivo**; al cambio livello, il vecchio set di chunk viene scaricato e il nuovo caricato con *schermata di transizione breve* (≤0,6 s) [GDD §5.16].

### 7.2 `ChunkData` (puro dato)

Array piatti (1024 elementi ciascuno), tipizzati:
- `terrain: PackedByteArray` (id tile/stato: vuoto, roccia tipo X, parete speciale, acqua, ecc.)
- `hardness_flags: PackedByteArray` (bit: solido, fragile, indistruttibile, liquido, sicuro-per-zaino…)
- `deposit: PackedInt32Array` (tipo + quantità residua, 0 se assente)
- `decor: PackedByteArray` (variante visiva/prop)
- `light_hint`/`hazard_ids`: array piccoli (non per cella)
- `entities_init: Array[EntitySpawn]`
- `explored: PackedByteArray` (bitmask 128 B) + `map_snapshot` (opz.)

≈6–8 KB per chunk; 25 chunk in cache ≈200 KB: trascurabile.

### 7.3 Ciclo di vita di un chunk

```
REQUESTED → GENERATING (worker o spalmato su frame [P-05]) → READY(data) → APPLYING_DELTA → BUILDING_VIEW (spalmato su frame) → ACTIVE
ACTIVE → (lontano) → UNLOADING → (view al pool, data in LRU cache) → EVICTED
```

- **Generazione** in `WorkerThreadPool` (task per chunk) **se S3 lo giustifica**, altrimenti single-thread a tempo spalmato [P-05]; `ChunkData` è `RefCounted` senza nodi: thread-safe [T-11].
- **Costruzione della vista** sul thread principale, **spalmata** (es. 128–256 `set_cell` per frame) per evitare hitch [T-01]; priorità ai chunk nella direzione di movimento.
- **Pool** di `ChunkView` (≈12–16) riutilizzati.
- **LRU** di `ChunkData` recenti (≈25) per ritorni rapidi; i delta restano in `DeltaStore` (in RAM per i livelli visitati, flush su disco in autosave).

### 7.4 Autotile e visuale 3/4
- Calcolo dell'**autotile** (blob 47 o simile) in codice, sul thread di generazione, per la variante di ogni cella; `set_cell` con coordinate di atlante dirette (nessun uso di `set_cells_terrain_connect`, lento) [P-08].
- Visuale inclinata: cella solida = sprite con *faccia superiore e fronte*; il **fronte è visibile solo se la cella a sud è aperta** (variante autotile dedicata). Due `TileMapLayer`: **suolo+decal** e **pareti** con y-sort per sovrapposizione corretta con entità.
- Alternativa **B** (se lo spike [T-01] fallisce): renderer custom di chunk con `_draw()` cacheato e `queue_redraw()` per chunk modificati.

### 7.5 Aggiornamenti dinamici
Scavo/crollo modificano ≤9 celle: aggiornamento puntuale di dati, delta, vista (autotile dei vicini), occluder luce, navigazione AI. Nessuna ricostruzione di chunk intero.

### 7.6 Continuità verticale dei livelli [P-03]

- **Coordinate comuni**: ogni cella è `(x, y, z)`. Il plan garantisce che un connettore verticale occupi la stessa `(x, y)` su `z` e `z±1` (test automatico per ogni seed).
- **Precarico dei dati adiacenti**: entro 1 chunk da un connettore, il manager genera **solo `ChunkData`** (non viste) del chunk corrispondente sul livello adiacente, in modo che rampe e scale siano senza attesa e `level_changed` costi ≤0,6 s.
- **Cambio di livello**: scarica le viste del livello lasciato, mantiene i dati in LRU, attiva il nuovo set 3×3; il giocatore mantiene `(x, y)`.
- **Pozzi e vista**: nessun rendering simultaneo di due livelli. Un eventuale «affaccio» (anteprima scura del livello inferiore) è un'opzione futura (priorità O) da valutare in base a T-01/T-05.
- **Mappa**: i livelli condividono lo stesso sistema di coordinate, quindi la sovrapposizione è esatta.
- **Memoria**: costo extra stimato ≤2 chunk di dati per connettore vicino (≈16 KB); da misurare (T-05).

---

## 8. Persistenza del mondo

### 8.1 Modello

Il mondo effettivo = `genera(plan, seed, gen_version, chunk) ⊕ delta(chunk)`.

```
ChunkDelta {
  cells:    Dictionary[int idx → PackedInt32/packed cell diff]   # celle cambiate: nuovo terrain/flags/deposit
  deposits_depleted: PackedInt32Array (idx)                      # esauriti
  entities: Array[EntityRecord]   # zaini, strutture attivate, creature uniche (stato), oggetti spostati
  room_state: Dictionary          # stati alternativi
  hazard_state: Dictionary        # gas/acqua/crolli persistenti
  visits: int                     # contatore (rigenerazione deterministica fauna errante)
  explored/map snapshot           # ★ separato per la mappa (vedi 11)
}
```

### 8.2 Regole
- **Solo ciò che cambia** è salvato (sparse). Scavare 100 celle = 100 voci.
- Un delta è *relativo* alla `gen_version`; ogni chunk visitato registra la versione usata.
- **Stato globale di mondo**: flag di strutture (attivate, aperte), ascensori, stazioni, quest-like flags (in `GameState`).
- **Creature**: errante = rigenerata da seed+`visits`; unica/tana = `EntityRecord` persistente (vita, posizione, stato, flag di morte).
- **Zaini**: `BackpackRecord {id, level, cell, contents, created_at, state}` in delta di chunk e nell'indice globale per la mappa.
- **Dimensione attesa**: partite avanzate ≈ 1–5 MB di delta (compresso < 2 MB).

### 8.3 API (schizzo)
`DeltaStore.get(level, cx, cy) -> ChunkDelta`; `DeltaStore.record_cell(level, cell, new_state)`; `DeltaStore.mark_deposit_depleted(...)`; `DeltaStore.add_entity(...)`; `DeltaStore.dirty_keys() -> Array[Vector3i]`; `DeltaStore.flush(path_provider)`.

---

## 9. Sistema di scavo e collisioni

### 9.1 Scelta della bersaglio [P-35]
Per l'azione contestuale: **cardinali prima** (GDD §5.4, CX-29 risolta il 2026-12-13). Dal centro del giocatore, direzione di sguardo `d`: sono candidati solo i vicini **cardinali** che stanno davanti a `d` (prodotto scalare > 0,1), dal più allineato al meno, al massimo due; a parità (sguardo diagonale) vince quello sull'**asse dell'ultimo movimento**. Una cella diagonale non è mai un bersaglio (scavata da sola sarebbe una tasca irraggiungibile). Si sceglie il primo candidato **solido non indistruttibile** (o con deposito). Il bersaglio è evidenziato prima dell'azione e la cella evidenziata è quella scavata.

### 9.2 Logica
`DigSystem.begin(cell)` calcola `t = base_time(hardness) / tool.power` (la difficoltà *non* altera il tempo di scavo, solo tassi, danni e rese). Avanzamento solo con `GameClock`; interruzione se il bersaglio cambia; progresso residuo decade in ~1 s.

Alla fine: `terrain[idx] = open_tile(rock_type)`; `deposit` gestito come §9.3; `loot` da `TileDef.loot_table` con `hash(seed_chunk, idx)` (determinismo per cella! stesso loot sul seed); aggiorna autotile vicini; `noise_emitted`.

### 9.3 Depositi
- Estrazione: azione distinta; riduce `qty`; a 0 → `terrain`/deposito marcato esaurito (delta); resa: `base_yield × difficulty.resource_scale` arrotondata con RNG *non* deterministica-per-seed ma salvata (non influisce sulla generazione, solo sul runtime). Scavo su deposito intatto → resa ×0,25 [P-35].

### 9.4 Stabilità e crolli [P-20]
- Celle `fragile` identificate in generazione. Stato di stabilità per zona (regione di ≤16 celle) *calcolato*: `S = f(numero celle aperte nel raggio, fragilità, puntelli)`. Se `S < soglia` → fase *avviso* (particelle, audio, crepe) → timer ≥2,5 s → crollo: celle riempite con `macerie` (scavabili), danno agli entità nell'area segnata. I puntelli aumentano `S`. Niente calcolo per frame: solo su `cell_dug` e a bassa frequenza.

### 9.5 Collisioni su griglia [P-07][T-12]
- **Terreno**: lookup di `ChunkData.hardness_flags` per le celle toccate dal collider (AABB/capsula piccola del giocatore); risoluzione per asse separato con scorrimento sugli spigoli; nessun `CharacterBody2D`/`TileMap` physics.
- **Entità**: cerchi 2D con query su griglia spaziale uniforme (cella 2×2 celle).
- **Trigger autoriali**: `Area2D` ammessi per zone di evento rare (beat, porte), mai per il terreno.
- **Vantaggi**: costo trascurabile, scavo istantaneo, indipendenza dal motore fisico, testabilità headless.

### 9.6 Acqua e gas
- **Gas**: `GasZone` (insieme di celle con densità 1–3), aggiornato a 4 Hz; ventilazione quando adiacenti a celle aperte nuove → riduce densità; effetto visivo con shader di foschia e particelle.
- **Acqua**: `WaterVolume` con stati; allagamento scriptato: BFS di riempimento animato (≤2 celle/s) con avviso; `pump` inverte; **nessun** solver fluido.

---

## 10. Illuminazione [T-02][P-09]

### 10.1 Obiettivi
Ombre profonde, leggibilità, atmosfera, **compatibile con Android medio**, look pixel art (luce a bande).

### 10.2 Architettura proposta (da validare con spike)
1. `CanvasModulate` con colore ambientale molto scuro per regione.
2. **Lampada**: `PointLight2D` con texture radiale a *bande* (pre-quantizzata), `shadow_enabled = true` **solo per la lampada del giocatore** (1 luce con ombra).
3. **Occluder**: dal `TileSet` (occlusion layer) per celle solide; **radius limitato** (raggio di calcolo ≈10 celle; il raggio di gameplay è B-10). Optimizzazione: occluder semplificati; verifica del costo [T-02].
4. **Altre luci** (razzi, cristalli, bioluminescenza, macchinari): `PointLight2D` **senza ombre**, max ≈6 attive in schermo, culling per distanza, pool.
5. **Post-process** (shader su ColorRect nel viewport a bassa risoluzione, costo trascurabile): *quantizzazione della luminanza a 5–6 livelli + dither ordinato 4×4 (Bayer)*; vignette; aberrazione cromatica **solo** per eventi percettivi (controllati da accessibilità).
6. **Tier di qualità** (Alta/Media/Bassa): Alta = ombre della lampada + luci multiple; Media = ombre disattivate (alone + maschera LOS); Bassa = luce a texture, luci max 3.

### 10.3 Alternativa B (se le ombre Light2D non reggono)
Maschera di visibilità calcolata da **shadowcasting su griglia** (§11) renderizzata in una texture a bassa risoluzione e applicata in shader: costo CPU minimo (raggio ≈12 celle, ricalcolo al cambio cella), nessun occluder Godot. Il resto (luci multiple, quantizzazione) invariato. Questo è anche il fallback per dispositivi lenti.

### 10.4 Luce di gameplay (`LightField`)
Elenco di sorgenti logiche `(pos, raggio, intensità, tipo)` ricalcolato quando cambiano; `is_lit(pos)` e `light_level(pos)` sono approssimazioni analitiche (distanza + LOS opzionale) usate da creature e tensione. **Non si legge mai la texture di luce dalla GPU.**

### 10.5 Compatibilità e accessibilità
Nessun lampeggio >3 Hz; flicker della lampada con ampiezza limitata e disattivabile; colore e luminanza controllati; calibrazione della luminosità all'avvio.

---

## 11. Visibilità, esplorazione e mappa multilivello

### 11.1 LOS e celle viste [P-10]
- **Shadowcasting ricorsivo** (8 ottanti) su `hardness_flags` entro `r = raggio lampada` (≈8–10 celle). Esecuzione quando il giocatore cambia cella (≈6–10 volte/s a corsa). Costo ≈ pochi µs-ms in GDScript con array tipizzati.
- Output: celle viste → `explored` del chunk (bit) + `map_snapshot` (categoria cella: pavimento, parete, acqua, connettore, struttura).
- **Snapshot**: la mappa conserva la categoria vista; se la cella cambia successivamente e il giocatore la rivede, lo snapshot si aggiorna; se cambia *senza essere vista* (stanza mutevole), la mappa mostra il vecchio stato → differenza osservabile al ritorno. **Eccezioni**: collegamenti verticali, stazioni e zaini sono sempre accurati.

### 11.2 Dati della mappa
Per livello e chunk: 1024 celle → **2 bit/cella** (sconosciuto, parete, aperto, speciale) = 256 B; aggregata in texture 32×32 per chunk (nearest) e composta per la vista. Marcatori: `Array[Marker{level, pos, icon, label?}]`.

### 11.3 Mappa multilivello (UI)
- Livello attivo = alta opacità e linee piene; adiacenti ±1 = 30% (opzionale ±2); collegamenti verticali indicati con icone e linee tratteggiate che «attraversano» i livelli.
- Zoom a scale intere (1×–4×) con pan inerziale; doppio tap = centra giocatore; selettore a *slider verticale* con quote (metri) e regione.
- Render: chunk-texture sprites in un `SubViewport`/`CanvasLayer` della mappa; nessuna ricostruzione per frame; aggiornamento incrementale quando cambiano celle viste.

### 11.4 Scanner
Impulso: raccoglie celle *non esplorate* entro raggio `R` che siano `aperte` e non collegate alla componente connessa esplorata → «echi» (contorno sfumato, 1 bit di densità); anomalie: oggetti con `scan_signature`. Livello 3: ±1 livello. **Non produce percorsi.** In zone anomale: rumore/letture instabili controllate da `scan_noise` (autorale, mai distruttivo del gameplay).

### 11.5 Piste (Leads)
Dati: testo (chiave), regione, livello approssimato, area sfumata (raggio ≈1–2 chunk, **sfalsata deterministicamente** dalla posizione reale per non rivelare il punto esatto), stato (attiva/risolta).

---

## 12. IA delle creature

### 12.1 Principi
Semplicità e leggibilità: **FSM** + **comportamenti componibili** + **percezione condivisa**; nessun behavior tree generico, nessuna pianificazione. Budget ≈8–12 creature attive [B-15].

### 12.2 `CreatureDef`
`perception { sight_range, sight_cone, hearing_gain, light_pref (attratta/respinta/indifferente), light_threshold }`, `moves { speed_patrol, speed_chase, turn_rate }`, `states` (insieme di stati abilitati), `telegraph { duration, kind }`, `attack { range, damage, cooldown }`, `weakness { light, noise, stun, … }`, `persistence` (errante/unica/tana), `audio_signature`.

### 12.3 Stati tipici

`DORMANT/IDLE → ALERT (stimolo) → INVESTIGATE (posizione stimolo) → CHASE → ATTACK (telegraph) → RETREAT/RECOVER → SEARCH → IDLE`. Varianti per tipo (imboscata: `AMBUSH` immobile; stazionarie: `PULSE`; sciami: `SWARM` con gruppo).

### 12.4 Percezione
- **Udito**: `NoiseBus.emit(pos, loudness, kind)`; ogni creatura ha `hearing_gain` e soglia; la propagazione è *a distanza con attenuazione per muri* (conteggio di celle solide su linea, approssimato) — nessuna simulazione acustica.
- **Vista**: raggio + cono + LOS su griglia (cache per frame); per ogni creatura un parametro indica se vede anche al buio o solo entro la luce.
- **Luce**: query `LightField` per reazioni di attrazione/repulsione.
- **Ricerca**: stimolo memorizzato (`last_known_pos`) con decadimento.

### 12.5 Navigazione
- **Mappa distanze (Dijkstra) dal bersaglio** su finestra locale (≈64×64 celle attorno al giocatore) calcolata a 4–5 Hz e **condivisa** da tutti gli inseguitori; i singoli seguono il gradiente. Niente A* per-agente.
- Navigazione specifica per patrol (nodi/waypoint dai marker) e per imboscate (punti fissi).
- Aggiornamento incrementale quando le celle cambiano (scavi/crolli).
- Alternative valutate: `AStarGrid2D` (costo rebuild dopo ogni modifica) [T-12].

### 12.6 Aggiornamento e prestazioni
Tick IA a **10 Hz** sfalsato per creatura; movimento ogni frame con interpolazione; creature fuori da raggio di attività (≥2 chunk) sono *sospese* (stato salvato in `EntityRecord` se persistenti) o *scaricate* se erranti.

### 12.7 Creature e narrativa
Ogni `CreatureDef` ha un campo `narrative_role` e può emettere eventi (`creature_noticed`) per la `StoryDirector`; le creature **non** possono occupare nodi ancora di beat obbligatori senza l'autorizzazione del plan.

### 12.8 Presenze ambigue e fenomeni
Entità speciali con *percezione ai margini*: sagome renderizzate fuori dal raggio pieno della luce con trasparenza e dithering; svaniscono se illuminate da luce diretta; **nessun** collider, **nessun** danno. Guidate da `TensionDirector` (§13).

---

## 13. Eventi narrativi e tensione

### 13.1 `StoryDirector`
- Mantiene `flags` e valuta `BeatDef` quando arrivano segnali pertinenti (non polling continuo): indice per tipo di segnale.
- **Condizioni** (data, non script): `flag_equals`, `flag_any`, `item_has`, `tool_has`, `area_in`, `region_is`, `time_in_area >= N` (tempo di spedizione), `doc_read`, `beat_done`, `analysis_done`, `tension_ge/le`.
- **Effetti**: `set_flag`, `unlock_room`, `unlock_station`, `spawn_entity`, `change_room_state`, `play_cue`, `show_document`, `add_lead`, `add_hypothesis_card`, `run_script(id)` (ultima risorsa: callable GDScript registrato).
- **Ordine parziale**: i beat obbligatori hanno `requires` (beat precedenti); il plan garantisce che le condizioni siano soddisfacibili.
- **Ripetibilità**: `once | repeatable(cooldown)`; stato nel `GameState`.
- **Ancoraggio**: i beat M hanno `anchor_node_type` che il plan risolve.

### 13.2 `TensionDirector` [P-23]
```
tension += f(buio, area_nuova, energia_bassa, assenza_di_respiro) · Δt
tension -= g(luogo_sicuro, tempo_dall'ultimo_evento) · Δt
se tension > soglia e cooldown ok e guardrail ok → scegli evento da pool(regione, tensione) → esegui → cooldown
```
- Pool di eventi `AmbientEventDef` (suono fantasma, flicker, sagoma, oggetto spostato, scricchiolio, ecc.) con peso, regione, condizioni, intensità, **flag di accessibilità** (riducibile).
- **Guardrail**: nessun evento in menu/mappa/inventario/base; cooldown ≥90 s tra eventi maggiori; mai durante un'interazione importante; mai in fuga da un pericolo reale; intensità scalata con `Settings`.
- **Telemetria locale** (opt-in, debug/playtest): log degli eventi per analisi del ritmo.

### 13.3 Effetti percettivi
Shader parametrici (distorsione, offset cromatico, tremolio) con intensità controllata da `Settings.accessibility` e da `AnomalyState`. **L'HUD critico non viene mai alterato**; solo elementi decorativi.

### 13.4 Documenti e analisi
`Archive` (in `GameState`): `documents: Dictionary[id → {read: bool, ts}]`, `samples`, `analyses: Dictionary[sample_id → [results…]]`, `leads`, `hypotheses`. `AnalysisDef.pick_result(state)` seleziona la variante in base a strumenti e flag (selezione deterministica, non casuale).

---

## 14. Inventario

### 14.1 Modello
```
InventoryState {
  stacks: Dictionary[item_id → qty]       # materiali, consumabili raggruppati
  tools: Array[ToolInstance]              # strumenti posseduti (non nello zaino se equipaggiati)
  relics: Array[RelicInstance]            # reperti e campioni (protetti)
  equipped: Dictionary[slot → ToolInstance]
  hotbar: Array[ItemRef]
  key_items: Array[String]                # oggetti chiave (peso 0, non perdibili)
}
```
- **Peso**: `weight = Σ qty × item.weight + Σ relics.weight`; `capacity = base + upgrades`. `ratio = weight / capacity`.
- **Raccolta** (`try_add`): se `ratio_dopo > 1,25` → rifiuto con feedback; altrimenti accetta; ratio >1,0 → penalità movimento (`speed_mult = lerp(1, 0.65, (r-1)/0.25)`).
- **Morte** (`BackpackRecord`): `stacks + relics + hotbar` → zaino; `tools equipaggiati` e `key_items` **restano** [P-11][P-12].
- **API**: `add`, `remove`, `can_carry`, `weight`, `equip`, `drop`, `split_to_backpack`.
- **Protezione**: scarto di `relic` o `protected=true` richiede doppia conferma/hold.
- **UI**: raggruppata, lista ordinabile; nessuna griglia.

### 14.2 Persistenza
Serializzato in `GameState` (ID + quantità); indipendente dai nodi.

---

## 15. Input mobile

### 15.1 Componenti
- `VirtualJoystick` (Control custom): area sinistra, modalità *fisso* o *flottante*; zona morta ≈10%; curva di risposta; output `Vector2` normalizzato con magnitudo.
- `ActionPad` (destra): pulsante contestuale grande + pulsante corsa + slot barra rapida + pulsante «segna» (opz.).
- Tracciamento per **touch index** (`InputEventScreenTouch/Drag`); max 3 tocchi concorrenti usati (joystick, azione, corsa); nessun gesto a 3+ dita per il gameplay (riservato al debug).
- Mappatura a **azioni di input** (`move`, `act`, `run`, `hotbar_n`, `map`, …) per tastiera/gamepad di debug e test automatici (replay).

### 15.2 Qualità del controllo
- Movimento: velocità = `dir × speed(walk|run) × speed_mult`; accelerazione `a` (≈0,12 s) / decelerazione (≈0,10 s) con smoothing esponenziale.
- Diagonali normalizzate; scorrimento su spigoli.
- **Sensibilità e layout** configurabili e salvati; **modalità mancini**; scala bottoni; opacità.
- **Gestione eventi persi** (palm, app in background): al `FOCUS_OUT` azzera lo stato dei tasti e mette in pausa.
- **Feedback aptico** (`Input.vibrate_handheld`) con intensità e disattivazione; durata brevissima (≤40 ms).
- **Latenza**: input processato in `_physics_process` o `_process` coerente; target ≤100 ms [T-10].

### 15.3 Riconoscimento dell'interazione
`InteractionSystem` valuta candidati a 10–15 Hz (non per frame): cono frontale (±45°) a distanza ≤1,2 celle; ordina per priorità/distanza/orientamento; aggiorna icona/contorno.

---

## 16. Salvataggi

### 16.1 Layout su disco [P-28]
```
user://saves/
  slot_1/
    meta.json            # versioni, data, tempo di gioco, regione/quota, miniatura opz.
    core.sav             # GameState (zstd), checksum
    plan.sav             # WorldPlan congelato (zstd)
    world/L{n}.sav       # DeltaStore del livello n (zstd)
    *.bak                # copia precedente di ciascun file
    checkpoint_1.zip     # copie di console (opz.) — max 3
  settings.cfg           # impostazioni globali (non legate allo slot)
```

### 16.2 Procedura atomica
1. Serializza in `PackedByteArray` (da stato *snapshot* coerente sul thread principale in un frame sicuro).
2. Comprimi (zstd), calcola checksum (SHA-256).
3. Scrivi `file.tmp` → `flush/close` → rinomina `file.sav → file.bak` → rinomina `file.tmp → file.sav`.
4. Verifica rilettura rapida del checksum (in debug sempre; in release a campione).
5. In caso di fallimento in avvio: usa `*.bak`; segnala all'utente.

Scrittura su thread secondario dove possibile; **autosave a ≤150 ms di costo sul thread principale** (solo snapshot dei delta *dirty*).

### 16.3 Triggers di autosave
Cambio livello · ingresso/uscita base · beat narrativo · morte · ogni ≈3 min di spedizione [B-18] · `NOTIFICATION_APPLICATION_PAUSED` / `FOCUS_OUT` / `WM_GO_BACK_REQUEST` · prima di operazioni rischiose (es. prima di una transizione di stanza mutevole).

### 16.4 Versioni e migrazioni
`save_version`, `content_version`, `gen_version` nel meta. Catena di migrazioni `migrate_vN_to_vN+1` (test su salvataggi *golden*); rifiuto con messaggio chiaro per versioni future. Ogni release include almeno 3 salvataggi di test (inizio/metà/fine). I salvataggi alpha/beta non sono garantiti compatibili [P-28].

### 16.5 Console di salvataggio
Azione importante nella base; crea un *checkpoint* (copia del salvataggio corrente) oltre a forzare l'autosave. Max 3 checkpoint per slot (rotazione).

### 16.6 Sicurezza e stabilità
Nessuna rete [C-01]; nessun dato personale; il salvataggio non è cifrato (trasparente per debug) ma ha checksum per rilevare corruzione involontaria; non esiste anti-cheat.

---

## 17. Audio

### 17.1 Bus
`Master` → `Music`, `SFX`, `Ambience`, `UI` (+ `Voice` non usato). Volumi separati per **musica, effetti, ambiente** [C-29]. Effetti: `Reverb` sul bus `Ambience`/`SFX` con **profili per regione e geometria** (piccola, ampia, sommersa); `LowPass` dinamico per sommersione.

### 17.2 Musica
`MusicDirector`: cue brevi (stinger, loop breve con fade) con **regole di silenzio** (≥90 s tra cue, tranne set piece), variazioni regionali del tema (stesso motivo, orchestrazione diversa); formato OGG/Opus streaming. Priorità di cue (scoperta > soglia > tensione).

### 17.3 Ambienti ed effetti
- Ambienti stratificati per regione (loop lunghi, 2–3 strati) e *one-shot* ambientali randomizzati (gocciolii, scricchiolii).
- `AudioStreamPlayer2D` per suoni di mondo con attenuazione e pan; **suoni fantasma**: `AudioStreamPlayer2D` con posizione *jitter* dal giocatore e senza oggetti associati.
- Suoni di materiali (scavo/estrazione) per tipo.
- **Limite** di voci concorrenti (≈24) e priorità.

### 17.4 Audio come informazione
Ogni creatura/pericolo ha un `audio_signature`; ogni evento sonoro «importante» pubblica `sound_cue(kind, direction, intensity)` all'`HUD` per gli **indicatori visivi** (frecce/pulsazioni ai bordi, icone). **Parità**: i suoni fantasma generano indicatori identici.

### 17.5 Android [T-07]
Latenza audio di Godot su Android da misurare; configurare `audio/driver/output_latency`; evitare *hitch* di caricamento (precarico degli SFX brevi in memoria, streaming per musica/ambiente).

---

## 18. Ottimizzazione Android

### 18.1 Renderer e rendering [P-29][T-02]
- **Compatibility (OpenGL ES 3)** come renderer predefinito (massima compatibilità e consumi inferiori per 2D); *Mobile/Vulkan* opzionale se il vantaggio è misurato.
- Rendering a risoluzione logica bassa (§3.1) → fill-rate trascurabile.
- **Batching 2D**: atlanti condivisi per regione; evitare `CanvasItem` con materiali unici; niente ombre/outline per sprite via shader costosi.
- `rendering/2d/snap/snap_2d_transforms_to_pixel` attivo; filtro texture NEAREST; mipmap disattivate.
- **Particelle**: `CPUParticles2D` per effetti piccoli; limiti di conteggio; livelli di qualità.

### 18.2 Budget di frame (16,6 ms)

| Voce | Budget |
|---|---|
| Logica (player, input, sistemi) | ≤3 ms |
| IA creature | ≤1 ms |
| Chunk (applicazione + autotile) | ≤2 ms/frame |
| Rendering CPU (draw call, update) | ≤5 ms |
| GPU (2D + luci + post) | ≤8 ms |
| Margine | ≥2 ms |

Draw call < 150; luci attive in schermo ≤6 (1 con ombre); particelle ≤300.

### 18.3 Thread
Generazione chunk e salvataggio su `WorkerThreadPool` (ottimizzazione opzionale: la modalità single-thread a tempo spalmato è il requisito [P-05]); tutte le modifiche a nodi sul thread principale; comunicazione via code thread-safe [T-11]. Nessun accesso alle risorse del motore dai thread, salvo dati puri.

### 18.4 GDScript: regole di performance
Array tipizzati (`PackedByteArray`, `PackedInt32Array`) per le celle; evitare `Dictionary`/`Array` generici nei percorsi caldi; niente allocazioni per frame (pool di oggetti per particelle, proiettili, effetti); caching dei riferimenti; segnali con parsimonia nei percorsi per frame. **Se la generazione in GDScript non rispetta il budget [T-04]**, il fallback è una piccola **GDExtension** per il solo carver (CA) — decisione da prendere dopo lo spike, non prima.

### 18.5 Qualità adattiva
Profilo automatico all'avvio (benchmark breve + metadati dispositivo) e override utente: **Alta / Media / Bassa / Risparmio** (30 fps). Agiscono su: luci con ombra, numero di luci, particelle, post-process, frequenza IA, raggio chunk precaricati. **Termico/batteria**: se il frame time degrada o il dispositivo segnala throttling, il sistema scende di un profilo (con notifica nelle impostazioni) [T-09].

### 18.6 Android specifico
Gestione `NOTIFICATION_APPLICATION_PAUSED/RESUMED`; **back button** gestito (menu pausa); rotazione bloccata in portrait; **immersive mode**; safe area; densità schermo; permessi minimi (nessun `INTERNET`); `targetSdk` aggiornato ai requisiti Play; 64-bit obbligatorio (arm64-v8a; armeabi-v7a opzionale) [T-14].

---

## 19. Gestione memoria

- **Budget**: PSS ≤450 MB; VRAM ≤150 MB; audio caricato ≤40 MB [T-05].
- **Texture**: atlanti per regione (≈1024–2048²), caricati **per regione** con precarico del vicino in transizione; scarico alla lasciata. Formato: lossless (pixel art); evitare compressione lossy; usare indicizzazione di palette in sorgente, RGBA in runtime.
- **Chunk**: ≈9 attivi + ≈25 dati in LRU; pool di `ChunkView`.
- **Creature/oggetti**: pool; nessuna istanza per entità lontane.
- **Mappa**: textures 32×32 per chunk esplorato; aggregazione; ≈1000 chunk visitati → ≈4 MB.
- **Delta**: in RAM solo livelli visitati nella sessione; altri su disco.
- **Audio**: SFX brevi in RAM, ambienti e musica in streaming.
- **Controlli**: `OS.get_static_memory_usage`, `Performance.get_monitor` in overlay di debug; soak test (§20).

---

## 20. Test e debug

### 20.1 Test automatici (runner interno in GDScript, scelto in M0: decisione del proprietario, 2026-12-13)

| Area | Test |
|---|---|
| **RNG/hash** | Valori *golden* per input noti |
| **Plan** | Per 100 seed: stabilità (hash del plan = golden per `gen_version`); validatore passa/fallisce come previsto |
| **Chunk** | Ordine casuale → byte identici; porte aperte; tempo medio/massimo |
| **Progressione** | Simulazione: tutti i beat M raggiungibili; no stati morti; regola del ritorno |
| **Scavo** | Celle modificate persistono; vicini aggiornati; depositi esauriti permangono |
| **Inventario** | Peso, 125%, protezioni, zaino alla morte |
| **Salvataggio** | Round-trip hash; migrazioni; corruzione simulata (kill a metà scrittura) |
| **Tempo** | Nessun evento durante pausa/menu/base |
| **Difficoltà** | Cambiare cursori non altera l'hash del mondo |
| **Localizzazione** | Tutte le chiavi risolte |

### 20.2 Test headless e CI
`godot --headless` per validazione di seed, generazione massiva, simulazioni; pipeline CI (GitHub Actions) con: lint (gdlint/gdformat), test unitari, `validate_seeds`, export di debug e controllo dimensione.

### 20.3 Bot di esplorazione
Un bot che segue il percorso critico del plan (con scavo, strumenti, scale) per verificare *in gioco* che i beat siano raggiungibili e misurare tempi; modalità **soak** (30–60 min) per perdite di memoria e hitch.

### 20.4 Strumenti di debug (in-game, solo build debug)
Overlay (tre dita): fps, frame time, memoria, chunk (stati, tempi), seed, livello, cella, regione; **visualizzatore chunk** e griglia; **visualizzatore del plan** (nodi, archi, gate, beat, risorse); debug luci; debug IA (percezione, percorsi); **teletrasporto**, **no-clip**, **modifica flag**, **time scale**; **forza evento** (tensione/beat); **screenshot/registrazione input** (replay deterministico); **esporta report** (log di eventi di tensione, tempi di spedizione) per playtest (opt-in locale).

### 20.5 Matrice di dispositivi
3 fasce (bassa, media, alta); ≥2 produttori GPU (Mali, Adreno); 2 rapporti d'aspetto estremi; 1 tablet; test di termica (30 min) e batteria (consumo per ora).

### 20.6 Spike iniziali (prima della vertical slice)

> **S1–S10 non sono stati eseguiti; S0 è «Parziale» (`docs/spikes/S0-ambiente.md`).** I criteri misurabili, il formato di report e la posizione dei risultati (`docs/spikes/`) sono in `DEVELOPMENT_ROADMAP.md` §3.

| Spike | Domanda | Output |
|---|---|---|
| **S1 Rendering/chunk** | `TileMapLayer` con `set_cell` spalmato regge su device? (T-01) | Misure, scelta A/B |
| **S2 Illuminazione** | Light2D con ombre + occluder regge? alternativa shadowcasting? (T-02) | Misure, scelta |
| **S3 Generazione** | CA+corridoi in GDScript, single-thread spalmato vs worker thread: ms/chunk (T-04) | Misure, decisione GDExtension |
| **S4 Determinismo** | Hash identici tra desktop e 2 device (T-03) | Report |
| **S5 Input** | Joystick + azione con pollici: latenza e comfort (T-10) | Prototipo e test |
| **S6 Risoluzione** | Scala intera su 6 formati schermo (T-06) | Configurazione |

---

## 21. Build ed export

- Export Android (AAB per Play, APK per test); keystore gestito fuori repo (titolarità e modalità: Q-23, aperta); disponibilità di Godot/JDK/SDK nell'ambiente cloud da verificare (T-16); versione da `project.godot`; `arm64-v8a`; Gradle build personalizzato solo se serve (GDExtension).
- Flag di feature: `debug_tools`, `cheats` esclusi dalle release (`OS.has_feature`).
- Log persistente (`user://logs/`) con rotazione; esportazione manuale dal menu impostazioni (per bug report), senza rete.
- Regole store: classificazione contenuti, dichiarazioni dati (nessun dato raccolto), privacy semplice (R-12, Q-14).

---

## 22. Cosa NON fare (anti-overengineering)

- Niente ECS, niente scripting DSL generico (le condizioni dei beat sono dati).
- Niente fisica per il terreno; niente simulazione fluida né gas volumetrica.
- Niente moduli GDExtension/C++ finché lo spike [T-04] non lo dimostra necessario.
- Niente pathfinding per-agente su mappa intera; niente behavior tree.
- Niente generazione 3D/voxel; niente illuminazione dinamica globale con normal map.
- Niente servizi di rete, cloud save o analytics online.
- Niente editor di livelli personalizzato: si usa l'editor di Godot con script di validazione.
- Niente caricamento dell'intera miniera; niente meccaniche gestionali.
- Niente ottimizzazioni premature: ogni ottimizzazione deve nascere da una misura su dispositivo.

---

## 23. Modello operativo e ambiente di verifica

- **Operatore**: Claude Code è l'unico operatore [C-36]. Le regole di orchestrazione dei modelli sono in `CLAUDE.md` e `.claude/`.
- **Cosa si può verificare nel container (da confermare, T-16)**: lint, test unitari e di integrazione headless, validazione di seed, generazione massiva, controlli documentali. Osservato il 2026-12-13: `java`/`gradle` presenti, `godot`/`adb` assenti. **Aggiornamento M0 (2026-12-13, verificato)**: il download da `godot-builds` ora riesce e **Godot 4.8-stable** (SHA-512 verificato) gira nel container: importazione, test, avvio e apertura dell'editor in modalità headless, screenshot con display virtuale Xvfb/Mesa (rendering software: non valido per le prestazioni); script riproducibili `tools/setup_godot.py` e `tools/check_game.py`. **Limiti Android**: SDK/NDK/build-tools/`adb` assenti, `dl.google.com` non raggiungibile dal proxy, nessun KVM né dispositivo: l'export Android e le misure su dispositivo restano non eseguiti. GUT/gdUnit4 non raggiungibili: runner interno `game/tests/run_tests.gd`.
- **Cosa richiede un dispositivo fisico (T-17, D-09)**: frame time, memoria, termica, batteria, latenza input/audio, leggibilità. Procedura: l'operatore prepara una build di test che esporta un report (testo) con le misure; il proprietario la installa ed esegue lo scenario; i risultati sono salvati in `docs/spikes/` e **fino ad allora la misura è «non eseguita»**.
- **Regola**: nessun test tecnico è dichiarato superato senza esecuzione reale e registrata.
