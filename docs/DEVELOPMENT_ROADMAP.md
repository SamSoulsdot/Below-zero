# BELOW ZERO — Development Roadmap

> Versione 0.1 — pre-produzione.
> **Le durate sono ipotesi [I-05]** calcolate per un team ridotto (≈2–4 persone: sviluppo/design, pixel artist, scrittura e audio part-time) e **vanno ricalibrate** quando saranno note le risorse reali (Q-01). Le dipendenze, l'ordine e i criteri di uscita invece sono pensati per restare validi.
> Legenda: **[C-nn]** confermato · **[P-nn]** proposta · **[I-nn]** ipotesi · **[T-nn]** verifica tecnica · **[R-nn]** rischio. Registro in `OPEN_QUESTIONS.md`.

---

## 1. Principi di sviluppo

1. **Verticale prima di orizzontale.** Si dimostra la *qualità* in un frammento stretto, poi si allarga. **Non si sviluppano le cinque regioni in parallelo.**
2. **I rischi tecnici si risolvono con spike su dispositivo reale, prima della vertical slice** (§2).
3. **Narrativa e atmosfera sono in produzione dal primo giorno**, non «aggiunte alla fine»: la slice contiene un evento horror e una scoperta narrativa.
4. **Un solo giocatore-test: il dispositivo.** Nessuna decisione di rendering/prestazioni senza misura su Android.
5. **Contenuto dopo sistemi, ma sistemi guidati dal contenuto.** I sistemi si fermano al minimo che serve alla regione in lavorazione.
6. **Gate decisionali espliciti** (§12) per evitare di produrre contenuto su fondamenta non validate.
7. **Il registro delle decisioni** (`OPEN_QUESTIONS.md`) si aggiorna a ogni milestone: *nessuna proposta diventa decisione senza approvazione registrata*.

---

## 2. Milestone M0 — Spike e fondazioni

**Obiettivo**: eliminare gli incognite tecniche che possono invalidare l'architettura. **Nessuna feature di gioco**: prototipi usa-e-getta e misure.

| Spike | Domanda | Criterio di uscita |
|---|---|---|
| **S1 Rendering/Chunk** [T-01] | `TileMapLayer` con aggiornamento spalmato: 9 chunk attivi senza hitch? | Frame time p95 <16,6 ms con streaming su device medio; altrimenti si adotta alternativa B (renderer custom) |
| **S2 Illuminazione** [T-02] | Light2D con ombre + occluder tile vs maschera shadowcasting: costo e look | Scelta documentata; budget ≤8 ms GPU |
| **S3 Generazione** [T-04] | CA + corridoi in GDScript su worker thread: ms/chunk | ≤50 ms/chunk; altrimenti decisione su GDExtension |
| **S4 Determinismo** [T-03] | Stesso seed → stessi byte su desktop e ≥2 device | 100% hash uguali su 100 seed; RNG/rumori interi confermati |
| **S5 Input** [T-10] | Joystick + azione + corsa: comfort, latenza | ≤100 ms; test su ≥5 persone |
| **S6 Risoluzione** [T-06] | Scala intera, SubViewport, UI nativa: 6 formati schermo | Config. definitiva (larghezza logica, UI scale) |
| **S7 Audio** [T-07] | Latenza e routing bus | Valori misurati, impostazioni scelte |
| **S8 Salvataggio** [T-08] | Scrittura atomica su `user://` Android; kill durante scrittura | 0 corruzioni su 200 prove |
| **S9 Pixel art test** | Kit di riferimento (1 parete, 1 pavimento, 3 props, protagonista idle/walk) nella Asset Gym | Look approvato su device; decisione su tile 16 e risoluzione logica |

**Altre attività di M0**:
- Repo, struttura cartelle, CI (lint, test, export debug), convenzioni, strumenti (Aseprite, Git LFS, gdUnit4/GUT) [P-40].
- **Writer's Bible v0**: tono, formati dei documenti, famiglie interpretative di lavoro [I-01], regole di compatibilità; **Gate G-N1**.
- **Scheda del dispositivo di riferimento** e matrice di test (Q-13).
- Prima stima di produzione con dati reali di velocità.

