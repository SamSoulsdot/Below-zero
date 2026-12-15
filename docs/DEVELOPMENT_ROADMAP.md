# BELOW ZERO — Development Roadmap

> Versione 0.2 — baseline (2026-12-13).
> **Modello operativo**: Claude Code è l'unico operatore [C-36]; il proprietario approva decisioni creative, cambi di direzione e operazioni remote [C-38]. Le stime sono espresse in **sessioni di lavoro** (I-06) e **non** in settimane/persona; sono ordini di grandezza da ricalibrare dopo M1 e M2.
> **Stato (2026-12-13): M0 completata nel suo perimetro ambiente; M1 (primo prototipo giocabile) implementata in `game/`, verificata solo nel container.** S0 è «Parziale» (`spikes/S0-ambiente.md`); **S1–S10 non eseguiti**: nessuna misura su dispositivo esiste. Ciò che è verificato e ciò che resta da verificare è in §3.3–3.4; tutto il resto del documento è piano, non verifica.
> Legenda: **[C-nn]** confermato · **[P-nn]** scelta di progetto con stato nel registro · **[I-nn]** ipotesi · **[T-nn]** verifica tecnica · **[R-nn]** rischio. Registro: `OPEN_QUESTIONS.md`.

---

## 1. Principi di sviluppo

1. **Verticale prima di orizzontale.** Si dimostra la qualità in un frammento stretto, poi si allarga. **Le cinque regioni non si sviluppano prima di aver validato la slice.**
2. **Sequenza**: verifiche preliminari → spike M0 → prototipi dei sistemi fondamentali (M1) → vertical slice (M2) → MVP (M3) → regioni (M4–M7) → alpha (M8) → beta (M9) → ottimizzazione e release (M10).
3. **Ogni rischio tecnico si chiude con una misura registrata**, non con un'opinione. Fino ad allora è «Da verificare».
4. **Narrativa e atmosfera sono in produzione dalla slice**, non aggiunte dopo.
5. **Un solo responsabile, una sola fonte di verità** (`OPEN_QUESTIONS.md`). Nessuna proposta diventa requisito senza stato «Approvato».
6. **Gate espliciti** (§14): nessun contenuto su fondamenta non validate.
7. **Il proprietario è un collaboratore dei test**: le misure su dispositivo e le approvazioni creative sono nel percorso critico (R-19) e vanno raggruppate in richieste chiare.

---

## 2. Modello operativo e stime

### 2.1 Chi fa cosa (dettaglio in `CLAUDE.md`)

| Ruolo | Modello / effort | Responsabilità |
|---|---|---|
| Responsabile tecnico | Opus, high | Direzione, architettura, decisioni, revisione critica, integrazione, documentazione, gate |
| Implementation Agent | Sonnet, medium | Sistemi già specificati, refactoring circoscritti, UI, gameplay ordinario, test, bug con causa nota |
| QA Reviewer | Opus, high *(revisioni critiche)* o Sonnet medium *(ordinarie)* | Verifica indipendente, **non modifica** il codice verificato |
| Documentation Auditor | Haiku, low *(controlli meccanici)*; Opus per sintesi | Coerenza documentale, ID, riferimenti |
| Strumenti automatici | — | Controlli deterministici (script, lint, test) |

Il modello principale per le sessioni di progetto è Opus/high (`.claude/settings.json`); il modello effettivo della sessione di baseline è annotato nel registro (§10).

### 2.2 Unità di stima

**Sessione di lavoro** = una sessione di Claude Code con obiettivo definito, verificabile e committabile. Il calendario dipende da quante sessioni il proprietario avvia/approva a settimana: `durata = sessioni / cadenza`. Parallelismo tra subagent solo su ambiti di file disgiunti e senza ridurre i controlli.

### 2.3 Stime provvisorie [I-06]

| Fase | Sessioni (ordine di grandezza) | Dipendenze dal proprietario |
|---|---|---|
| Fase 0 — Verifiche preliminari (questa baseline) | 1–3 | Approvazione della baseline |
| M0 — Spike | 12–20 | Dispositivo fisico, 4–8 cicli di test (D-09) |
| M1 — Prototipi dei sistemi fondamentali | 20–35 | Test di controllo su device |
| M2 — Vertical slice | 30–50 | Kit artistico approvato in scena (D-05), playtest esterni |
| M3 — MVP (sistemi core + Regione 1) | 90–150 | Beta chiusa, approvazioni narrative |
| M4–M6 — Regioni 2–4 | 60–100 ciascuna | Gate narrativi (G-N2…G-N4) |
| M7 — Regione 5 + finale | 80–130 | G-N5 |
| M8 — Alpha | 40–70 | Playtest |
| M9 — Beta | 30–50 | Playtest, store |
| M10 — Ottimizzazione e release | 20–40 | Account store, firma (Q-23) |
| **Totale indicativo** | **≈500–850** | |

**Avvertenze**: ordini di grandezza, non impegni. Pixel art e audio prodotti come dati/codice (P-40, Q-06; qualità in scena, Q-21 e R-20) possono pesare più della logica di gioco. Si ricalibra a fine M1, M2 e M3.

---

## 3. Fase 0 e Milestone M0 — Verifiche preliminari e spike

### 3.1 Fase 0 — Verifiche preliminari (questa baseline)

Completata (in attesa di approvazione del proprietario) con la revisione del 2026-12-13: stato Git verificato, registro decisionale rivisto (P/Q/CX/I/B/T/R/D), configurazione Claude Code preparata, documenti sincronizzati, controlli automatici sui riferimenti. **Non** include alcuna misura tecnica. Uscita: approvazione della baseline da parte del proprietario.

### 3.2 M0 — Spike con criteri misurabili

Il progetto Godot è stato creato **all'inizio di M0**, dopo l'approvazione della baseline, con l'autorizzazione esplicita del proprietario del 2026-12-13 (`game/`; stato in §3.3). Ogni spike produce un report in `docs/spikes/Sx-nome.md`.

**Formato del report**: data · dispositivo (modello, SoC, RAM, versione Android) o ambiente · versione del motore · metodo · misure (media, p95, massimo) · criterio · **esito** (`Superato` / `Non superato` / `Parziale` / `Non eseguito`) · decisione presa · limiti della misura.

| Spike | Verifica | Criteri di superamento (misurabili) | Dipende da |
|---|---|---|---|
| **S0 Ambiente** [T-16, T-17; la CI remota richiede push approvato, C-38/Q-23] | Godot headless, test runner e export Android nell'ambiente cloud; protocollo di misura su device | Pipeline riproducibile da zero in ≤30 min; ≥1 test eseguito in CI; report di build di test installabile; altrimenti esito «Non superato» con piano alternativo | D-09 |
| **S1 Chunk e rendering** [T-01] | 9 chunk 32×32 attivi, streaming a 5 celle/s per 120 s | Frame time p95 ≤16,6 ms, max ≤33 ms, <1 hitch >33 ms/min; PSS ≤250 MB al banco | S0 |
| **S2 Illuminazione** [T-02] | 1 luce con ombra + 6 senza + post-process; Light2D vs LOS-mask; Compatibility vs Mobile | 60 fps p95 per 5 min; GPU ≤8 ms; nessun throttling percepibile; scelta A/B/renderer documentata | S1 |
| **S3 Generazione** [T-04, T-11] | 1000 chunk generati su device | Mediana ≤30 ms, p95 ≤50 ms, max ≤120 ms; costo sul thread principale ≤2 ms/frame; confronto single-thread spalmato vs worker | S1 |
| **S4 Determinismo** [T-03] | 100 seed × 25 chunk, ordini di visita casuali, ≥2 architetture/dispositivi | 100% hash identici; 100% indipendenza dall'ordine | S3 |
| **S5 Input** [T-10] | Joystick + azione + corsa su device | Latenza input→frame ≤100 ms; comfort ≥4/5 in ≥3 sessioni del proprietario; zero tocchi persi in 10 min | S0 |
| **S6 Risoluzione** [T-06] | 6 formati (es. 720×1600, 1080×2340, 1080×2400, 1440×3200, 1600×2560 tablet, 1200×1920) | `W_log` 240–320 in tutti; nessun mixel; HUD fuori da notch; target ≥48 dp | S0 |
| **S7 Audio** [T-07] | Latenza e routing bus | Latenza evento→suono ≤120 ms; zero glitch in 5 min | S0 |
| **S8 Salvataggio** [T-08] | Interruzioni forzate durante la scrittura | 0 corruzioni su 200 prove; recupero da `.bak` 100%; costo autosave sul thread principale ≤150 ms | S0 |
| **S9 Pixel art** [T-06] | Kit di riferimento (1 parete, 1 pavimento, 3 props, protagonista idle/walk, 1 creatura, luce della lampada) in Asset Gym | Checklist ART §12.4 al 100%; leggibilità a 3 celle a 3 luminosità su device; **approvazione del proprietario sul kit in scena (D-05; Q-21 è approvata)** | S6 |
| **S10 Validatore** [T-15] | Plan + validatore su 1000 seed (desktop) | ≤2 s per plan; ≥99% validi entro 10 tentativi; 0 plan validi con softlock rilevato dal bot | — |