**Durata (ipotesi [I-05])**: 3–4 settimane.
**Uscita (Gate G0)**: tutte le domande degli spike hanno risposta registrata; le architetture A/B sono scelte; nessun «non lo sappiamo» bloccante.

---

## 3. Milestone M1 — Vertical Slice

### 3.1 Scopo

**Dimostrare la qualità effettiva del gioco** in 15–25 minuti giocabili: *movimento, scavo, esplorazione, atmosfera, illuminazione, un evento horror e una scoperta narrativa* [requisito]. Deve convincere un giocatore esterno che BELOW ZERO è il gioco che ci si aspetta dal concept, **non** una demo tecnica.

### 3.2 Contenuto della slice

| Area | Dentro la slice (S) | Fuori dalla slice |
|---|---|---|
| **Movimento** | Joystick 360°, camminata/corsa, accelerazione, collisioni, camera con anticipo | Sovraccarico (solo peso semplice) |
| **Scavo** | Scavo celle con crepe/frammenti/suoni; 3 durezze; picconi T1; estrazione di **1 materiale** | Strumenti avanzati, trivella |
| **Esplorazione** | Mondo a chunk generato da seed (mini-plan ≈25 nodi, 2 livelli Crosta, 1 connettore verticale), ≈10–12 moduli autoriali, 3 landmark, persistenza dei delta | Altre regioni, acqua, gas complesso |
| **Atmosfera** | Lampada ambra con bande/dither, ombre, ambiente sonoro, silenzi, 1 cue musicale, gocciolii, scricchiolii | Variazioni regionali del tema |
| **Illuminazione** | Lampada + cristalli/luci di cantiere + 1 razzo; tier Alta/Bassa | Bioluminescenza, luci anomale complesse |
| **Pericolo** | Crollo in zona fragile con avviso e puntello (1 puntello) | Gas, acqua |
| **Evento horror** | **1 evento**: suono senza fonte + sagoma al limite della luce + calo della lampada; nessun danno; telegraph; riducibile | Fenomeni multipli, direttore completo (versione minima) |
| **Creatura** | *(opz.)* 1 creatura semplice con luce/rumore (es. Strisciante) | Combattimento complesso |
| **Narrativa** | Prologo breve in base; 1 scena ambientale (accampamento); **1 scoperta**: terminale con log che contraddice un appunto precedente (tipo B); Archivio minimo con 3–4 voci | Laboratorio, analisi, ipotesi |
| **Morte/Zaino** | Morte → base, zaino lasciato, marcatore in mappa, recupero | Conseguenze ambientali complesse |
| **Mappa** | Mappa a livello singolo con celle esplorate e marcatore di zaino | Multilivello, scanner, marcatori |
| **Salvataggio** | Autosave + caricamento; delta minimi | Console, backup multipli, slot multipli |
| **UI** | HUD minimo, azione contestuale, inventario semplice, pausa | Tutte le altre schermate |
| **Accessibilità** | Riduzione effetti, scala HUD, volumi separati | Set completo |

### 3.3 Scenario di riferimento (≈20 min, pattern, non canone)

1. **Base (2 min)**: quiete rotta; tentativo di contatto fallito; prendere l'equipaggiamento; calata.
2. **Prime gallerie (4 min)**: movimento, luce, lettura geologica; primo scavo; estrazione; puntello.
3. **Segni della spedizione (3 min)**: accampamento; scena ambientale a 3 livelli di lettura.
4. **Tensione (3 min)**: crollo in zona fragile; prima biforcazione; scelta di dove andare.
5. **Evento horror (2 min)**: suono, sagoma, lampada che vacilla; nessuna soluzione «di combattimento».
6. **Scoperta (3 min)**: terminale con log; confronto con appunto precedente; domanda aperta.
7. **Rientro (2–3 min)**: ritorno alla base (o morte facoltativa e recupero); nuova domanda; fine slice.

### 3.4 Criteri di completamento (Definition of Done della slice)

**Tecnici**
- 60 fps (p95 ≥ 55) per 20 minuti su dispositivo di riferimento medio-basso; **nessun hitch >33 ms** durante lo streaming.
- Memoria PSS ≤400 MB; nessun aumento >5% in 30 min di soak.
- Determinismo: 100 seed → plan e chunk identici; ordine di visita irrilevante.
- Persistenza: gallerie, depositi e zaino identici dopo salvataggio/caricamento/kill.
- Nessun crash in 10 sessioni da 20 min su ≥3 dispositivi.
- Batteria ≤15%/30 min a 50% di luminosità; nessun throttling percepibile.

**Qualità percepita (5–8 giocatori esterni)**
- ≥75% *vuole continuare a giocare* a fine slice.
- ≥70% descrive spontaneamente **tensione/atmosfera** e **curiosità** per la storia.
- ≥70% formula ≥2 ipotesi differenti su ciò che è accaduto.
- ≥80% comprende l'azione contestuale senza testo esplicito.
- ≥80% attribuisce correttamente la causa di un eventuale danno.
- 0 blocchi di progressione.

**Contenuto narrativo**
- La scena ambientale e il documento superano il **test di compatibilità** (`NARRATIVE_DESIGN.md` §2.3).
- Nessuno slot [N-nn] è stato definito per accident.

**Gate G1 (Go/No-go)**: se i criteri tecnici falliscono → rivedere architettura; se la qualità percepita fallisce → *rivedere atmosfera/ritmo prima di aggiungere contenuti*.

### 3.5 Durata (ipotesi [I-05])
10–14 settimane.

### 3.6 Perché questa slice è rappresentativa
Copre i **tre rischi più grandi** del gioco: (1) *tecnico* (chunk + luce + determinismo su Android), (2) *di design* (scavo/orientamento/peso: il loop di spedizione), (3) *di identità* (atmosfera horror + narrazione ambientale con ambiguità). Se questi tre reggono, il resto è produzione di contenuti.

---

## 4. Definizione di MVP

**MVP = Atto 0 + Atto I giocabile e rifinito**, pronto per una *closed beta*. Non è una demo: è il **primo 15–20%** del gioco con tutti i sistemi *strutturali* al loro livello definitivo.

**Dentro l'MVP**
- **Base completa**: camera di comunicazione, deposito, banco, **fornace**, **laboratorio**, archivio, preparazione, console di salvataggio, stazione di calata.
- **Regione 1 completa** (Q0–Q3): 5–8 aree memorabili, ≈25–35 moduli, ≈20–25 documenti, 3–5 scene, 2–4 creature/fenomeni.
- **Sistemi completi**: movimento/camera/controlli, interazione contestuale (standard e importante), scavo+estrazione completi (H1–H4), inventario a peso con sovraccarico, equipaggiamento e barra rapida, **mappa multilivello** con marcatori, **scanner** base, attraversamento verticale (rampe, scale, corde, ascensore), crolli e **gas**, **zaini** e morte con conseguenze, creature con IA (3–4 tipi), direttore di tensione, StoryDirector con beat B0–B1, **laboratorio e analisi**, Archivio e Piste, salvataggio completo (3 slot, backup, console), difficoltà (cursori), accessibilità di base completa.
- **Strumenti**: piccone T1–T2, lampada L1–L2, scanner S1, zaino (2 livelli), razzi, puntelli, maschera, corda e rampino, cella energetica, kit medico.
- **Audio** completo per la Regione 1 (ambienti, firme, tema centrale e variazione regionale, indicatori sonori).
- **Localizzazione** predisposta.
- **Tutorial diegetico** integrato.
- Chiusura dell'Atto I: B1.3 con **esito ambiguo** (N-11 definito a G-N2).

**Fuori dall'MVP**: Regioni 2–5, acqua profonda, attrezzatura subacquea, trivella, scanner multilivello, commercio, Bacheca delle ipotesi, finale, post-game.

**Valore**: l'MVP *misura* il costo reale di una regione completa e quindi consente di **ricalibrare la stima di 20–30 ore** [C-30] su dati reali.

**Durata (ipotesi [I-05])**: M2+M3 ≈ 20–28 settimane dopo la slice.

---

## 5. Piano dei milestone