**Altre attività di M0**: repository e struttura progetto, CI (lint, test, export debug; richiede push e SDK, non ancora autorizzati), test runner **interno in GDScript** (scelto dal proprietario il 2026-12-13; GUT e gdUnit4 non erano raggiungibili), Writer's Bible v0 (gate G-N1), scheda del dispositivo di riferimento (Q-22).
**Stima**: 12–20 sessioni [I-06].
**Uscita (Gate G0)**: tutti gli spike hanno un report con esito; A/B scelte per P-08/P-09/P-29; P-02 congelata; se uno spike critico è «Non superato» si riprogetta prima di proseguire.

### 3.3 Stato di M0 al 2026-12-13 (verificato e non verificato)

**Verificato con esecuzione reale** (container Linux, Godot 4.8-stable; dettagli e limiti in `spikes/S0-ambiente.md`):

| Voce | Esito | Come si ripete |
|---|---|---|
| Godot 4.8-stable scaricato e verificato (SHA-512 ufficiale) | OK | `python3 tools/setup_godot.py` |
| Il progetto `game/` è riconosciuto e importato da Godot 4.8 | OK | `python3 tools/check_game.py` |
| Scena principale caricata; autoload `Game`/`EventBus` presenti | OK | idem |
| Runner interno: 25 test, 65 asserzioni; segnala i fallimenti (fixture) | OK | idem |
| gdlint/gdformat su `game/` | OK | `python3 tools/setup_lint.py`, poi `check_game.py` |
| Il progetto si apre nell'editor (headless) | OK | idem |
| Screenshot con display virtuale (Xvfb + Mesa, rendering **software**) | OK | `python3 tools/check_game.py --visual` |
| Ricostruzione dell'ambiente da una copia senza dati locali | OK (16,3 s) | vedi `game/README.md` |

**Non verificato / non eseguito** (resta da fare; nessuno di questi punti è dichiarato superato):

- **Export Android** e qualunque build installabile: SDK/NDK/build-tools/`adb` assenti, `dl.google.com` non raggiungibile; servono una decisione sulla rete e l'installazione dell'SDK (non autorizzate).
- **CI** (richiede un push approvato, C-38/Q-23) e firma/keystore (Q-23).
- **Tutte le misure su dispositivo** (frame time, memoria, termica, latenza di input/audio, leggibilità): dispositivo non identificato (Q-22); spike **S1–S10 non eseguiti**.
- **Windows/GPU reale**: gli script sono predisposti ma non eseguiti (nessun PC raggiungibile).
- P-02, P-08, P-09 restano baseline di prototipo; G0 non è raggiunto.

M1 è stata autorizzata dal proprietario il 2026-12-13: stato e limiti in §3.4.

### 3.4 Stato M1 — primo prototipo giocabile (2026-12-13)

Implementato in `game/` e coperto da test automatici (`python3 tools/check_game.py`): miniera procedurale **deterministica** (`gen_version` 1, RNG a interi, chunk 32×32, hash golden), validatore di raggiungibilità, personaggio con movimento a 360° e collisioni su griglia, camera (giocatore al 40%, anticipo, snap al pixel), scavo con durezze H1–H3 e «troppo duro» H4 [B-06], terreno modificato come **delta** persistente (salvataggio atomico con checksum e backup), luce dinamica (lampada con ombre, cristalli turchesi, ambiente scuro, dither e vignettatura), controlli touch a più dita, scala intera del mondo (P-01).

**Verificato**: test automatici headless; screenshot con Xvfb + Mesa (rendering **software**) a 540×1200, 720×1600 e 1080×2400; tempi di generazione/costruzione misurati **solo sulla CPU del container**.

**Non verificato** (nessuno di questi punti è dichiarato superato): qualsiasi prestazione, memoria, termica o consumo su dispositivo; export Android; affidabilità del joystick su touchscreen reale; costo delle luci (S2), della generazione (S4) e del dither su GPU mobile; leggibilità e qualità artistica in scena (spetta al proprietario, D-05, R-20). Il kit grafico è **procedurale, categoria 2 di Q-21, in bozza**, non arte definitiva.

**Revisione indipendente** (agente `qa-reviewer`, opus/high, sola lettura): 5 difetti importanti corretti nella stessa sessione (bersaglio laterale, decadimento dello scavo, rotazione dei salvataggi, salvataggio illeggibile sovrascritto, copertura degli hash golden), con test di regressione. **Restano aperti** (minori, non corretti): collisione con moti > metà collider e collider che parte dentro la roccia (non raggiungibili oggi: serve prima di crolli/macerie, TD §9.4); sali additive al seed (seed adiacenti correlati: richiede `GEN_VERSION` 2); `Rng.mix32` si appoggia all'overflow a 64 bit (identico al riferimento Python su x86_64, **ARM64 non verificato**: spike S4/T-03); sotto i 20 fps il tempo di gioco rallenta (`MAX_STEP`); allocazioni per frame nei percorsi caldi; salvataggio non compresso; (la contraddizione GDD/TD sul bersaglio, CX-29, è stata risolta il 2026-12-13).

---

## 4. Milestone M1 — Prototipi dei sistemi fondamentali

**Obiettivo**: costruire i sistemi fondamentali come **banchi di prova** (non ancora un gioco), ciascuno con test automatici e criteri di accettazione.

| Prototipo | Contenuto | Criterio |
|---|---|---|
| Movimento e camera | Joystick, camminata/corsa, collisioni su griglia [P-07], camera con anticipo | CA GDD §5.1–5.2 |
| Chunk e persistenza | ChunkManager, ChunkData, delta, salvataggio minimo | Round-trip hash identico; kill test |
| Generazione | RNG, mini-plan, carving, moduli, validatore | Determinismo (S4), validazione (S10) |
| Scavo/estrazione | Bersaglio, durezze, feedback, depositi | CA GDD §5.4–5.5 |
| Illuminazione e LOS | Soluzione scelta in S2 + celle esplorate | Budget S2 |
| Creatura | FSM, percezione luce/rumore, mappa di distanza condivisa [T-12] | Contratto di leggibilità [P-41] |
| HUD e interazione | Azione contestuale, classi di interazione [P-19] | CA GDD §5.3, §5.26 |

**Stima**: 20–35 sessioni. **Uscita**: prototipi integrati nel banco, test automatici verdi, nessuna regressione su S1–S4; ricalibrazione delle stime (G1).

---

## 5. Milestone M2 — Vertical Slice

### 5.1 Scopo

Dimostrare la qualità effettiva del gioco in 15–25 minuti: **movimento mobile, scavo, esplorazione, illuminazione, atmosfera, una creatura o minaccia, un evento horror, una scoperta narrativa, salvataggio e persistenza**. Deve convincere un giocatore esterno che sia il gioco del concept, non una demo tecnica.

### 5.2 Contenuto della slice