| # | Milestone | Contenuto | Durata [I-05] | Gate di uscita |
|---|---|---|---|---|
| **M0** | Spike e fondazioni | §2 | 3–4 sett | G0 |
| **M1** | **Vertical Slice** | §3 | 10–14 sett | **G1** |
| **M2** | Sistemi core | Base completa, inventario, mappa multilivello, salvataggio completo, creature (IA), hazards, direttore di tensione, laboratorio/analisi, difficoltà, accessibilità base | 10–14 sett | G2 (feature-complete per Regione 1) |
| **M3** | **MVP — Regione 1 (Atto 0–I)** | Contenuti Regione 1, polish, tutorial, closed beta | 8–12 sett | **G3 (MVP)**: closed beta + ricalibrazione stime |
| **M4** | Regione 2 — Cristalline (Atto II) | Contenuti, strumenti (isolamento, scanner S2, lampada L3), creature, N-11 | 8–10 sett | G4 |
| **M5** | Regione 3 — Falda (Atto III) | Acqua profonda, attrezzatura subacquea, pompe, creature, **Gate di verità prima** | 8–10 sett | G5 |
| **M6** | Regione 4 — Ecosistema (Atto IV) | Body horror, tessuto, stanze mutevoli, presenze | 10–12 sett | G6 |
| **M7** | Regione 5 + Finale (Atto V) | Strutture, anomalie, finale giocato, epilogo | 10–14 sett | G7 (content complete) |
| **M8** | Post-game, bilanciamento e polish | Post-game, bilanciamento globale, accessibilità completa, ottimizzazione, localizzazione | 10–14 sett | G8 |
| **M9** | Beta e rilascio | Open/closed beta, correzioni, store, QA su matrice | 6–8 sett | **Release** |

**Durata totale ipotetica**: ≈ 85–120 settimane (≈2 – 2,5 anni a 2–4 persone). **Altissima incertezza**: la stima ufficiale si produce dopo M3.

### 5.1 Parallelismo ammesso
- **Arte** può anticipare la regione successiva (concept/kit di riferimento) durante lo sviluppo della precedente.
- **Scrittura**: Writer's Bible e piano degli atti sempre in anticipo di 1 regione rispetto alla produzione (vincolato ai gate G-N1…G-N5).
- **Audio**: campionario e palette sonora per regione in anticipo.
- **Sistemi**: la logica si completa sulla Regione 1 e viene *estesa*, non riscritta.

---

## 6. Dipendenze tra sistemi

### 6.1 Catena critica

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

### 6.2 Tabella di dipendenze (per sistema)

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

### 6.3 Dipendenze di produzione
- **Gate narrativi** (G-N1…G-N5) → sblocco di contenuti per regione.
- **Kit di riferimento artistico** → sblocco della produzione di massa degli asset.
- **Spike** → sblocco dell'architettura.
- **Dispositivi di test** → tutte le misure.

---

## 7. Priorità

### 7.1 Priorità per sistema (coerente con GDD)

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

### 7.2 Regola di priorità del contenuto
Quando il tempo scarseggia, si taglia in questo ordine: **(1)** contenuto opzionale (misteri secondari, post-game) → **(2)** ricchezza di varianti (moduli, tile) → **(3)** numero di creature → **(4)** sistemi di profondità (commercio, Bacheca) → **mai** la qualità di atmosfera, luce, tensione e narrativa principale.

---

## 8. Rischi tecnici e di produzione

| ID | Rischio | Prob. | Impatto | Mitigazione | Rilevazione precoce |
|---|---|---|---|---|---|
| **R-01** | Volume dei contenuti incompatibile col team | Alta | Alto | Slice+MVP per misurare; piano di riduzione (§11); riuso asset; moduli | Velocità M3 |
| **R-02** | Indizi incoerenti per mancanza di verità approvata | Media | Alto | Compatibilità multipla; gate G-N3; Writer's Bible | Revisione narrativa a ogni regione |
| **R-03** | Il PCG rompe il ritmo narrativo | Media | Alto | Ancore autoriali; validazione dei beat; finestre ristrette | Simulatore di progressione |
| **R-04** | Illuminazione troppo costosa su Android | Media | Alto | Spike S2; tier; alternativa shadowcasting | M0 |
| **R-05** | Generazione/chunk in GDScript troppo lenta | Media | Alto | Worker threads; spalmatura; GDExtension se serve | S1/S3 |
| **R-06** | Controlli touch imprecisi (scavo/interazione) | Media | Alto | Aim assist; azione contestuale; playtest | S5, slice |
| **R-07** | Bilanciamento: grinding o scarsità | Media | Medio | Budget risorse; test di tempo; cursori | Playtest M3 |
| **R-08** | Scope creep verso gestionale/feature | Alta | Alto | Guardrail GDD §12; revisione di ogni proposta | Review settimanale |
| **R-09** | Softlock/percorsi non validi | Media | Alto | Validatore, simulazione, test su migliaia di seed, bot | CI continua |
| **R-10** | Leggibilità del pixel art scuro | Media | Alto | Asset Gym, calibrazione, test su device/luminosità | S9, slice |
| **R-11** | Salvataggi corrotti/incompatibilità tra versioni | Media | Alto | Scrittura atomica, backup, migrazioni, `gen_version` | S8, test kill |
| **R-12** | Policy store/contenuti espliciti | Bassa-Media | Alto | Filtro intensità, rating corretto, avviso, revisione policy | Prima della beta |
| **R-13** | Affaticamento dell'horror | Media | Medio | Varietà, budget di spavento, silenzio, direttore | Playtest lunghi |
| **R-14** | Memoria/termica variano per dispositivo | Media | Medio | Tier, soak test, profili adattivi | Matrice dispositivi |
| **R-15** | Produzione artistica troppo grande/incoerente | Alta | Alto | Kit di riferimento, pipeline, riuso, priorità | Costo per asset in M1/M3 |
| **R-16** | Mondi procedurali difficili da testare | Media | Medio | Test headless, seed golden, bot | CI |
| **R-17** | Perdita di orientamento (nessun navigatore) | Media | Alto | Landmark, mappa, Piste, marcatori, scanner | Test di orientamento |
| **R-18** | Non-determinismo cross-device/versione motore | Bassa-Media | Alto | RNG intero, `gen_version`, test golden, versione motore bloccata | S4 |

**Elenco completo con proprietari e stato**: `OPEN_QUESTIONS.md` §6.

---

## 9. Criteri di completamento generali

### 9.1 Definition of Done — feature
- Funziona su dispositivo di riferimento a frame rate target.
- Ha test automatico (dove applicabile) e **criteri di accettazione del GDD** soddisfatti.
- Ha impostazioni di accessibilità applicabili (riduzione, alternativa).
- È persistente se serve (salva/carica).
- Non introduce allocazioni per frame nei percorsi caldi (profiling).
- Ha documentazione breve nel registro (se è decisione di design).
- Rivisto da design e da un secondo sviluppatore.

### 9.2 Definition of Done — contenuto (regione)
- Tutti i beat M raggiungibili in 100 seed validati.
- Documenti/scene passano il test di compatibilità e di funzione del gore.
- Asset approvati secondo la checklist (`ART_DIRECTION.md` §12.4).
- Audio completo (ambienti, firme, cue).
- Playtest: ritmo (≥1 scoperta/10 min), tensione, orientamento, difficoltà.
- Bilanciamento verificato con 3 cursori di difficoltà.

### 9.3 Definition of Done — milestone
Tutti i criteri del gate; registro delle decisioni aggiornato; elenco difetti noti; stime ricalibrate.

### 9.4 Definition of Done — release
- Zero crash in soak test (≥4 h) su matrice; nessun softlock noto; tutti i seed del set di validazione passano.
- Completo accessibilità e localizzazione dichiarata.
- Classificazione/Policy compilati; privacy semplice (nessuna raccolta dati).
- 3 salvataggi di test (inizio/metà/fine) migrano.
- AAB < limite; tempo di avvio ≤6 s.

---

## 10. Test di qualità

### 10.1 Test automatici (continui)
Vedi `TECHNICAL_DESIGN.md` §20: RNG, plan, chunk, progressione, scavo, inventario, salvataggio, tempo, difficoltà, localizzazione, validazione di migliaia di seed.