| Area | Dentro la slice (S) | Fuori dalla slice |
|---|---|---|
| **Movimento mobile** | Joystick 360°, camminata/corsa, accelerazione, collisioni, camera con anticipo | Sovraccarico (solo peso semplice) |
| **Scavo** | Scavo con crepe/frammenti/suoni, 3 durezze, piccone T1, estrazione di 1 materiale | Strumenti avanzati |
| **Esplorazione** | Mondo a chunk da seed (mini-plan ≈25 nodi, 2 livelli Crosta, 1 connettore verticale), ≈10–12 moduli autoriali, 3 landmark | Altre regioni, acqua, gas |
| **Illuminazione e atmosfera** | Lampada ambra con bande/dither, ombre, ambiente sonoro, silenzi, 1 cue musicale | Variazioni regionali del tema |
| **Pericolo** | Crollo in zona fragile con avviso e puntello | Gas, acqua |
| **Creatura o minaccia** | **1 creatura** (es. imboscata sensibile a luce/rumore) con contratto di leggibilità e via di evasione | Combattimento complesso |
| **Evento horror** | 1 evento: suono senza fonte + sagoma al limite della luce + lampada che vacilla; nessun danno; riducibile | Direttore completo (versione minima) |
| **Scoperta narrativa** | Prologo breve; 1 scena ambientale; terminale con log che contraddice un appunto (tipo B); Archivio minimo | Laboratorio, analisi, ipotesi |
| **Salvataggio e persistenza** | Autosave su eventi e pausa; gallerie, depositi, zaino persistenti; caricamento | Console, slot multipli |
| **Morte/zaino** | Morte → base, zaino lasciato, marcatore, recupero | Conseguenze ambientali complesse |
| **UI e accessibilità** | HUD minimo, azione contestuale, inventario semplice; riduzione effetti, scala HUD, volumi | Set completo |

Scenario di riferimento (≈20 min, pattern non canonico): base e tentativo di contatto fallito → prime gallerie, scavo, estrazione, puntello → accampamento abbandonato → crollo e biforcazione → creatura/evento horror → terminale e confronto con l'appunto → rientro e domanda aperta. **La slice non deve garantire una scoperta significativa in ogni tratto**: include almeno un tratto di sola inquietudine.

### 5.3 Criteri di completamento

**Tecnici (da misurare su device di riferimento; fino ad allora «non verificati»)**
- 60 fps (p95 ≥55) per 20 minuti; nessun hitch >33 ms durante lo streaming.
- PSS ≤400 MB; nessun aumento >5% in 30 min di soak.
- Determinismo: 100 seed identici; ordine di visita irrilevante.
- Persistenza: gallerie, depositi, zaino identici dopo salvataggio/caricamento/kill.
- Nessun crash in 10 sessioni da 20 min.
- Batteria ≤15%/30 min a luminosità 50%.

**Qualità percepita (5–8 giocatori esterni, se disponibili; altrimenti proprietario + ≥3 persone indicate)**
- ≥75% vuole continuare; ≥70% descrive tensione/atmosfera e curiosità; ≥70% formula ≥2 ipotesi diverse; ≥80% comprende l'azione contestuale; ≥80% attribuisce correttamente la causa del danno; 0 blocchi.

**Narrativi**: scena e documento superano il test di compatibilità; nessuno slot N definito per accidente.

**Gate G2 (Go/No-go)**: se falliscono i criteri tecnici → rivedere architettura; se fallisce la qualità percepita → rivedere atmosfera/ritmo **prima** di aggiungere contenuti.

**Stima**: 30–50 sessioni [I-06].

### 5.5 Stato M2 — prima implementazione nel prototipo (2026-12-13)

M2 è stata avviata dal proprietario il 2026-12-13 subito dopo la chiusura di CX-29 e implementata **in parte** in `game/`, sopra M1, con test automatici (`python3 tools/check_game.py`). **Valori provvisori**: i parametri B-01, B-02, B-04, B-05, B-07, B-08, B-09, B-12 sono costanti del prototipo (commentate «provvisorio») e restano «da bilanciare».

**Implementato** (verificato nel container: test headless e scenario con screenshot a 540×1200, rendering software):
- **Sopravvivenza**: Salute 0–100 con invulnerabilità 0,8 s e recupero lento fino al 40% [B-04, B-08]; Energia 600 con consumo della lampada 0,4 u/s, soglie 25%/10% e luce di emergenza mai spenta [B-05, P-14]; zaino a peso (25 kg, rallentamento lineare fino a ×0,65 al 125%, oltre non si raccoglie) [B-01, B-02]. Solo tre parametri; nessuna fame/sete/stamina/ossigeno.
- **Giacimenti** (`gen_version` 2): grappoli deterministici su roccia scavabile, evidenziati dal bersaglio; **estrazione** a pressione tenuta, 1–3 unità per colpo, esaurimento persistente nel delta (roccia sterile) [B-07, P-35]; priorità contestuale zaino > giacimento > roccia [GDD §5.3].
- **Crolli** in geologia fragile (zone 4×4, crepe visibili sul pavimento, mai vicino alla partenza): avviso di 3,0 s con area marcata a campitura, danno solo a chi è nell'area, macerie solide scavabili, **puntelli** consumabili (3 alla partenza/base) che alzano la soglia e annullano un avviso in corso [P-20, B-12]; la cella del giocatore non viene mai riempita.
- **Morte**: dissolvenza, ritorno alla base, Salute/Energia/puntelli ripristinati; lo zaino resta nella cella sicura e raggiungibile più vicina con segnalino (sprite + freccia al bordo schermo), recupero a pressione tenuta 0,6 s, con quota massima 125% [GDD §5.9, C-18].
- **Una creatura** da imboscata (`narrative_role` indefinito): rumore e vista, preavviso, inseguimento su mappa di distanze condivisa (finestra 64×64, 4 Hz), telegraph 0,7 s (≥0,5 s), colpo da 20, ritirata alla luce diretta, fuga possibile a velocità di corsa [P-22, P-41].
- **Evento orrorifico minimo** (`TensionDirector`): sagoma ai bordi della luce (nessun collider, nessun danno), indicatore visivo del «suono senza fonte» (parità C-34), lampada che vacilla ≤2 Hz, ≥90 s tra eventi [B-09], intensità ridotta con gli effetti ridotti. Tasto di debug F6.
- **HUD** (Salute, Energia, peso, puntelli, azione contestuale, anello di recupero, indicatori ai bordi) e **accessibilità** minime: effetti ridotti e scala HUD 80–150%, pannello impostazioni; salvataggio formato 2 (statistiche, zaino, zaini lasciati, puntelli, giacimenti esauriti) con autosave ≈3 min [B-18], su eventi e in pausa.
- Nuovi asset procedurali (Q-21 cat. 2, **bozza**, giudizio in scena al proprietario): giacimenti, macerie, puntello, zaino, creatura, sagoma, icone HUD.