### 10.2 Playtest strutturati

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

### 10.3 Test tecnici su dispositivo
- **Prestazioni**: frame time, hitch, memoria, batteria, temperatura su matrice (bassa, media, alta; Mali/Adreno; ≥2 rapporti di aspetto).
- **Soak**: 60 min con bot; zero crash, nessun leak >5%.
- **Salvataggio**: kill a casaccio (200 volte).
- **Ciclo di vita Android**: pausa/riprendi, chiamate, rotazione bloccata, low-memory.

### 10.4 Revisione di contenuto
Checklist narrativa (compatibilità, tipo di contraddizione, funzione del gore), art review (Asset Gym), audio review, accessibilità review.

---

## 11. Piano di riduzione dello scope (Piano B)

Se, dopo M3, la ricalibrazione indica che 5 regioni complete non sono realistiche con le risorse:

| Livello | Azione | Impatto sul concept |
|---|---|---|
| **1** | Ridurre i contenuti opzionali (misteri secondari, post-game esteso) | Minimo |
| **2** | Ridurre durata per regione (da 4–6 h a 3–4 h) con densità invariata | Durata ≈15–20 h |
| **3** | Fondere Regione 3 (Falda) e Regione 2 (Cristalline) in un'unica regione con identità composita | Meno variabilità; la narrativa resta |
| **4** | Rimandare la Regione 4 o 5 in un'espansione post-lancio con finale provvisorio | Rischio di finale incoerente; **sconsigliato** |

**Principio**: si riduce *l'ampiezza*, non la *qualità*; la durata (20–30 h) è un obiettivo **indicativo** [C-30], non un vincolo da raggiungere con riempitivi.

---

## 12. Gate decisionali

| Gate | Quando | Domande da rispondere | Decisione |
|---|---|---|---|
| **G0** | Fine M0 | Gli spike hanno chiuso i rischi tecnici? | Procedere/modificare architettura |
| **G1** | Fine M1 (Slice) | Qualità e prestazioni raggiungono i criteri? | Procedere/riprogettare/fermare |
| **G2** | Fine M2 | Sistemi completi per la Regione 1? | Procedere a contenuti |
| **G3** | Fine M3 (MVP) | Beta positiva? Stime ricalibrate? | Confermare scope o attivare Piano B |
| **G4–G7** | Fine di ogni regione | Qualità costante? Costo per regione sostenibile? | Procedere/aggiustare |
| **G8** | Fine M8 | Bilanciamento, accessibilità e prestazioni a posto? | Beta finale |
| **G-N1..N5** | Vedi `NARRATIVE_DESIGN.md` §3.4 | Decisioni narrative approvate | Sblocca scrittura |

---

## 13. Cadenza di produzione dei contenuti

**Per ogni regione** (ciclo di ≈8–12 settimane):
1. **Settimana 0**: Writer's Bible della regione, livelli R coperti, beat, slot documento, landmark, set piece; kit di riferimento artistico.
2. **Settimane 1–3**: moduli autoriali, tileset, creature (silhouette → animazioni), audio (ambiente + firme).
3. **Settimane 4–6**: integrazione nel plan, documenti, scene, eventi, test di raggiungibilità.
4. **Settimane 7–8**: bilanciamento, playtest, accessibilità, polish.
5. **Chiusura**: gate della regione.

**Regola**: nessuna regione inizia prima che la precedente abbia superato il suo gate, salvo concept/art/Writer's Bible.

---

## 14. Prossimi passi concreti (prime 4 settimane)

1. Approvare/rifiutare le **proposte [P-nn]** critiche (`OPEN_QUESTIONS.md` §2): P-01, P-03, P-04, P-11, P-12, P-13.
2. Definire **dispositivo di riferimento** e **risorse di team** (Q-01, Q-13).
3. Avviare **M0**: repo + CI + spike S1–S9.
4. Scrivere **Writer's Bible v0** (tono, formati, regole di compatibilità) e passare **G-N1**.
5. Preparare l'**Asset Gym** e il kit di riferimento artistico.
6. Pianificare la **vertical slice** come da §3 con date derivate dagli spike.