**Revisione indipendente** (agente `qa-reviewer`, opus, sola lettura): 2 difetti critici (salvataggi non più riusciti dopo 20 s senza danni; salvataggio durante la morte che lasciava il giocatore a Salute 0), 6 importanti (salvataggio saltato in pausa, blocco con zaino lasciato non raccoglibile, luce di emergenza che respingeva la creatura contro P-14, indicatori di bordo fuori schermo verso l'alto, creatura che attraversava la roccia in ritirata, crollo che riempiva celle del collider) e vari minori: **corretti nella stessa sessione con test di regressione** (`test_m2_regressions.gd`). Restano **aperti** (minori): stato dei crolli non salvato; allocazioni per frame (`backpacks.ids()`, `warning_zones()`); ricalcolo della linea di vista a ogni tick; `BackpackStore.from_packed` non controlla la cella né l'unicità dell'ordine; determinismo verificato su 4 seed (non 100); B-08 verificato solo leggendo il codice.

**Ciclo 1 di completamento (2026-12-14)**, verificato nel container (test headless, scenario con screenshot, controllo di rendering OpenGL ES a 1080×2400; nessun dispositivo):
- **Mondo grigio su Android**: nel test su emulatore lo shader 2D illuminato di Godot non veniva collegato dal traduttore GLES dell'emulatore (SwiftShader: «Fragment shader active uniforms exceed GL_MAX_FRAGMENT_UNIFORM_VECTORS (261)», il blocco luci da 64 voci del motore conteggiato come uniform ordinarie): tessere e personaggio non venivano disegnati. Non è riproducibile con Mesa (OpenGL e OpenGL ES) e non dipende dal codice del gioco; il blocco luci è fisso nel motore. Rimedi: sonda `RenderProbe` nelle build di debug (un piccolo viewport con un elemento illuminato su sfondo sentinella, indipendente da Energia e salvataggi; marcatore `RENDER_CHECK` nel log), controllo di rendering in `check_game.py --render-check` e in CI (sonda più immagine del mondo, che rifiuta un riquadro uniforme come il grigio di pulizia), test su emulatore con backend ANGLE e fallimento su shader non compilati o non collegati. Una prima versione del controllo (soglie sulla sola luminanza) approvava il grigio uniforme: trovata dalla revisione indipendente e corretta con test di regressione. **Resta da verificare su un dispositivo reale** (rischio aperto per GPU con limiti bassi).
- **Salvataggio della creatura** (chiave facoltativa nel formato 2: i salvataggi precedenti restano validi; ripristino mai offensivo durante telegraph/attacco).
- **Audio segnaposto** generato dal codice (Q-21, nessuna musica: Q-06 aperta): 12 effetti, bus SFX/Ambience, limitatore, attenuazione con effetti ridotti; il «suono senza fonte» si aggiunge all'indicatore visivo (C-34). Effetti posizionali udibili solo dopo la correzione dell'ascoltatore 2D del viewport del mondo (difetto trovato dalla revisione, con test sul picco del bus); stream generati all'avvio; priorità nel pool per preavviso, crollo, colpo e morte. Volumi separati aggiunti nel ciclo 2.
- **World Plan, Fase A** (`game/world/plan/`): mini-piano deterministico di 22–26 nodi su 2 livelli, 1 pozzo con stessa (x, y), 3 landmark, 25–35% di archi non-ponte, validatore e serializzazione; le garanzie valgono per il **grafo**, non per la geometria scavata: incroci tra gallerie e passaggi a meno di 8 celle da un terzo nodo sono controllati solo sul segmento rettilineo tra i centri, non sul corridoio che i chunk scaveranno; il fallimento per tentativo è ≈50% (nessun plan di emergenza su 500 seed provati dopo i controlli geometrici); integrato nel ciclo 2 (sotto).

**Ciclo 2 — esplorazione verticale (2026-12-14)**, verificato nel container (test headless con percorrenza camminata, scenario con screenshot dei due livelli, controllo di rendering OpenGL ES; nessun dispositivo):
- **Due livelli generati dal mini-piano** (`gen_version` 3): ogni livello è un `WorldLayout` costruito dai nodi e dalle gallerie del plan, con rumore proprio; il pozzo occupa la stessa (x, y) sui due livelli (TECHNICAL_DESIGN §7.6) con un disco sempre aperto e senza geologia fragile attorno. Un solo livello attivo: al cambio le viste si scaricano e i dati restano in cache. Raggiungibilità dalla partenza di ogni livello a tutti i nodi e al pozzo verificata sulla **geometria reale dei chunk** per 200 seed nei test (più 1500 in una prova una tantum), non solo sul grafo.
- **Pozzo giocabile in entrambe le direzioni**: azione tenuta ≈0,6 s vicino al pozzo (come il recupero dello zaino, nessuna attivazione accidentale), arrivo alla stessa (x, y) con breve dissolvenza; il pozzo non si può ostruire con un puntello. Percorso **camminato** con la collisione reale (stazione → pozzo → discesa → nodo più lontano del livello 1 → ritorno → risalita) su 5 seed.
- **Persistenza** (formato 3): livello attivo, piano congelato, delta e giacimenti per livello, zaini con livello; i salvataggi precedenti (formato 2, gen 2) si caricano e continuano nel mondo a un livello con cui sono nati (Q-19); «Nuova spedizione» archivia il salvataggio (`.prev`, `.prev2`…; un archivio non viene mai sovrascritto né cancellato) e avvia un mondo a due livelli, per ora con lo **stesso seme** predefinito (stessa mappa). Morte al livello 1: zaino lasciato sul livello 1, ritorno alla stazione del livello 0. La creatura di M2 vive solo nel livello 0.
- **Secondari**: volumi separati (generale, musica, effetti; la musica non esiste ancora, Q-06) nel pannello; post-elaborazione spostata sul contenitore del viewport (niente copia dello schermo a ogni fotogramma).
- Misure nel container (desktop, non dispositivo): piano ≈6 ms, due layout ≈1 ms, 24 chunk di un livello ≈107 ms (≈4,5 ms/chunk); il cambio livello ricostruisce in modo sincrono le viste dell'anello attorno all'arrivo (≈125 ms la prima volta, ≈51 ms con i dati già in cache, headless); il precaricamento dei `ChunkData` del livello adiacente previsto da TECHNICAL_DESIGN §7.6 **non** è implementato.
- **Revisione indipendente** (qa-reviewer, opus): gen 2 identica al codice precedente, gen 3 deterministica e indipendente dall'ordine, salvataggi robusti a file manipolati. Difetti trovati e corretti, ciascuno con un test di regressione: azione tenuta sul pozzo che faceva rimbalzare tra i livelli (ora un viaggio per pressione); seconda «Nuova spedizione» che cancellava l'archivio precedente; intestazioni di tipo inatteso che causavano errori di script; validatore gen 3 senza limite sulla frazione aperta; crolli in avviso annullati dal cambio di livello (ora crollano subito). Restano come limiti noti: la creatura resta ferma nel livello 0 mentre il giocatore è al livello 1 (superato nel ciclo 3); la sonda di rendering non copre la post-elaborazione del contenitore; il generatore legacy è un ramo negli stessi file anziché in `world/gen/v2/`; la suite di test dura ≈90 s (≈55 s per la validazione di 200 seed).

**Ciclo 3 — espansione del gioco (2026-12-14)**, verificato nel container (suite interna, controllo di rendering OpenGL ES, scenario automatico di 28 screenshot con discesa animata, landmark e mappa; nessun dispositivo):
- **Moduli e landmark** (`gen_version` 4 = gen 3 + identità, TECHNICAL_DESIGN §6.9): 16 moduli fisici neutri (stazione, anticamera del pozzo, 5 landmark, 8 minori; nessun testo e nessuna implicazione narrativa, N-01…N-15 intatti), assegnati ai nodi del plan da una funzione pura `ModuleAssigner` (il plan e il suo hash non cambiano), con tre temi di area (naturale, di servizio, cristallo) e una `RegionDef` per livello (ambiente cromatico e pesi dei temi: prima identità della Crosta, non ancora le altre quattro regioni). I moduli si stampano prima di gallerie e pozzo, quindi non possono chiuderli; il validatore controlla ingombro, sovrapposizioni e nodi aperti sulla geometria reale. Gen 2 e gen 3 restano identici (golden invariati). Validazione su 600 seed (una tantum): 0 fallimenti; nei test 60 seed.
- **Arte integrata**: 8 oggetti di scena 16×24 (puntelli, telaio, lampada ambra con luce, casse, barile, carrello, stalagmite, rastrelliera) e 6 decalcomanie di pavimento (rotaie, assi, pozza, cavi, fuliggine) disegnati proceduralmente da `tools/art/props_crosta.py` (categoria 2 di Q-21, nessuna immagine generata da modelli, C-28; il giudizio resta al proprietario in scena); le lampade proiettano luce ambra sulla scena, contro il ciano dei cristalli; tinta ambientale per livello.
- **Mappa multilivello**: memoria per livello (celle note, parete/aperto/speciale, raggio di scoperta 9) salvata col mondo (campo facoltativo `map`, formato 3 invariato), vista a schermo intero con selettore di livello, zoom 1–4×, trascinamento e pizzico, pozzo e posizione del giocatore; il mondo è in pausa mentre la mappa è aperta; indicatore di livello nell'HUD. Costo di scoperta ≈0,5 ms (container).
- **Discesa e risalita animate** (≈0,85 s in tutto): il personaggio scende nel passaggio, lo schermo si oscura, si cambia livello al buio, arrivo con polvere e dissolvenza; suoni propri (scala, vento, atterraggio); controlli bloccati solo durante l'animazione e restituiti all'arrivo; stato e posizione coerenti anche con salvataggio e morte.
- **Minaccia multilivello** (`ThreatManager`): una creatura per livello, ognuna ferma o attiva col proprio livello; la creatura che ha inseguito il giocatore fino al pozzo può **seguirlo** dopo 3,5–6,5 s con un preavviso sonoro (raschio dal pozzo) di almeno 2 s e un tempo di recupero di 20 s; nuovo stato **PROWL** (si aggira a 14–18 celle, segnali di raschio e respiro posizionali, non attacca mai direttamente); zona sicura attorno alla stazione. Persistenza v2 della minaccia (legge ancora v1). Nessun combattimento obbligatorio. Ambiente sonoro diverso per livello e quattro nuovi effetti di minaccia.
- **Nuove spedizioni con seme diverso**: «Nuova spedizione» sceglie un seme nuovo non coincidente con quello archiviato (`ExpeditionSeed`), mostrato nelle impostazioni come `A3F2-91C4`; `--seed=` lo riproduce; il salvataggio precedente resta archiviato (`.prev`…). Un mondo nuovo viene scritto subito su disco, così il seme non cambia al riavvio.
- **Revisione indipendente** (qa-reviewer, opus): nessun difetto critico; gen 4 valida su 150 seed con hash identici in due esecuzioni e indipendente dall'ordine dei chunk; gen 2 e gen 3 identiche bit per bit al codice precedente (40 seed); salvataggi gen 3 e creatura v1 del ciclo precedente caricabili, input ostili (mappa, creatura, seguace) senza perdita del mondo. Difetti trovati e corretti con test di regressione: il mondo riprendeva con le impostazioni aperte dopo aver aperto e chiuso la mappa; i segnali del seguace e della ronda erano solo sonori (ora anche l'indicatore di direzione sul bordo, C-34); `travel_through_shaft()` diretto durante l'animazione poteva cambiare livello due volte; la memoria della mappa copiava l'array delle celle in sospeso a ogni cella nuova. **Non corretti** (minori): una creatura gen 3 salvata con la tana vecchia riparte dormiente nel 18% dei seed (il mondo resta intatto); con `--seed=` o `--ephemeral` «Nuova spedizione» ricrea lo stesso mondo (solo debug); due creature sullo stesso livello ricostruiscono ciascuna la propria mappa delle distanze 64×64 (≈2,7 ms nel container) e possono coincidere nello stesso fotogramma: rischio di prestazioni **aperto** finché non misurato su dispositivo; con gli effetti ridotti le lampade palpitano ancora fino a 0,2 s dopo il cambio; la profondità «30 m per livello» della mappa non è registrata come parametro B.
- **Difetto trovato dalla CI su emulatore Android e corretto**: il primo APK del ciclo andava in crash nel thread audio (SIGSEGV nel mixer di Godot) a ≈4 s dall'avvio, cioè al primo giro dei bed ambientali in loop (`AudioStreamWAV` con `LOOP_FORWARD`); non riproducibile in desktop (driver audio fittizio) né dalla suite. Rimedio: nessun loop del motore; i bed sono stream normali da 20 s con dissolvenze di 1 s, rilanciati dal direttore alla fine (test su desktop in tempo reale: 3 avvii in 45 s). Tutto dipende dalla conferma sulla CI della build corretta: nessuna prova su dispositivo.
- **Limiti noti**: densità e spaziature del decor sono provvisorie; le rotaie nelle gallerie diagonali si interrompono ogni tanto; le gallerie verticali hanno pochi oggetti di scena; il pozzo non ha ancora un'animazione della figura (solo scostamento e dissolvenza); il precaricamento dei dati del livello adiacente non c'è; la mappa non ha marcatori manuali né scanner; l'IA del follower e del PROWL non è bilanciata su dispositivo (tutti i tempi provvisori, B-xx); nessuna delle altre quattro regioni esiste; nessun APK provato su dispositivo.

**Ciclo 4 — prima esperienza di gioco completa della Crosta (2026-12-15)**, verificato nel container (suite interna 586 test, controllo di rendering OpenGL ES, scenario automatico di 40 screenshot, sonde di generazione; nessun dispositivo; l'esito della CI su emulatore è riportato solo dopo l'esecuzione reale):
- **Ciclo giocabile stazione → spedizione → rientro** (`gen_version` 5 = gen 4 + oggetti, nascondigli, moduli estesi, terminale; gen 2, 3 e 4 restano identiche bit per bit e caricabili): nella stazione c'è un **terminale** che apre un pannello «Stazione» (spedizione n., stato, zaino e puntelli, scorta di minerale con un solo gesto «prepara un puntello» a 2 minerale, **cavità rilevate** con direzione, distanza e livello — il nome si legge solo dopo averle raggiunte —, registro di luoghi, nascondigli, reperti, lampade, livello più profondo e rientri). La spedizione si apre uscendo dalla zona della stazione e si chiude rientrando: il minerale entra nella scorta, Salute ed Energia si ripristinano, salvataggio automatico; la morte la chiude. Nessun timer, valuta, manutenzione o parametro oltre Salute, Energia e Capienza zaino (GDD §12).
- **Oggetti interagibili** (pressione tenuta, un solo uso, stato persistente nel delta del livello): cassa di rifornimenti (+2 puntelli), colonnina di carica (Energia), armadietto di soccorso (Salute), lampada di servizio (si accende e diventa **rifugio**), reperto anonimo (solo conteggio, nessun testo). Un oggetto inutile in quel momento non si consuma. Sprite 16×24 propri, con strato luminoso per gli elementi emissivi, e sei elementi di scenografia (cristalli, basalto, travi, serbatoio, argano, tubature).
- **Ambienti e livello**: 8 moduli nuovi (5 minori e 3 landmark: sala macchine, sala a colonne, passerella sulla fossa) e oggetti utili nei landmark esistenti (2–4 per landmark); nomi di luogo **neutri** (nessun significato narrativo). **Nascondigli** (1–3 per livello, validati su 300 seed: 879, 0 errori): tasche chiuse 5×5…9×7 raggiungibili **solo scavando** (2–3 celle, durezza ≤ 3, quindi con il piccone base) a fine di un cunicolo cieco di 3–6 celle, con cassa, reperto e talvolta colonnina; il validatore controlla sulla geometria reale che l'interno non sia raggiungibile a piedi e lo sia scavando. Circa il 2,8% dei livelli resta senza nascondigli quando non c'è posto.
- **Minaccia senza combattimento** (`ThreatManager`): in un rifugio la creatura non percepisce il giocatore, non entra nel raggio (5 celle + margine) e non può colpire; **ricerca** (tragitto cauto verso l'ultima posizione o la sorgente di un rumore, giri di testa, ritorno alla tana); una creatura dormiente può **indagare** su scavo e corsa entro ≈17–22 celle; `menace()` 0..1 (stato, distanza, vista, rifugio) che abbassa le luci con tremolio ≤ 2 Hz, attenua il bed e fa partire un battito ≤ 2 Hz; **tracce** sul pavimento (`TrailMarks`, 128 segni, 40 s); rarissima **apparizione** non violenta (1,2 s, nessun danno, almeno 120–300 s di attesa) con un rombo dalla sua direzione. Versioni ridotte con `reduced_effects`. Persistenza della minaccia v2 con campi facoltativi (legge anche v1). Mappe delle distanze delle creature ricostruite al più una per fotogramma.
- **Audio per area** (nessun loop nativo del motore): quattro paesaggi (naturale, di servizio, cristallo, frattura) con eventi ambientali deterministici programmati ogni 6–20 s (gocce, scricchiolii, metallo, vento, tintinnii, rombi), transizioni con dissolvenza, sedici nuovi effetti (oggetti, battito, rifugio). **Nessun suono è stato ascoltato da una persona**: solo analisi numerica delle forme d'onda e una prova in tempo reale di 66 s; il giudizio spetta al proprietario in scena. Il precaricamento degli stream (`warm_up`) costa ≈1,5 s nel container (desktop): su telefono sarà maggiore, **non misurato**.
- **Persistenza**: formato 3 invariato, campi facoltativi `decor` (per livello) e `journal`; valori malformati non scartano il mondo (avviso). Oggetti usati, lampade accese, scorta e registro sopravvivono a salvataggio, ricaricamento e cambio di livello (test d'integrazione). I salvataggi gen ≤ 4 si caricano ma **non hanno il terminale né gli oggetti**: il ciclo della stazione esiste solo nei mondi nuovi (gen 5).
- **Mappa**: segnalini dei luoghi raggiunti e delle lampade accese.
- **Differenze percepibili rispetto al Ciclo 3**: stazione con terminale e pannello; oggetti con effetto concreto e feedback (testo, suono, sprite); lampade-rifugio; nascondigli da scavare; tre landmark e cinque minori in più; creatura che ascolta, cerca e lascia tracce; suono e luce che reagiscono alla minaccia; obiettivi esplorativi leggibili (cavità rilevate da raggiungere, nascondigli da trovare, reperti), senza missioni gestionali.
- **Revisione indipendente** (qa-reviewer, **opus**, eseguita davvero): gen 2, 3 e 4 identiche bit per bit a HEAD su 10 seed (hash di tutti i chunk), gen 5 deterministica anche con ordine di visita invertito; salvataggi gen 3 e 4 caricabili; 13 casi di `decor`/`journal` malformati senza perdita del mondo; raggiungibilità su 60 seed × 2 livelli (182 nascondigli chiusi a piedi e apribili scavando con durezza ≤ 3, 1219 oggetti tutti su celle aperte con parete a nord). Difetti trovati e **corretti con test di regressione**: dopo il pozzo i rifugi non venivano reimpostati nella minaccia mentre l'HUD diceva «Rifugio» (importante); HUD e minaccia misuravano il raggio del rifugio in due modi (importante, ora una sola definizione); oggetto con parete a nord scavata invisibile ma usabile; pressione tenuta dopo un uso che passava allo scavo; rientro dei mondi gen ≤ 4 in una scorta inutilizzabile; messaggio della cassa sempre «+2» anche quando ne dà 1; `deepest_level` senza tetto; `expedition_no` non incrementato alla morte; un salvataggio alterato poteva creare una lampada-rifugio in una cella qualsiasi. Il revisore **non** ha potuto eseguire lint, `check_game.py` né ascoltare l'audio.
- **Limiti noti e non verificato**: tutti i valori (effetti, raggi, tempi) sono provvisori (B-xx) e non bilanciati su dispositivo; nessun playtest; il giudizio su sprite e suoni spetta al proprietario (D-05); un solo tipo di creatura (nessun nuovo comportamento di specie); le sei decalcomanie del pavimento nuove non sono state fatte; la scenografia è solo visiva; le cavità rilevate compaiono tutte dall'inizio (non c'è scoperta progressiva del rilevamento); il pannello è a schermo intero con font fisso a scala di larghezza (da provare su schermi reali); `world_root.gd` supera il limite di 1000 righe del lint (deroga esplicita `max-file-lines`, da scorporare); la suite completa dura ≈5 minuti nel container (aumento dovuto a validazione gen 5 e generazione audio per ogni direttore; il limite di `tools/check_game.py` per i test è stato portato a 20 minuti); nessuna misura su dispositivo; spike S1–S10 non eseguiti.

**Non implementato** (nessuno di questi punti è dichiarato fatto): le altre quattro regioni e i moduli oltre i 24 della Crosta (16 + 8 del ciclo 4); marcatori manuali della mappa e scanner; **scoperta narrativa** (prologo, scena, terminale, Archivio) — bloccata dal gate G-N1 e dalla protezione degli slot N-01…N-15; audio definitivo e cue musicale; inventario oltre il peso; strumenti oltre il piccone base.

**Non verificato**: tutti i criteri tecnici di §5.3 (60 fps, PSS, soak, batteria, 100 seed, kill-test su device), i criteri di qualità percepita (nessun playtest esterno) e il giudizio sul kit artistico (D-05). Nessuna misura su dispositivo; APK di debug costruito in CI e provato solo su emulatore; spike S1–S10 «non eseguiti».

**Questioni aperte emerse**: Q-24 (luce direzionale vs lampada circolare) e Q-25 (come scavare un giacimento intatto, P-35). Con una regola della luce radiale la creatura non potrebbe colpire (l'attacco avviene entro 1 cella, dentro la luce piena): il prototipo usa un cono verso cui guarda il giocatore, in attesa di decisione.

### 5.4 Perché è rappresentativa
Copre i tre rischi maggiori: tecnico (chunk, luce, determinismo su Android), di design (scavo, orientamento, peso, minaccia) e di identità (atmosfera + narrazione ambientale ambigua).

---

## 6. Milestone M3 — Definizione di MVP

**MVP = Atto 0 + Atto I giocabile e rifinito**, pronto per una *closed beta*. Non è una demo: è il **primo 15–20%** del gioco con tutti i sistemi *strutturali* al loro livello definitivo.

**Dentro l'MVP**
- **Base completa**: camera di comunicazione, deposito, banco, **fornace**, **laboratorio**, archivio, preparazione, console di salvataggio, stazione di calata.
- **Regione 1 completa** (Q0–Q3): 5–8 aree memorabili, ≈25–35 moduli, ≈20–25 documenti, 3–5 scene, 2–4 creature/fenomeni.
- **Sistemi completi**: movimento/camera/controlli, interazione contestuale (standard e importante), scavo+estrazione completi (H1–H4), inventario a peso con sovraccarico, equipaggiamento e barra rapida, **mappa multilivello** con marcatori, **scanner** base, attraversamento verticale (rampe, scale, corde, ascensore), crolli e **gas**, **zaini** e morte con conseguenze, creature con IA (2–3 tipi per la Regione 1, GDD §10), direttore di tensione, StoryDirector con beat B0–B1, **laboratorio e analisi**, Archivio e Piste, salvataggio completo (3 slot, backup, console), difficoltà (cursori), accessibilità di base completa.
- **Strumenti**: piccone T1–T2, lampada L1–L2, scanner S1, zaino (2 livelli), razzi, puntelli, maschera, corda e rampino, cella energetica, kit medico.
- **Audio** completo per la Regione 1 (ambienti, firme, tema centrale e variazione regionale, indicatori sonori).
- **Localizzazione** predisposta.
- **Tutorial diegetico** integrato.
- Chiusura dell'Atto I: B1.3 scritto in **compatibilità multipla** (esito ambiguo, P-37 ratificato): N-11 si decide a G-N2, dopo l'MVP, e B1.3 può essere riscritto dopo la closed beta.

**Fuori dall'MVP**: Regioni 2–5, acqua profonda, attrezzatura subacquea, trivella, scanner multilivello, commercio, Bacheca delle ipotesi, finale, post-game.

**Valore**: l'MVP *misura* il costo reale di una regione completa e quindi consente di **ricalibrare la stima di 20–30 ore** [C-30] su dati reali.

**Stima**: M3 = 90–150 sessioni [I-06].

---
## 7. Piano dei milestone

| # | Milestone | Contenuto | Sessioni [I-06] | Gate |
|---|---|---|---|---|
| **F0** | Verifiche preliminari | Baseline documentale (questa revisione) | 1–3 | Approvazione del proprietario |
| **M0** | Spike | §3.2 | 12–20 | G0 |
| **M1** | Prototipi dei sistemi fondamentali | §4 | 20–35 | G1 |
| **M2** | **Vertical Slice** | §5 | 30–50 | **G2** |
| **M3** | **MVP** — sistemi core + Regione 1 (Atto 0–I) | §6 | 90–150 | **G3** (ricalibrazione stime, conferma/Piano B) |
| **M4** | Regione 2 — Cristalline (Atto II) | Contenuti, strumenti (isolamento, scanner S2, lampada L3), creature, N-11 | 60–100 | G4 |
| **M5** | Regione 3 — Falda (Atto III) | Acqua, attrezzatura subacquea, pompe, creature; **verità interna approvata prima dei contenuti definitivi dell'Atto IV, idealmente dell'Atto III (G-N3)** | 60–100 | G5 |
| **M6** | Regione 4 — Ecosistema (Atto IV) | Body horror, tessuto, stanze mutevoli, presenze | 60–100 | G6 |
| **M7** | Regione 5 + Finale (Atto V) | Strutture, anomalie, finale giocato, epilogo | 80–130 | G7 |
| **M8** | **Alpha** | Feature e content complete; bilanciamento globale; post-game; accessibilità completa | 40–70 | G8 |
| **M9** | **Beta** | Beta chiusa/aperta, correzioni, store | 30–50 | G9 |
| **M10** | **Ottimizzazione e release** | Ottimizzazione finale, matrice dispositivi, localizzazione, firma | 20–40 | Release |

Nessun milestone M4–M7 inizia prima del gate G3. L'arte, la scrittura e l'audio della regione successiva possono anticipare solo sotto forma di concept e Writer's Bible.

### 7.1 Parallelismo ammesso
Subagent paralleli solo su ambiti disgiunti (es. generazione contenuti testuali di una regione vs test di un sistema), mai sugli stessi file; l'integrazione è sempre del responsabile tecnico.

---

## 8. Dipendenze tra sistemi

### 8.1 Catena critica

```
Risoluzione/Viewport/Input
   └─► Chunk & rendering terreno ──► Generazione (RNG, plan, chunk) ──► Persistenza (delta)
          │                                  │                              │
          │                                  └─► Moduli autoriali ──────────┼──► Salvataggio
          ▼                                                                 │
   Collisioni su griglia ──► Scavo/Estrazione ──► Rumore ──► Creature (IA)  │
          │                       │                            │            │
          ▼                       ▼                            ▼            ▼
    Illuminazione ───► Esplorazione/LOS ───► Mappa ──► Archivio/Narrativa (Story/Tension)
                                  │                                   │
                                  └────────► Zaini/Morte ◄────────────┘
                                                   │
                                                   ▼
                                     Base (lab, banco, fornace) ──► Progressione/Sblocchi
```

### 8.2 Tabella di dipendenze (per sistema)

| Sistema | Richiede | Sblocca |
|---|---|---|
| Viewport/UI/Input | — | Tutto |
| Chunk + Render | Viewport | Generazione visibile, Scavo |
| RNG + Plan + Generazione | — (puro) | Chunk, Moduli, Validazione |
| Collisioni | Chunk | Movimento, creature |
| Scavo/Estrazione | Chunk, Collisioni, Inventario | Hazards, Rumore, Mappa |
| Illuminazione | Render | Esplorazione, Creature (luce) |
| Esplorazione/Mappa | Illuminazione, Chunk | Piste, Scanner, Zaini (marker) |
| Persistenza (delta) | Chunk, Scavo | Salvataggio, Zaini, Mutazioni |
| Salvataggio | Persistenza, GameState | Tutto ciò che persiste |
| Inventario | Content | Estrazione, Zaini, Base |
| Creature | Chunk, Rumore, Luce | Incontri, Direttore |
| Story/Tension | EventBus, Plan (ancore) | Beat, Eventi |
| Archivio | Story, Content | Piste, Analisi, Ipotesi |
| Base | Inventario, Archivio, Save | Progressione |
| Mappa multilivello | Esplorazione, Plan connettori | Navigazione verticale |

### 8.3 Dipendenze di produzione
- **Gate narrativi** (G-N1…G-N5) → sblocco di contenuti per regione.
- **Kit di riferimento artistico** → sblocco della produzione di massa degli asset.
- **Spike** → sblocco dell'architettura.
- **Dispositivi di test** → tutte le misure.

---
## 9. Priorità

### 9.1 Priorità per sistema (coerente con GDD)

| Sistema | S | M | F | O |
|---|---|---|---|---|
| Movimento/controlli | ● | | | |
| Camera | ● | | | |
| Interazione contestuale | ● | (classi complete) | | |
| Scavo | ● | (H1–H4) | (H5, trivella) | |
| Estrazione | ● (1 tipo) | ● (set R1) | ● (tutti) | |
| Illuminazione | ● | | (tier, effetti) | |
| Energia | ● | | | |
| Salute/morte | ● | | | |
| Zaini | ● base | ● completo | | |
| Pericoli | ● (crollo) | ● (gas) | ● (acqua, esplosivo [I-02]) | (esplosioni) |
| Creature | ● (1 incontro) | ● (3–4) | ● (bestiario) | |
| Fenomeni/Tensione | ● (1 evento) | ● | ● | |
| Inventario | ● (peso base) | ● | | |
| Equipaggiamento/barra | ● (minima) | ● | | |
| Mappa | ● (singolo livello) | ● (multilivello + marcatori) | ● (scanner avanzato) | |
| Verticalità | ● (rampa/scala) | ● (corda/ascensore) | ● | |
| Base | ● (stanza minima) | ● (set) | ● | |
| Progressione | | ● (6–8 strumenti) | ● (catalogo) | |
| Archivio/Analisi | ● (minimo) | ● | ● (Bacheca ipotesi) | |
| Commercio | | | ● | |
| Tempo interno | ● | | | |
| Salvataggio | ● (minimo) | ● (completo) | | (export file) |
| Difficoltà | | ● | ● | |
| Accessibilità | ● (base) | ● | ● (audit) | (TTS) |
| Audio | ● | ● | ● | |
| UI/HUD | ● | ● | ● | |
| Generazione | ● (mini-plan) | ● (R1) | ● (R1–R5) | (seed scelto dall'utente) |

### 9.2 Regola di priorità del contenuto
Quando il tempo scarseggia, si taglia in questo ordine: **(1)** contenuto opzionale (misteri secondari; il post-game, primo elemento sacrificabile [P-33]) → **(2)** ricchezza di varianti (moduli, tile) → **(3)** numero di creature → **(4)** sistemi di profondità (commercio, Bacheca) → **mai** la qualità di atmosfera, luce, tensione e narrativa principale.

---
## 10. Rischi tecnici e di produzione

Elenco autorevole in `OPEN_QUESTIONS.md` §7 (R-01…R-22; nessuno dichiarato risolto). Rischi principali per questa roadmap:

| ID | Rischio | Mitigazione nella roadmap |
|---|---|---|
| R-01 | Volume di contenuti per un operatore singolo | Slice+MVP misurano il costo; ricalibrazione a G3; Piano B (§13) |
| R-04/R-05 | Prestazioni di luce e generazione | Spike S1–S3 prima di M1 |
| R-19 | Dipendenza dal proprietario per device e approvazioni | Richieste raggruppate; lavoro headless in parallelo |
| R-20 | Qualità di sprite/audio prodotti come dati | Kit di riferimento (S9), Q-21 |
| R-22 | Godot/Android non eseguibili nel container | S0; esecuzione a cura del proprietario o ambiente alternativo |
| R-03/R-09 | PCG vs ritmo narrativo; softlock | Validatore, simulazione di progressione, bot, CI su migliaia di seed |
| R-17 | Orientamento senza navigatore | Landmark, Piste, marcatori; test di orientamento in M2/M3 |

---

## 11. Criteri di completamento generali

### 11.1 Definition of Done — feature
- Funziona su dispositivo di riferimento a frame rate target.
- Ha test automatico (dove applicabile) e **criteri di accettazione del GDD** soddisfatti.
- Ha impostazioni di accessibilità applicabili (riduzione, alternativa).
- È persistente se serve (salva/carica).
- Non introduce allocazioni per frame nei percorsi caldi (profiling).
- Ha documentazione breve nel registro (se è decisione di design).
- Revisione indipendente (`qa-reviewer`; Opus per le parti critiche) e rilettura del responsabile tecnico.

### 11.2 Definition of Done — contenuto (regione)
- Tutti i beat M raggiungibili in 100 seed validati.
- Documenti/scene passano il test di compatibilità e di funzione del gore.
- Asset approvati secondo la checklist (`ART_DIRECTION.md` §12.4).
- Audio completo (ambienti, firme, cue).
- Playtest: ritmo (intervallo mediano tra fonti di interesse ≤10 min), tensione, orientamento, difficoltà.
- Bilanciamento verificato con 3 cursori di difficoltà.

### 11.3 Definition of Done — milestone
Tutti i criteri del gate; registro delle decisioni aggiornato; elenco difetti noti; stime ricalibrate.

### 11.4 Definition of Done — release
- Zero crash in soak test (≥4 h) su matrice; nessun softlock noto; tutti i seed del set di validazione passano.
- Completo accessibilità e localizzazione dichiarata.
- Classificazione/Policy compilati; privacy semplice (nessuna raccolta dati).
- 3 salvataggi di test (inizio/metà/fine) migrano.
- AAB < limite; tempo di avvio ≤6 s.

---
## 12. Test di qualità

### 12.1 Test automatici (continui)
Vedi `TECHNICAL_DESIGN.md` §20: RNG, plan, chunk, progressione, scavo, inventario, salvataggio, tempo, difficoltà, localizzazione, validazione di migliaia di seed.

### 12.2 Playtest strutturati

| Test | Obiettivo | Metodo | Metriche | Quando |
|---|---|---|---|---|
| **Primo quarto d'ora (FTUE)** | Comprensione senza testi | Osservazione muta, 5–8 persone | Tempo a primo scavo, errori, domande | Slice, ogni milestone |
| **Orientamento** | Navigazione senza navigatore | Compito: tornare alla stazione | Tempo, perdite, uso di mappa/marcatori | Slice, M3 |
| **Tensione e atmosfera** | Efficacia horror | Questionario + osservazione + (opz.) log tensione | Picchi, assuefazione, «ingiustizia» | Slice, ogni regione |
| **Dubbio narrativo** | Ipotesi multiple | Domande aperte post-sessione | N. ipotesi, coerenza, confusione ≠ dubbio | Slice, ogni atto |
| **Leggibilità** | Chiarezza visiva | Device vari, luminosità variabile, esterno | Errori di riconoscimento | Slice, ogni regione |
| **Controlli** | Comfort e precisione | Mani diverse, sessioni 20 min | Errori, fatica, preferenze | S5, slice, M3 |
| **Difficoltà e morte** | Giustizia e recupero | Osservazione, log morti | Cause, % recupero zaino | M3, regioni |
| **Ritmo e tempo** | Durata e scoperte | Log, sessioni lunghe | Tempo/scoperta, grinding | M3, regioni |
| **Accessibilità** | Opzioni funzionanti | Giocatori con esigenze, revisione esperta | Casi problematici | M2, M8 |
| **Sessione breve** | Interrompibilità | Chiusure forzate, chiamate | Perdite, confusione | M3 |

### 12.3 Test tecnici su dispositivo
- **Prestazioni**: frame time, hitch, memoria, batteria, temperatura su matrice (bassa, media, alta; Mali/Adreno; ≥2 rapporti di aspetto).
- **Soak**: 60 min con bot; zero crash, nessun leak >5%.
- **Salvataggio**: kill a casaccio (200 volte).
- **Ciclo di vita Android**: pausa/riprendi, chiamate, rotazione bloccata, low-memory.

### 12.4 Revisione di contenuto
Checklist narrativa (compatibilità, tipo di contraddizione, funzione del gore), art review (Asset Gym), audio review, accessibilità review.

---
## 13. Piano di riduzione dello scope (Piano B)

Se, dopo M3, la ricalibrazione (sessioni reali per regione, cadenza del proprietario) indica che 5 regioni complete non sono realistiche:

| Livello | Azione | Impatto sul concept |
|---|---|---|
| **1** | Ridurre i contenuti opzionali (misteri secondari; post-game, primo elemento sacrificabile [P-33]) | Minimo |
| **2** | Ridurre durata per regione (da 4–6 h a 3–4 h) con densità invariata | Durata ≈15–20 h. **Modifica C-30: richiede decisione del proprietario** |
| **3** | Fondere Regione 3 (Falda) e Regione 2 (Cristalline) in un'unica regione con identità composita | Meno variabilità; la narrativa resta. **Modifica C-11: richiede decisione del proprietario** |
| **4** | Rimandare la Regione 4 o 5 in un'espansione post-lancio con finale provvisorio | Rischio di finale incoerente; **sconsigliato**. **Modifica C-11: richiede decisione del proprietario** |

**Principio**: si riduce *l'ampiezza*, non la *qualità*; la durata (20–30 h) è un obiettivo **indicativo** [C-30], non un vincolo da raggiungere con riempitivi.

---
## 14. Gate decisionali

| Gate | Quando | Domande da rispondere | Decisione |
|---|---|---|---|
| **G0** | Fine M0 (spike) | Gli spike hanno chiuso i rischi tecnici? | Procedere/modificare architettura |
| **G1** | Fine M1 (prototipi) | Sistemi fondamentali integrati e testati? | Procedere alla slice |
| **G2** | Fine M2 (Slice) | Qualità e prestazioni raggiungono i criteri? | Procedere/riprogettare/fermare |
| **G3** | Fine M3 (MVP) | Sistemi completi per la Regione 1, beta positiva, stime ricalibrate? | Confermare scope o attivare Piano B |
| **G4–G7** | Fine di ogni regione | Qualità costante? Costo per regione sostenibile? | Procedere/aggiustare |
| **G8** | Fine M8 (Alpha) | Content/feature complete, bilanciamento e accessibilità a posto? | Beta |
| **G9** | Fine M9 (Beta) | Qualità, stabilità, store? | Release |
| **G-N1..N5** | Vedi `NARRATIVE_DESIGN.md` §3.4 | Decisioni narrative approvate | Sblocca scrittura |

---
## 15. Cadenza di produzione dei contenuti

**Per ogni regione** (≈60–100 sessioni [I-06], in fasi):
1. **Fase 0**: Writer's Bible della regione, livelli R coperti, beat, slot documento, landmark, set piece; kit di riferimento artistico.
2. **Fase 1**: moduli autoriali, tileset, creature (silhouette → animazioni), audio (ambiente + firme).
3. **Fase 2**: integrazione nel plan, documenti, scene, eventi, test di raggiungibilità.
4. **Fase 3**: bilanciamento, playtest, accessibilità, polish.
5. **Chiusura**: gate della regione.

**Regola**: nessuna regione inizia prima che la precedente abbia superato il suo gate, salvo concept/art/Writer's Bible.

---

## 16. Prossimi passi concreti

1. **Il proprietario esamina la baseline** (`OPEN_QUESTIONS.md` §0 e §2). P-26, P-33 e P-37 sono **ratificate (2026-12-13)**; resta consigliata la ratifica di P-13, P-17, P-27.
2. **Il proprietario risponde** a Q-22 (identificare il dispositivo fisico primario e la cadenza di test; requisito provvisorio già registrato). Q-21 è approvata; Q-23 (account store, firma, distribuzione, visibilità del repository, Writer's Bible) resta aperta e rinviata. Q-02, Q-03, Q-05, Q-06, Q-07 non bloccano M0.
3. ~~Approvazione per la creazione del progetto Godot~~: **concessa il 2026-12-13** (M0). Resta **da approvare esplicitamente** il push del branch [C-38], oltre alle decisioni su rete/SDK Android (§3.3).
4. **M0 completata, M1 implementata come prototipo** (§3.4): S0 (ambiente) è «Parziale» (§3.3); S1–S10 restano non eseguiti e richiedono dispositivo o nuova autorizzazione. Il prossimo passo è la valutazione del prototipo da parte del proprietario (D-05, G1).
5. **Writer's Bible v0** (gate G-N1) in parallelo a M0.
6. **Specificare nel GDD il canale di comunicazione a due vie** con sorgente anonima [P-26], prima di M3: è un compito di design, non una decisione (la natura della sorgente resta non definita e non rivelata; il canale non risolve DQ-2 né anticipa N-11). Il costo stimato (R-01) non è un requisito approvato.
