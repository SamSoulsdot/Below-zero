# BELOW ZERO — Registro delle decisioni e delle questioni aperte

> **Fonte unica delle decisioni.** Versione 0.2.13 — baseline di pre-produzione (documentale v0.2.4) con consolidamento di M0, stato di M1, implementazione parziale di M2 e build Android di debug, aggiornata il **2026-12-15**.
> Gli altri documenti (`GDD.md`, `NARRATIVE_DESIGN.md`, `TECHNICAL_DESIGN.md`, `ART_DIRECTION.md`, `DEVELOPMENT_ROADMAP.md`) **citano gli ID** e non ridefiniscono le decisioni. In caso di conflitto prevale questo file.

## Convenzioni

| Tag | Significato |
|---|---|
| **C-nn** | Decisione **confermata** dal proprietario / concept |
| **P-nn** | Proposta progettuale, ora **con stato di valutazione** (§2). L'ID resta stabile; nei documenti il tag `[P-nn]` indica «scelta di progetto tracciata nel registro», con stato in §2 |
| **I-nn** | Ipotesi di lavoro (non requisito) |
| **B-nn** | Parametro da bilanciare (provvisorio) |
| **N-nn** | Slot narrativo **non definito** |
| **T-nn** | Verifica tecnica |
| **R-nn / D-nn** | Rischio / dipendenza |
| **Q-nn** | Domanda aperta |
| **CX-nn** | Contraddizione individuata |

**Stati delle proposte**: `Approvato` · `Approvato con modifiche` · `Respinto` · `Rinviato a verifica tecnica` · `Richiede decisione del proprietario`.
**Autorità**: il proprietario ha autorità sulle decisioni creative fondamentali. Le approvazioni di questo ciclo sono state prese dal responsabile tecnico (Claude Code) nell'ambito della delega operativa [C-36]; la colonna **Ratifica** indica dove la conferma del proprietario è già data, richiesta o consigliata. **P-26, P-33 e P-37 sono state ratificate dal proprietario il 2026-12-13.** Un'approvazione tecnica **non** è una verifica: nessun rischio tecnico è considerato risolto finché non è testato (§6).

## 0. Cruscotto (cosa è ancora aperto)

**Decisioni che spettano al proprietario (non bloccano il lavoro corrente)**

| Voce | Cosa serve | Quando serve |
|---|---|---|
| **Q-21** | **Approvata (2026-12-13)**: tre categorie di asset (originali artistici, originali procedurali, placeholder); qualità finale valutata nel contesto del gioco. Resta da approvare il kit di riferimento in scena (D-05) | Prima di produrre arte in serie |
| **Q-22 / D-09** | **Decisione provvisoria registrata**: minimo di riferimento 3 GB di RAM, target principale fascia media, test obbligatori su hardware fisico reale. **Il dispositivo fisico primario non è identificato** e la scelta va confermata esplicitamente; serve anche la disponibilità a eseguire build di test e restituire i log | Prima di M0 (spike su device) |
| **Q-23 / D-10** | **Aperta, rinviata**: account Google Play, keystore e firma, modalità di distribuzione, visibilità del repository, custodia e gestione della Writer's Bible; regole per push/PR (C-38 resta valida) | Quando la fase di sviluppo lo renderà necessario |
| **Q-24** | **Aperta (prototipo M2)**: la luce «diretta» che fa ritirare la creatura (P-22/P-41) è oggi un cono verso cui guarda il giocatore, mentre la lampada disegnata è circolare. Serve decidere se la lampada diventa direzionale (resa e regola coincidono) o se la regola diventa radiale (la creatura sarebbe quasi innocua, vedi roadmap §5.5) | Prima di G2 |
| **Q-25** | **Aperta (prototipo M2)**: P-35 prevede la resa al 25% scavando un giacimento intatto, ma con la priorità «giacimento > roccia» (GDD §5.3) nessun comando la raggiunge: il giacimento si estrae e poi la roccia sterile si scava. Serve decidere come il giocatore sceglie di scavare un giacimento senza estrarlo (pressione breve, strumento, o la regola resta solo per effetti ambientali) | Prima di G2 |
| **Q-26** | **Aperta (predisposizione build Android di test)**: identificativo del pacchetto, nome/versione mostrati e chiave di firma delle build di test sono **provvisori** (`com.belowzero.game.debug`, versione `0.2.8-m2-parziale`, chiave di debug effimera creata dalla CI). L'identificativo definitivo (immutabile dopo la pubblicazione), l'icona e la firma di release restano al proprietario (Q-23) | Prima di qualsiasi distribuzione |
| **Q-02, Q-03** | Nome/identità del protagonista; nomi di miniera e spedizione (oggi solo segnaposto) | Gate G-N1 |
| **Q-05, Q-07** | Conferma commerciale: lingue di lancio, modello premium | Prima della beta |
| **Q-06** | Direzione musicale (pipeline procedurale vs commissione esterna) | Prima di M3 |
| **Q-08, Q-09, Q-10** | Controparte del commercio; mutazioni narrative del protagonista; varianti dell'epilogo | G-N2 / G-N5 / G-N5 |
| **P-13, P-17, P-27** | Ratifica consigliata (non bloccante): stazioni di calata, framing del commercio, gore esplicito | Non bloccante |
| **N-01…N-15** | Tutti gli slot narrativi | Ai gate G-N2…G-N5 |

**Verifiche tecniche da eseguire**: T-01…T-17 (§6) — **nessuna completata**; T-16 verificata in parte in M0 (S0 «Parziale», `docs/spikes/S0-ambiente.md`).
**Rischi aperti principali**: R-01, R-04, R-05, R-19, R-20, R-22 (§7).

---

## 1. Decisioni già confermate [C]

Provengono dal concept originale; **non vanno rinegoziate** senza decisione esplicita.

| ID | Decisione | Fonte |
|---|---|---|
| **C-01** | Android, orientamento **portrait**, **single-player, completamente offline** | Concept §1 |
| **C-02** | **Godot 4**, **GDScript** | §1 |
| **C-03** | Visuale **2D top-down leggermente inclinata**; **pixel art indie dettagliata, scura, cinematografica** | §1 |
| **C-04** | **Gerarchia di priorità**: (1) narrativa e mistero; (2) esplorazione e atmosfera horror; (3) scavo e sopravvivenza; (4) base, risorse, tecnologia | §1 |
| **C-05** | **Non è un gestionale minerario**; niente meccaniche gestionali complesse | §1 |
| **C-06** | Premessa: tecnico di attrezzature minerarie/scientifiche, spedizione isolata, obiettivo iniziale: ripristinare le comunicazioni e capire; il problema è più profondo | §2 |
| **C-07** | Narrazione ambientale e investigativa; informazioni frammentarie e contraddittorie; il giocatore può dubitare; **storia semi-aperta** (eventi principali prestabiliti, libertà nell'ordine); pochi dialoghi, nessuna lunga cutscene; **finale principale + esplorazione libera/contenuti secondari** | §2 |
| **C-08** | **Non definire** la natura dell'anomalia, del segnale o dell'evento iniziale senza approvazione | §2 |
| **C-09** | Horror = **body horror estremo** + **horror psicologico**; minacce «scelta C»: prima biologiche, poi dubbio sulla natura di ciò che si osserva; non rivelare troppo presto | §3 |
| **C-10** | Il gore **non è decorativo**: ogni manifestazione ha funzione (atmosfera, mistero, comprensione) | §3 |
| **C-11** | Miniera estesa, rete di caverne interconnesse (non livelli indipendenti); **5 regioni** in continuità con transizioni ibride; ogni regione con identità visiva, geometrica, sonora, ambientale, ludica | §4 |
| **C-12** | **Generazione ibrida deterministica da seed** (geometria organica + moduli a mano + composizione contestuale + distribuzione geologica + POI + eventi controllati); validazione di raggiungibilità/percorsi alternativi/softlock; **delta del giocatore separati**; caricamento per chunk; mondo persistente; ambienti non vuoti ma non tutte le camere premiano | §4 |
| **C-13** | **Scavo** (gallerie) e **estrazione** (depositi) sono sistemi **distinti**; depositi limitati e persistentemente esauriti; feedback progressivo; no grinding | §5 |
| **C-14** | Base = hub funzionale modulare e progressivo: fornace, banco di lavoro, laboratorio, deposito; produzione semplice; nessuna manutenzione obbligatoria | §6 |
| **C-15** | Progressione ibrida (materiali lavorati, campioni, reperti, scoperte); **niente XP/punti ricerca generici**; tecnologia per superare ostacoli con percorsi alternativi; commercio secondario limitato; niente personale/catene produttive/economie | §6 |
| **C-16** | **Tre parametri**: Salute, Energia (lampada e dispositivi), Capienza zaino; **niente fame/sete** | §7 |
| **C-17** | Pericoli: crolli, gas tossici, acqua/allagamenti, creature, fenomeni anomali; **leggibili e prevenibili** | §7 |
| **C-18** | **Morte**: ritorno alla base; zaino nel luogo della morte con contenuto intatto; punto segnato in mappa; morti successive = nuovi zaini senza cancellare i precedenti; conseguenze ambientali possibili ma **non** recupero impossibile | §7 |
| **C-19** | Combattimento **prevalentemente difensivo** (razzi, trappole, dispositivi elettrici, piccone); scontri **evitabili**; creature riconoscibili; ambiente utilizzabile; no combattimento continuo; creature al servizio di mistero/horror | §7 |
| **C-20** | **Inventario a peso**: materiali raggruppati, strumenti/consumabili distinti, reperti protetti dall'eliminazione accidentale, strumenti equipaggiati distinti, peso visibile; **sovraccarico fino a 125%** con rallentamento; oltre 125% non si raccoglie | §8 |
| **C-21** | Equipaggiamento personalizzabile alla base; **barra rapida configurabile prima della spedizione** | §8 |
| **C-22** | Controlli mobile: joystick virtuale a sinistra, azioni a destra, 360°, accelerazione/decelerazione fluide, diagonale normalizzata, camminata/corsa con pulsante dedicato | §8 |
| **C-23** | **Interazione contestuale** con un pulsante principale (scavare, estrarre, analizzare, raccogliere, attivare, aprire); **interazioni importanti esplicite** | §8 |
| **C-24** | Animazioni a **otto direzioni**; camera top-down dinamica, fluida, con lieve anticipo | §8 |
| **C-25** | **Mappa** automatica, **marcatori personali**, **scanner geologico** (cavità/anomalie non raggiunte), riferimenti ambientali, **nessun navigatore**; **multilivello** con livelli sovrapposti, quote, collegamenti verticali, livello attivo più leggibile, adiacenti attenuati, zoom/pan touch | §9 |
| **C-26** | **Attraversamento verticale ibrido**: rampe automatiche, scale e passaggi interagibili, corde e dispositivi, ascensori/piattaforme permanenti, alcuni passaggi unidirezionali **senza softlock** | §9 |
| **C-27** | Illuminazione: lampada ambrata, cristalli ciano/turchese, bioluminescenza, macchinari, anomalie; ombre profonde; leggibilità | §10 |
| **C-28** | **Asset originali modulari**; palette e cluster coerenti; animazioni verificate; asset testati in scena reale; **niente immagini AI come texture finali**; effetti compatibili Android | §10 |
| **C-29** | Audio: tema musicale centrale con variazioni regionali; **musica non continua**; silenzi e ambienti; audio come informazione di gameplay; **controlli separati musica/effetti/ambiente**; indicatori visivi per segnali sonori importanti | §10 |
| **C-30** | Durata **indicativa 20–30 ore, da validare con test**; stime per regione: 3–5 / 4–6 / 4–6 / 4–6 / 5–7 h; campagna semi-aperta con finale e post-game | §11 |
| **C-31** | **Tempo interno**: avanza in esplorazione/scavo/estrazione/combattimento; si ferma in inventario/mappa/menu/base/ricerca; nessun evento a app chiusa | §11 |
| **C-32** | **Salvataggio locale ibrido** (automatico + console nella base); persistenza di inventario, materiali, gallerie, depositi esauriti, posizione, strutture, creature/eventi persistenti, progressione, zaini lasciati | §12 |
| **C-33** | Difficoltà equilibrata di default; opzioni **modificabili durante la partita**: pericolosità creature, quantità risorse, danni, consumo energia, conseguenze ambientali | §12 |
| **C-34** | **Accessibilità modulare**: controlli, HUD, leggibilità, luci/effetti, riduzione tremolio/vibrazioni/particelle, volume separato, indicatori visivi per segnali sonori | §12 |
| **C-35** | Regole di lavoro: documenti coerenti e sincronizzati; **non** scrivere codice né creare un progetto Godot in questa fase; non banalizzare il mistero; distinguere confermato/proposta/ipotesi | §13–14 |
| **C-36** | **Claude Code è l'unico operatore del progetto** (progettazione tecnica, programmazione, architettura, test, documentazione, QA, integrazione, milestone). Il proprietario approva decisioni creative fondamentali, definisce preferenze non deducibili, approva cambi di direzione e operazioni remote sul repository | Proprietario, ciclo 2 (Q-01) |
| **C-37** | **Orchestrazione dei modelli**: modello principale Opus (effort high) per direzione, architettura e decisioni; Sonnet (effort medium) per implementazione di sistemi già specificati; Haiku (effort low) per controlli semplici; strumenti automatici per i controlli deterministici. Subagent solo con vantaggio concreto. Configurazione in `CLAUDE.md` e `.claude/` | Proprietario, ciclo 2 |
| **C-38** | **Regole del repository**: lavoro solo sul branch corrente; commit locali ammessi; **nessun push, pull request o modifica di impostazioni remote senza approvazione esplicita**; nessun progetto Godot e nessun codice di gioco finché non si avvia la fase tecnica approvata | Proprietario, ciclo 2 |

---

## 2. Proposte progettuali [P] — esito della revisione

Revisione individuale di P-01…P-43, aggiornamento **2026-12-13**. Colonne: stato · decisione (con modifiche) · motivazione · impatto e dipendenze · verifica richiesta · ratifica del proprietario.
**Esito**: Approvato 14 · Approvato con modifiche 26 · Rinviato a verifica tecnica 3 · Richiede decisione del proprietario 0 (P-26, P-33 e P-37 ratificate dal proprietario il 2026-12-13) · Respinto 0 *in blocco*. Sono stati però **respinti singoli elementi**: (a) la larghezza logica fissa di 270 px (P-01), (b) il «respiro automatico» di risalita con Energia 0 (P-21, già in GDD §5.7), (c) l'uso di Aseprite/GUI come strumento di riferimento per l'operatore AI (P-40), (d) l'uso di immagini AI anche come moodboard versionata (Q-15).

| ID | Stato | Decisione | Motivazione | Impatto / dipendenze | Verifica | Ratifica |
|---|---|---|---|---|---|---|
| **P-01** | Approvato con modifiche | Mondo in SubViewport a bassa risoluzione con **scala intera `k`**; UI nativa in dp. **Modifica**: larghezza logica **derivata** (`W_log = floor(W_fisica / k)`, `k` scelto per avere `W_log` in 240–320; altezza `floor(H/k)` con tetto, eccedenza come bordo/estensione di sfondo) invece di 270 fisso | Pixel art nitida e costo GPU minimo senza imporre un formato schermo; gestisce 720/1080/1440 px di larghezza | TECH §3.1, §3.6; ART §2; D: P-02, P-39 | T-06 (S6+S9) prima di G0 | No |
| **P-02** | Rinviato a verifica tecnica | Tile 16×16, protagonista 24×32 come **baseline di prototipo**; si congela a G0 dopo S9 | Cambiare dopo la produzione di asset è costoso; serve una prova su schermo reale | ART §2; D: P-01 | T-06/S9 (Asset Gym) | No |
| **P-03** | Approvato con modifiche | Livelli = piani 2D in uno **spazio di coordinate comune (x, y, z)**. I connettori verticali hanno **la stessa (x, y)** sui due livelli (garantito dal plan e testato). Un solo livello renderizzato; i **dati** (non le viste) dei chunk del livello adiacente attorno a un connettore sono precaricati per transizioni ≤0,6 s senza hitch. Mappa multilivello nelle stesse coordinate | Preserva la continuità fisica (un pozzo è sopra/sotto se stesso) con memoria limitata | TECH §6.3, §7.6; GDD §4.1, §5.16; D: P-04, P-05 | T-01, T-05; test automatico di allineamento connettori | No |
| **P-04** | Approvato *(indirizzo del proprietario)* | World Plan da seed, validato e congelato nel salvataggio; ancore autoriali per beat e aree memorabili | Controllo narrativo + determinismo; piano piccolo e salvabile | TECH §6; NARR §10. **Conseguenza**: contenuti aggiunti dopo il rilascio non entrano in campagne esistenti salvo «slot riservati» nel plan (Q-19) | T-15 (costo del validatore) | Già dato |
| **P-05** | Approvato con modifiche | Architettura approvata: dati (`ChunkData`) separati dalla vista, generazione fuori dal frame principale. **Modifica**: deve funzionare anche **single-thread a tempo spalmato**; il worker thread è ottimizzazione, non requisito. 32×32, finestra 3×3, LRU sono **valori provvisori** | Riduce il rischio di thread safety e di prestazioni non note | TECH §7; R-05 | T-01, T-04, T-11 | No |
| **P-06** | Approvato | RNG a hash intero; decisioni strutturali solo con interi; contenuto di chunk indipendente dall'ordine; golden test | Determinismo cross-device non garantito da RNG/rumore floating del motore | TECH §6.2. Se S4 fallisce: aritmetica a punto fisso rigorosa, non cambia la decisione | T-03 (S4) | No |
| **P-07** | Approvato | Collisioni su griglia custom; `Area2D` solo per trigger rari | Scavo dinamico e testabilità headless | TECH §9.5. Prop/strutture marcano le celle solide | Prototipo M1 | No |
| **P-08** | Rinviato a verifica tecnica | `TileMapLayer` per chunk è la **baseline di prototipo**; alternativa B (renderer custom con `_draw`) pronta | Costo di `set_cell` su Android non misurato | TECH §7.4 | T-01 (S1) | No |
| **P-09** | Rinviato a verifica tecnica | Principi approvati (una sola luce con ombra, quantizzazione + dither, tier di qualità). Meccanismo A (Light2D con ombre) vs B (LOS su griglia + maschera) deciso da S2 | Costo Light2D non misurato; B è comunque necessaria per P-10 | TECH §10; ART §5; D: P-10, P-29 | T-02 (S2) | No |
| **P-10** | Approvato | Celle esplorate via LOS su griglia; la mappa **memorizza ciò che il giocatore ha visto** (categorie a 2 bit); collegamenti verticali, stazioni e zaini sempre accurati | Rende osservabili le stanze mutevoli senza sistemi aggiuntivi | TECH §11; D: P-24 | Test automatico di snapshot | No |
| **P-11** | Approvato *(indirizzo del proprietario)* | Gli strumenti equipaggiati restano al protagonista alla morte; nello zaino: materiali, consumabili, campioni, reperti, barra rapida | Evita blocchi di progressione; il costo della morte è il recupero | GDD §5.8; TECH §14 | Test automatico | Già dato |
| **P-12** | Approvato *(indirizzo del proprietario)* | Oggetti chiave fuori zaino (peso 0, non perdibili); conoscenza registrata nell'Archivio alla scoperta; reperti/campioni fisici recuperabili (necessari per le analisi) | Nessun softlock narrativo | GDD §5.19; TECH §14 | Test automatico | Già dato |
| **P-13** | Approvato con modifiche *(indirizzo del proprietario)* | Stazioni fisiche di calata, nessun teletrasporto libero. **Precisazione**: la **rete di calata** è un albero radicato nella base; ≈10–14 stazioni nel plan, zone sicure (nessun pericolo/creatura), attivate per riparazione/narrativa; asse principale + stazioni satellite collegate. Nessun consumabile di ritorno rapido in baseline | Dà geografia e punti di riferimento senza backtracking eccessivo | GDD §5.16; TECH §6.3; D: P-03, P-30 | Playtest backtracking in M2/M3 | Consigliata |
| **P-14** | Approvato | Luce di emergenza (~2 celle) a Energia 0; non respinge creature fotosensibili | Evita softlock e frustrazione preservando la paura | GDD §5.6–5.7 | Playtest | No |
| **P-15** | Approvato | Recupero lento fino al 40% fuori pericolo; oltre solo kit/stazioni/base. Valori in B-08 | Tensione senza attrito | GDD §5.8 | Bilanciamento | No |
| **P-16** | Approvato | Lavorazioni istantanee in base, nessun timer; fornace consuma carbone | Coerente con tempo fermo (C-31) e anti-gestionale (C-05) | GDD §5.17 | — | No |
| **P-17** | Approvato con modifiche | Scambio a baratto con scorte limitate rifornite da traguardi narrativi; **priorità F, sistema opzionale** (mai sul percorso critico, tagliabile). Il *chi/cosa* commercia resta N-15 | C-15 prevede commercio secondario; resta minimo | GDD §5.20; D: Q-08 | — | Consigliata (framing) |
| **P-18** | Approvato | La difficoltà agisce solo a runtime. Il validatore verifica il budget risorse anche al moltiplicatore minimo | Preserva determinismo (CX-03) | GDD §5.23; TECH §6 | Test: hash mondo invariato | No |
| **P-19** | Approvato con modifiche | Classi di interazione standard/importante. **Modifica**: alternativa accessibile al hold (tap + conferma) | Evita azioni involontarie senza escludere chi non può tenere premuto | GDD §5.3, §5.24 | Test controlli | No |
| **P-20** | Approvato con modifiche | Modelli di pericolo approvati (crolli solo in geologia fragile + puntelli; gas come zone con ventilazione; acqua come volumi con allagamenti scriptati reversibili). **Introduzione graduale**: crolli (slice) → gas (MVP) → acqua (Regione 3). Esplosione gas+razzi **fuori baseline** (I-02) | Leggibilità e costo tecnico contenuto | GDD §5.10; TECH §9 | Prototipi in M1/M3 | No |
| **P-21** | Approvato con modifiche | Attrezzatura subacquea consuma Energia (nessun quarto parametro). **Modifiche**: soglia minima di Energia per immergersi (≥25%), avvisi a 30/15/5%, **sacche d'aria** nei passaggi sommersi garantite dal plan (la sommersione continua massima è validata contro il budget di Energia), annegamento graduale e telegrafato a 0. **Rimosso** il «respiro automatico» di risalita | Rispetta C-16 e «pericoli leggibili» senza meccanismi di salvataggio magici | GDD §5.7, §5.10; TECH §6.5 | Test + playtest in Regione 3 | No |
| **P-22** | Approvato con modifiche | Il rumore (corsa, scavo, razzi) attira creature. **Modifica**: indicatore di rumore discreto (diegetico/opzionale) | Informazione leggibile (pilastro 5) | GDD §5.1, §5.11 | Playtest creature | No |
| **P-23** | Approvato con modifiche | Direttore di tensione leggero, regole + cooldown. **Modifiche**: versione minima nella slice; HUD critico mai alterato; micro-interferenze solo su elementi non critici e disattivabili | Ritmo horror senza imprevedibilità ingiusta | GDD §5.12; TECH §13.2 | Playtest di tensione | No |
| **P-24** | Approvato con modifiche | Stanze mutevoli = **stati alternativi di moduli autoriali** (max 2 stati, mai geometria procedurale libera), transizioni fuori vista, **validazione per ogni stato**; non nella slice né nell'MVP; primo uso in M6 (Regione 4, 1 esempio) | Soddisfa C-09 con costo controllato | TECH §6.7; D: P-10, P-30 | Test di raggiungibilità per stato | No |
| **P-25** | Approvato con modifiche | **Archivio** (M). **Bacheca delle ipotesi**: opzionale, priorità F, non valutativa, nessun effetto sul finale finché Q-10 è aperta | Sostiene il dubbio del giocatore; taglio possibile | GDD §5.19; NARR §5.8 | Playtest di dubbio | No |
| **P-26** | Approvato con modifiche *(ratificato dal proprietario, 2026-12-13)* | **Decisione del proprietario** (questionario interattivo del 2026-12-13; le lettere si riferiscono solo a quel questionario): (1) **comunicazioni a due vie con una sorgente anonima sono consentite fin dall'inizio** (opzione D); la **natura della sorgente deve restare ambigua**; (2) **nessun NPC vivo o dialogante è previsto, nemmeno dopo G-N3** (opzione C): la decisione potrà essere **riaperta** in futuro ma **non costituisce contenuto pianificato**. **Chiarimenti del responsabile tecnico (non decisioni del proprietario)**: la natura della sorgente resta **non definita e non rivelata** (nessun testo la attribuisce, neppure indirettamente, a una categoria; l'eventuale verità interna spetta al proprietario ai gate); la sorgente anonima **non è un NPC**; il canale **non risolve DQ-2** (B0.2: l'esito non è ottenere risposta) e **non anticipa N-11** (G-N2); N-02, N-04, N-11, N-13, N-15 restano non definiti. Restano ammesse voci mediate (radio, terminali, registrazioni testuali, messaggi) e figure ambigue non dialoganti; il vincolo non decide N-04 | Pochi dialoghi (C-07); evita di definire il destino degli altri membri e l'identità dell'interlocutore; coerente con C-08 | NARR §5.1; DQ-2, B0.2; N-04, N-11 (G-N2), N-13, N-15; Q-08; P-17; R-01 | **Proposta tecnica del responsabile, non approvata come requisito**: interfaccia di scambio messaggi a risposte predefinite, da specificare nel GDD prima di M3 (compito di design; costo stimato in R-01); i testi superano il test di compatibilità (NARR §2.3) | **Ratificata** (proprietario, 2026-12-13) |
| **P-27** | Approvato con modifiche | Schermata iniziale di avviso contenuti + scelta dell'intensità (Esplicito / Attenuato), default Esplicito dopo conferma. Versione attenuata solo per asset L4/L5 (silhouette/riduzione dettagli) | Responsabile e compatibile con C-09/C-10 | GDD §5.24; NARR §7; ART §7.4; D: Q-14 | Verifica requisiti distribuzione (T-14) | Consigliata |
| **P-28** | Approvato con modifiche | 3 slot, autosave, console con checkpoint, backup rotante. **Modifica**: salvataggi alpha/beta **non garantiti compatibili**; atomicità da verificare su Android | Procedura corretta ma non provata | TECH §16; D: Q-19 | T-08 (S8) | No |
| **P-29** | Approvato con modifiche | Renderer **Compatibility** come baseline di sviluppo; benchmark del renderer Mobile in S2; cambio solo con vantaggio misurato | Massima compatibilità; decisione reversibile in fase iniziale | TECH §18 | T-02 | No |
| **P-30** | Approvato | Regole di antecedente, permanenti, alternative, ritorno; validatore + simulazione di progressione in CI | Impedisce softlock (C-26) | GDD §4.4; TECH §6.5 | T-15 | No |
| **P-31** | Approvato con modifiche | Solo specchiatura orizzontale. **Modifica**: flag `no_mirror` per prop con testo o asimmetrie narrative | Evita testi speculari e indizi alterati | TECH §5.3 | — | No |
| **P-32** | Approvato con modifiche | Categorie, protezioni e regole del 125% approvate; **valori numerici in B-01** | La struttura è decisa, i numeri no | GDD §5.13, §7 | Playtest | No |
| **P-33** | Approvato con modifiche *(ratificato dal proprietario, 2026-12-13)* | **Decisione del proprietario** (questionario interattivo del 2026-12-13): (1) **post-game esplorativo, senza seconda campagna**; (2) **il mondo riflette l'esito del finale attraverso conseguenze ambientali e narrative** (il *come* resta N-10, non definito); (3) **contenuto secondario e primo elemento sacrificabile** in caso di problemi produttivi; (4) **può riprendere alcuni elementi dell'Atto I, senza renderli obbligatori** (quali elementi: non definito). **Struttura già presente nella proposta e nel registro (non nuova decisione)**: ritorno al mondo in esplorazione libera, Archivio completo, nessuna meccanica nuova, nessun New Game+ (Q-11) | Compatibile con C-07 e C-30 senza fissare la verità | NARR §11.2; N-09, N-10 (dopo G-N5); P-37; Q-10, Q-11; roadmap M8 e Piano B livello 1 | **Da specificare (responsabile tecnico)**: stato «campagna conclusa» nel salvataggio, prima di M7/M8 | **Ratificata** (proprietario, 2026-12-13) |
| **P-34** | Approvato con modifiche | Tutti i testi per chiave; **italiano** lingua primaria di scrittura, **inglese** localizzazione prevista (Q-05); +30% di spazio UI; font con accenti | Predisposizione economica e coerente con Q-05 | TECH §5.4 | Test chiavi | No |
| **P-35** | Approvato con modifiche | Bersaglio dello scavo e resa al 25% su depositi intatti. **Modifica**: il deposito è sempre evidenziato **prima** dello scavo | Evita penalità non leggibili | GDD §5.4–5.5; TECH §9.1 | Playtest | No |
| **P-36** | Approvato | Nessuno scavo verticale libero; connettori solo da plan | Semplicità e validabilità | GDD §5.4 | — | No |
| **P-37** | Approvato con modifiche *(ratificato dal proprietario, 2026-12-13)* | **Decisione del proprietario** (questionario interattivo del 2026-12-13): (1) **atti e regioni corrispondono solo come riferimento organizzativo, non come vincolo narrativo**; (2) **finale articolato in Soglia → Discesa → Climax non combattivo → Esito → Epilogo** (l'esito N-09 resta non definito); (3) **varianti dell'epilogo (I-04) mantenute come ipotesi da valutare a G-N5**; (4) **B1.3 resta multi-compatibile e riscrivibile dopo la closed beta; G-N2 non viene anticipato prima di G3**. **Accettate le quattro modifiche proposte dal responsabile tecnico**, nella formulazione attuale: DQ-6 «messa in dubbio o riformulata nell'Atto V (N-05)»; obiettivo dell'Atto III «scendere, seguendo le tracce lasciate»; B3.3 «tracce umane» con l'età in compatibilità multipla; bestiario §6.2 fasi 4–5 con indicazioni di lavoro non canoniche (la marcatura formale [I-03] è del responsabile tecnico); B4.3 allineato a DQ-6 («messa in discussione», correzione documentale del 2026-12-13) | Il finale è una scelta creativa fondamentale; la struttura ancora i beat al World Plan (R-03) senza assegnare slot | NARR §3, §11; N-09 (G-N5), N-11 (G-N2); Q-10; P-26; P-33; C-07, C-11 | Atto I scritto prima di N-11: possibile riscrittura di B1.3 dopo la closed beta | **Ratificata** (proprietario, 2026-12-13) |
| **P-38** | Approvato con modifiche | I budget di contenuto sono **provvisori** (B-14); ricalibrazione obbligatoria a G3 sul costo reale | Con operatore singolo il volume è il rischio principale (R-01) | GDD §10; ROADMAP §2 e §14 | Misure su M3 | No |
| **P-39** | Approvato con modifiche | Semantica del colore, viola-bianco riservato, calibrazione luminosità: approvati. Esadecimali **provvisori** | Leggibilità e daltonismo | ART §3, §11 | S9, T-06 | No |
| **P-40** | Approvato con modifiche | Pipeline per operatore AI: **sorgenti testuali/script (pixel-map + palette indicizzata) → PNG/atlas → Godot**; Aseprite solo se il proprietario fornisce/approva asset sorgente. Gli asset prodotti così rientrano nella categoria «originali generati proceduralmente» di Q-21 e **non sono arte finale per il solo fatto di essere generati**: la qualità si valuta in scena (kit di riferimento S9; protagonista, creature, ambienti, animazioni, illuminazione). I placeholder restano marcati come tali. Test: **runner interno in GDScript** (decisione del proprietario, 2026-12-13; GUT e gdUnit4 non raggiungibili), con CI headless da definire dopo l'approvazione del push. Git LFS solo se servono binari grandi | L'operatore non usa GUI di disegno; verificabile e versionabile. Condizione sciolta il 2026-12-13: **Q-21 approvata dal proprietario** | ART §12; TECH §20; Q-21 | Prova su kit di riferimento (S9) e valutazione in scena | Q-21 approvata (dipendenza risolta) |
| **P-41** | Approvato | Contratto di leggibilità delle creature (silhouette, firma sonora, telegraph ≥0,5 s) e nessuno scontro obbligatorio; set piece sempre con via di evasione | Pilastro 5; C-19 | GDD §5.11; NARR §6.3 | Validatore: annotazione «evasione» | No |
| **P-42** | Approvato con modifiche | Piste: indizi testuali con area sfumata, **≤8 attive**, nessun waypoint, compaiono solo dopo documenti letti; non sono un registro missioni | Orientamento senza navigatore | GDD §5.15; TECH §11.5 | Test di orientamento | No |
| **P-43** | Approvato | `GameClock` unico fermo in base/menu/mappa/inventario/laboratorio | Applica C-31 | GDD §5.21; TECH §4.5 | Test automatico | No |

Data di aggiornamento di tutte le voci: **2026-12-13**.

---

## 3. Ipotesi di lavoro [I]

| ID | Ipotesi | Stato | Note |
|---|---|---|---|
| **I-01** | Famiglie interpretative H-BIO/H-ART/H-PERC/H-ALT come bussola di scrittura | Da verificare | Strumento privato di scrittura, non canone; si valida con la Writer's Bible v0 |
| **I-02** | Gas infiammabile + razzi = esplosione | Da verificare | Fuori baseline, priorità O |
| **I-03** | Bestiario di lavoro (nomi provvisori) | Da verificare | Non canone |
| **I-04** | Varianti dell'epilogo da completezza delle scoperte | Da verificare | Dipende da Q-10; fuori baseline |
| **I-05** | Durate per un team di 2–4 persone | **Superato** | Sostituita da I-06 |
| **I-06** | Stime in **sessioni di lavoro** di un operatore AI singolo con supervisione (roadmap §2) | Da verificare | Ricalibrare dopo M1 e M2 |

---

## 4. Parametri ancora da bilanciare [B]

Tutti i valori sono **provvisori fino ai playtest** (nessuno è una decisione). Sono *runtime* (configurabili), mai nella generazione. Stato «Da verificare» = dipende da misure sul prodotto (dopo MVP) e non solo da taratura. Aggiornamento: 2026-12-13.

| ID | Parametro | Valore iniziale | Come si bilancia | Stato |
|---|---|---|---|---|
| **B-01** | Capienza zaino (base/max); pesi; slot barra rapida (4–6); max marcatori | 25 kg / ≈45 kg; vedi GDD §7 | Playtest su spedizioni tipiche | Da bilanciare |
| **B-02** | Penalità di sovraccarico | ×0,65 velocità a 125% | Test di fuga | Da bilanciare |
| **B-03** | Velocità e accelerazione | 3,0 / 5,0 celle/s; acc. 0,12 s; dec. 0,10 s | Test di controllo | Da bilanciare |
| **B-04** | Salute e danni; durata invulnerabilità | 100; 0,8 s | Test di morte | Da bilanciare |
| **B-05** | Energia: capacità, consumo lampada, scanner, trivella, bobina, subacquea; soglia d'ingresso in immersione (25%) e margine del tratto sommerso (60% dell'Energia alla soglia, TECH §6.5) | 600; 0,4 u/s; 15 u; 2 u/s; 25 u; 1 u/s; 25%; 60% | Durata di spedizione 15–30 min | Da bilanciare |
| **B-06** | Tempi di scavo per durezza e potenza strumenti | 0,35/0,8/1,6/3,2/5,0 s; potenza 1,0/1,6/2,5 | Ritmo e tempo | Da bilanciare |
| **B-07** | Rese di estrazione, dimensione dei giacimenti, **budget di risorse** (≥150%), % tempo di raccolta pura (≤15%) | 1–3 per colpo; 4–20 celle | Analisi di tempo, anti-grinding | Da bilanciare |
| **B-08** | Rigenerazione salute | fino al 40% dopo 20 s senza pericolo | Test di morte | Da bilanciare |
| **B-09** | Frequenza e intensità eventi di tensione; intervalli | ≥90 s tra eventi maggiori; ≥90 s tra cue musicali; 1 picco ogni 8–12 min | Playtest di tensione | Da bilanciare |
| **B-10** | Durata razzo; raggio lampada | 30 s; ≈8 celle | Test di leggibilità | Da bilanciare |
| **B-11** | Raggio di ascolto delle creature e rumore | da definire per creatura | Test di creature | Da bilanciare |
| **B-12** | Soglie di stabilità; tempo minimo di avviso del crollo | ≥2,5 s | Test di giustizia | Da bilanciare |
| **B-13** | Moltiplicatori di difficoltà | creature ×0,6/1/1,4; risorse ×0,7/1/1,3; danni ×0,6/1/1,5; energia ×0,6/1/1,4 | Playtest per preset | Da bilanciare |
| **B-14** | Durata e contenuto per regione | 3–5 / 4–6 / 4–6 / 4–6 / 5–7 h | Misure dopo M3 | Da verificare |
| **B-15** | Creature attive simultanee; densità di creature/pericoli | 8–12 | Prestazioni e leggibilità | Da bilanciare |
| **B-16** | Densità POI/moduli per chunk; numero di livelli per regione | ≈22–26 livelli totali | Plan e playtest | Da verificare |
| **B-17** | Rapporti di baratto, scorte | da definire | Analisi di economia minima | Da bilanciare |
| **B-18** | Frequenza di autosave | ≈3 min | Costo/UX | Da verificare |
| **B-19** | Durata tipica di sessione/spedizione | 10–25 / 15–30 min | Telemetria locale in playtest | Da verificare |
| **B-20** | Costi di sblocco/lavorazione; numero di lavorazioni (≈8) | da definire | Analisi di progressione | Da verificare |

---

## 5. Elementi narrativi volutamente non definiti [N]

**Nessuno di questi può essere assegnato senza approvazione esplicita.** I contenuti si scrivono in compatibilità multipla fino ai gate indicati (`NARRATIVE_DESIGN.md` §3.4).

| ID | Slot | Gate di decisione suggerito |
|---|---|---|
| **N-01** | Natura dell'anomalia | G-N3 (prima dell'Atto III/IV) |
| **N-02** | Natura ed esistenza del «segnale» (citato nel concept) | G-N3 |
| **N-03** | Evento iniziale | G-N3 |
| **N-04** | Destino dei membri della spedizione | G-N3 |
| **N-05** | Origine delle strutture artificiali (Zona sconosciuta) | G-N4 |
| **N-06** | Relazione tra biologia e anomalia | G-N3 |
| **N-07** | Affidabilità della percezione del protagonista | G-N5 |
| **N-08** | Ruolo del protagonista rispetto al mistero | G-N5 |
| **N-09** | Esito del finale principale | G-N5 |
| **N-10** | Rivelazioni del post-game | Dopo G-N5 |
| **N-11** | Esito del ripristino delle comunicazioni | G-N2 |
| **N-12** | Natura delle presenze ambigue | G-N4 |
| **N-13** | Stato e identità della superficie | G-N4/G-N5 |
| **N-14** | Cronologia reale (da quanto tempo la spedizione è sotto) | G-N3 |
| **N-15** | Controparte del commercio/scambio e dei rifornimenti | G-N2 (opzionale) |

**Stato di tutti gli slot al 2026-12-13: NON DEFINITO.** Nessuna decisione di questo ciclo assegna un valore a uno slot N.

**Vincolo permanente [C-08]**: nessun documento di questo repository assegna un valore a questi slot. Eventuali esempi nei documenti sono **pattern illustrativi non canonici**.

---

## 6. Questioni tecniche da verificare [T]

**Nessuna è stata eseguita.** Stato di tutte: **Da verificare**. Criteri misurabili e formato di report in `DEVELOPMENT_ROADMAP.md` §3.

| ID | Questione | Spike | Decisione dipendente |
|---|---|---|---|
| **T-01** | Costo di `TileMapLayer`/`set_cell` spalmato su chunk | S1 | P-08, P-03 |
| **T-02** | Costo di Light2D con ombre e occluder; benchmark Compatibility vs Mobile | S2 | P-09, P-29 |
| **T-03** | Determinismo cross-device/versione motore | S4 | P-06; Q-19 |
| **T-04** | Tempo di generazione di chunk in GDScript; necessità di GDExtension | S3 | P-05 |
| **T-05** | Memoria (PSS) e VRAM su 3 GB, incluso precarico dei livelli adiacenti | Soak | P-03 |
| **T-06** | Scala intera, aspect ratio, notch; verifica tile 16 e larghezza logica | S6, S9 | P-01, P-02 |
| **T-07** | Latenza audio su Android | S7 | Config audio |
| **T-08** | Atomicità dei salvataggi e ciclo di vita Android | S8 | P-28 |
| **T-09** | Termica e batteria | Soak | Profili adattivi |
| **T-10** | Comfort e latenza input multi-touch | S5 | Layout |
| **T-11** | Thread safety nei worker | S3 | P-05 |
| **T-12** | Navigazione IA: mappa di distanza condivisa vs `AStarGrid2D` | Prototipo | IA |
| **T-13** | Dimensione APK/AAB | Build | Atlanti/audio |
| **T-14** | Requisiti export/Play (targetSdk, 64-bit, classificazione) | Build | Release; P-27 |
| **T-15** | Complessità e tempo del validatore di progressione | Prototipo plan | P-04, P-30 |
| **T-16** | **Disponibilità di Godot, JDK/Android SDK ed export templates nell'ambiente cloud.** Osservazione preliminare 2026-12-13: `java` e `gradle` presenti; `godot`/`adb` assenti; l'accesso a `github.com/godotengine/godot-builds` ha risposto 403 dal proxy. **Aggiornamento M0 (2026-12-13, verificato)**: il download di Godot **4.8-stable** da `godot-builds` ora riesce (HTTP 200, SHA-512 ufficiale verificato: `tools/setup_godot.py`); nel container il binario gira (`4.8.stable.official.6b1d9928d`) in modalità headless (importazione, test, avvio della scena, apertura dell'editor: `tools/check_game.py`) e con display virtuale Xvfb + Mesa llvmpipe (rendering software: valido per la resa, **non** per le prestazioni). **Limiti Android**: SDK, NDK, build-tools e `adb` assenti; `dl.google.com` rifiutato dal proxy (nessuna modifica di rete autorizzata), quindi `sdkmanager` non può scaricare nulla; JDK 21 e `keytool` presenti; export templates 4.8 (≈1,35 GB) raggiungibili ma non scaricati; nessun KVM né dispositivo: **l'export Android e ogni misura su dispositivo restano «non eseguiti»**. GUT e gdUnit4 non sono raggiungibili (403 sugli archivi GitHub): si usa il runner interno `game/tests/run_tests.gd` | Verifica ambiente (M0) | Se negativa: test headless/export fuori dal container (D-09) |
| **T-17** | **Protocollo di misura su dispositivo gestito dal proprietario** (build di test, log/benchmark esportabili) | M0 | D-09; tutte le misure |

---

## 7. Rischi [R] e dipendenze [D]

### 7.1 Rischi

Stato di tutti: **Aperto** (nessun rischio tecnico è dichiarato risolto).

| ID | Rischio | Prob. | Impatto | Mitigazione (sintesi) |
|---|---|---|---|---|
| **R-01** | Volume dei contenuti (20–30 h, 5 regioni) rispetto a un operatore singolo; **impatto aggiunto (stima del responsabile tecnico, non requisito approvato)**: il canale di comunicazione a due vie con sorgente anonima [P-26] richiede un'interfaccia di scambio messaggi a risposte predefinite (costo stimato medio, da verificare in M1/M2) e testi in compatibilità multipla | Alta | Alto | Slice+MVP per misurare; Piano B; riuso; ricalibrazione a G3 |
| **R-02** | Coerenza degli indizi senza verità approvata | Media | Alto | Compatibilità multipla; G-N3 |
| **R-03** | Generazione procedurale vs ritmo narrativo | Media | Alto | Ancore autoriali; validazione beat |
| **R-04** | Prestazioni dell'illuminazione su Android | Media | Alto | S2; tier; alternativa B |
| **R-05** | Prestazioni di generazione/chunk in GDScript | Media | Alto | S1/S3; spalmatura; GDExtension |
| **R-06** | Precisione dei controlli touch | Media | Alto | Aim assist; playtest |
| **R-07** | Grinding o scarsità | Media | Medio | Budget; cursori |
| **R-08** | Scope creep verso il gestionale | Alta | Alto | Guardrail GDD §12 |
| **R-09** | Softlock e percorsi non validi | Media | Alto | Validatore; bot; migliaia di seed |
| **R-10** | Leggibilità del pixel art scuro | Media | Alto | Asset Gym; calibrazione |
| **R-11** | Integrità dei salvataggi e compatibilità | Media | Alto | Atomicità; migrazioni; strategia Q-19 |
| **R-12** | Policy store e contenuti espliciti | Bassa-Media | Alto | P-27; classificazione corretta (Q-14) |
| **R-13** | Affaticamento dell'horror | Media | Medio | Varietà; budget di spavento |
| **R-14** | Variabilità di memoria/termica tra dispositivi | Media | Medio | Tier; soak |
| **R-15** | Volume e coerenza della produzione artistica | Alta | Alto | Kit di riferimento; riuso; pipeline P-40 |
| **R-16** | Testabilità dei mondi procedurali | Media | Medio | Test headless; golden seed |
| **R-17** | Perdita di orientamento senza navigatore | Media | Alto | Landmark; Piste; marcatori |
| **R-18** | Non-determinismo cross-device/versione | Bassa-Media | Alto | RNG intero; `gen_version`; golden |
| **R-19** | *(nuovo)* Collo di bottiglia: misure su device e approvazioni dipendono dal proprietario | Alta | Medio | Protocollo T-17; lavoro headless in parallelo; batch di richieste |
| **R-20** | *(nuovo)* Qualità percepita di sprite/audio prodotti da operatore AI: generare via codice non garantisce qualità artistica (Q-21 approvata con questa riserva) | Media | Alto | Valutazione in scena (S9); kit di riferimento approvato; asset «originali artistici» forniti dal proprietario dove la qualità non basta; placeholder mai spacciati per finali |
| **R-21** | *(nuovo)* Perdita di contesto tra sessioni dell'operatore AI | Media | Medio | `CLAUDE.md`, registro, test e documenti come memoria |
| **R-22** | *(nuovo)* Impossibilità di eseguire Godot/Android nel container | Media | Alto | T-16; ambiente alternativo o esecuzione a cura del proprietario |

### 7.2 Dipendenze

| ID | Dipendenza | Stato | Blocca |
|---|---|---|---|
| **D-01** | Risorse di team (Q-01) | **Chiusa**: operatore unico [C-36] | — |
| **D-02** | Dispositivo di riferimento (Q-13/Q-22) | Aperta (baseline provvisoria) | Misure |
| **D-03** | Esito degli spike M0 | Aperta | Architettura definitiva |
| **D-04** | Gate narrativi G-N1…G-N5 | Aperta | Scrittura per regione |
| **D-05** | Kit artistico di riferimento approvato dal proprietario in scena (Q-21 è approvata; resta la valutazione di qualità) | Aperta | Produzione asset in serie |
| **D-06** | Pipeline audio/musica (Q-06) | Aperta (baseline proposta) | Audio finale |
| **D-07** | Lingue (Q-05) | **Baseline adottata** (IT primaria, EN prevista); conferma commerciale aperta | Localizzazione |
| **D-08** | Account/policy store, classificazione (Q-14, Q-23) | Aperta | Release |
| **D-09** | *(nuova)* Dispositivo fisico e cadenza di test del proprietario | Aperta | M0, M2 |
| **D-10** | *(nuova)* Approvazione del proprietario per push/PR/impostazioni remote [C-38] | Permanente | Ogni operazione remota |

---

## 8. Domande aperte [Q] — risposte e stato

Colonne: stato · raccomandazione/risposta · motivazione · natura (**C** confermata dal proprietario, **P** proposta, **M** informazione mancante) · chiudibile autonomamente. Aggiornamento **2026-12-13**.

| ID | Stato | Risposta / raccomandazione | Motivazione | Natura | Autonoma? |
|---|---|---|---|---|---|
| **Q-01** | **Chiusa** | Operatore unico: Claude Code [C-36]. Stime in sessioni di lavoro con supervisione (I-06) | Decisione del proprietario | C | — |
| **Q-02** | Aperta (non bloccante) | Protagonista **senza nome e genere canonici**; riferimento interno «il Tecnico». Nei **testi di gioco** scrivere in modo da evitare accordi di genere; il maschile dei documenti di design è un generico non canonico | Evita decisioni creative; la grammatica italiana rende il genere visibile | M | No |
| **Q-03** | Aperta (non bloccante) | Segnaposto non canonici («il Sito», «la Spedizione») fino a G-N1 | Servono per scrivere senza fissare lore | M | No |
| **Q-04** | Assorbita in N-02 | Il «segnale» è uno slot narrativo; nessun contenuto lo assume | Evita definizioni premature | — | — |
| **Q-05** | **Baseline adottata**; conferma commerciale aperta | Scrittura e sviluppo in **italiano**; **inglese** come localizzazione prevista; struttura per chiavi da subito (P-34). Lingue di lancio: da confermare | Separa lingua di produzione e lingue di lancio | P | Parziale |
| **Q-06** | Baseline proposta; direzione musicale aperta | SFX e ambienti **generati proceduralmente** da script originali (sintesi); eventuale materiale CC0 solo con licenza verificata e registro; tema musicale: composizione simbolica + rendering con qualità da validare in M2; **commissione esterna = decisione del proprietario**. Font solo OFL. Nessun collaboratore o budget assunto | Pipeline realistica per operatore singolo | P | Parziale |
| **Q-07** | Baseline proposta; conferma commerciale aperta | Modello **premium senza pubblicità né acquisti in-app** | Coerente con offline e tono | P | No |
| **Q-08** | Aperta (non bloccante) | Resta N-15; P-17 è opzionale e non dipende dalla risposta | Non definire lore | M | No |
| **Q-09** | **Parzialmente chiusa** | **Meccanica chiusa**: nessuna penalità permanente al protagonista. **Narrativa aperta**: eventuali segni/mutazioni (N-07, N-08) | Separa conseguenze narrative da penalità | P | Meccanica sì |
| **Q-10** | **Parzialmente chiusa** | **Struttura chiusa** (un finale principale giocato; P-37 ratificata il 2026-12-13). **Aperta, rinviata a G-N5**: varianti di epilogo (I-04, ipotesi da valutare) e contenuto (N-09) | Non fissare la verità | C (struttura) / P (varianti) | No (struttura ratificata dal proprietario; varianti a G-N5) |
| **Q-11** | **Chiusa** | Nessun New Game+. Rigiocabilità = nuova campagna con nuovo seed e storia invariata | Evita sistemi complessi senza necessità dimostrata | P | Sì |
| **Q-12** | **Chiusa** | Solo **portrait** (C-01). Tablet supportati in portrait con layout adattato, non ottimizzati; nessun landscape; gamepad/tastiera non supportati al lancio (mappatura azioni mantenuta per debug; gamepad come opzione di accessibilità futura, priorità O) | Preserva l'interfaccia touch | P | Sì |
| **Q-13** | **Baseline provvisoria**; dispositivo fisico da confermare (vedi Q-22) | **Minimo di riferimento (decisione provvisoria del proprietario, 2026-12-13): 3 GB di RAM.** Parametri tecnici provvisori del responsabile, non decisioni del proprietario: Android 8+ (API 26, T-14), arm64, GPU classe Mali-G52/Adreno 610. **Target principale**: dispositivi Android di fascia media. **Riferimento per i test**: un dispositivo fisico da indicare (Q-22). **Consigliati**: 6 GB RAM, GPU classe Adreno 619/Mali-G77 o superiore. Il minimo **non è una garanzia di compatibilità**. Nessun modello del proprietario assunto | Distingue minimo, riferimento e consigliato | P/M | No |
| **Q-14** | Rinviata (pre-beta) | Approccio: questionario di classificazione onesto sui contenuti violenti, filtro di intensità (P-27), avviso iniziale. **Requisiti Play da verificare** prima della beta | Non si dichiara conformità senza verifica | P | No |
| **Q-15** | **Chiusa** (modificata) | **Nessuna immagine generata da modelli di immagine nel repository**, nemmeno come moodboard versionata. Riferimenti solo testuali. Moodboard esterni non versionati solo se il proprietario lo desidera | Applica C-28 in modo prudente | P | Sì |
| **Q-16** | **Chiusa** | **Seed tecnico** (geometria) casuale a nuova campagna, salvato; inserimento manuale opzionale (O). **Contenuti narrativi canonici fissi**, non dipendenti dal seed | Separa geografia e storia | P | Sì |
| **Q-17** | **Chiusa** | Nessun timer visibile; statistiche discrete nell'Archivio | Tono e immersione | P | Sì |
| **Q-18** | **Chiusa** | Export/import manuale priorità O; nessun cloud | Offline | P | Sì |
| **Q-19** | **Chiusa** (strategia) | **Versionamento esplicito**: `save_version`, `gen_version`, `content_version`. Dopo la 1.0 `gen_version` è **immutabile**: una modifica richiede una nuova versione con il vecchio generatore conservato e test golden; le nuove versioni si applicano a nuove campagne. Salvataggi alpha/beta non garantiti. Contenuti post-rilascio in campagne esistenti solo tramite slot riservati nel plan | Piano congelato (P-04) rende il rischio gestibile | P | Sì |
| **Q-20** | **Chiusa** | Nessuna variante narrativa legata al seed: stessi documenti, stessi beat; cambia la geografia | Coerenza della storia | P | Sì |
| **Q-21** | **Approvata** (proprietario, 2026-12-13) | Gli asset si distinguono in tre categorie. **(1) Asset artistici originali**: pixel art disegnata o modificata manualmente, con qualità e direzione artistica coerenti con BELOW ZERO. **(2) Asset originali generati proceduralmente**: elementi prodotti da codice specifico del progetto, mantenibile, verificabile e integrato nel gioco. **(3) Placeholder**: geometrie semplici e rappresentazioni provvisorie, **mai considerabili asset artistici definitivi**. Essere generato da codice non garantisce qualità artistica: la valutazione finale avviene nel contesto del gioco, soprattutto per protagonista, creature, ambienti, animazioni e illuminazione. C-28 resta valida (niente immagini da modelli di immagine; vedi Q-15). **Classificazione operativa da confermare con il kit (D-05)**: le pixel-map testuali scritte dall'operatore AI sono trattate come categoria 2 (procedurali); se in scena non raggiungono la qualità richiesta passano a placeholder o ad asset della categoria 1 | Decide la pipeline artistica (P-40) senza contraddire C-28 | C | — |
| **Q-22** | **Decisione provvisoria registrata**; dispositivo non identificato | **Provvisorio (proprietario, 2026-12-13)**: requisito minimo di riferimento 3 GB di RAM; target principale dispositivi Android di fascia media; **test obbligatori su hardware fisico reale** (l'emulatore non sostituisce le misure su device). **Non identificato** il dispositivo fisico primario: la scelta resta aperta e va confermata esplicitamente; il modello del proprietario non va dedotto. La cadenza con cui il proprietario può installare build e restituire log è ancora da definire. Il requisito provvisorio non è una garanzia di compatibilità | Senza device nessuno spike è dimostrabile | C/M | No |
| **Q-23** | **Aperta (rinviata)** | Restano aperti: account Google Play, keystore e firma delle build, modalità di distribuzione, visibilità del repository, custodia e gestione della Writer's Bible (l'operatore AI ha come memoria solo il repository: R-21). Saranno affrontati quando la fase di sviluppo lo renderà necessario; promemoria: la Writer's Bible v0 è pianificata in M0, quindi posizione e accesso vanno decisi prima di crearla (G-N1) e la custodia prima che contenga verità interna (G-N3). Regole per push/PR: C-38 | Necessario per beta/release e per C-38 | M | No |
| **Q-24** | **Aperta (prototipo M2)** | La creatura da imboscata si ritira se la lampada la illumina per ≥0,4 s [P-22, P-41]. Nel prototipo «illuminata» = entro il raggio della lampada **e** dentro un semi-cono (≈56°) verso cui guarda il giocatore; la lampada disegnata resta circolare. Con una regola radiale la creatura non colpirebbe mai (l'attacco avviene entro 1 cella, sempre dentro la luce piena). Opzioni: A lampada/cono direzionale anche nel disegno; B regola radiale con luce ridotta (Energia bassa) come unica finestra; C creatura immune alla luce a Energia 0. **Valori provvisori, nessuna scelta ratificata** | Il contratto di leggibilità (P-41) richiede una causa chiara del danno e un'evasione | C/M | No |
| **Q-25** | **Aperta (prototipo M2)** | P-35 (resa al 25% scavando un giacimento intatto, deposito evidenziato prima dello scavo) e GDD §5.3 (priorità giacimento > roccia) lasciano senza comando lo scavo di un giacimento intatto: oggi `ExtractSystem.dig_yield` esiste ed è testato, ma nessun comando di gioco lo usa (si estrae fino a esaurimento e poi si scava la roccia sterile). Opzioni: A pressione breve = scavo, tenuta = estrazione; B pulsante secondario; C la regola vale solo per scavi indiretti (es. crolli). **Nessuna scelta ratificata** | Evita che una regola approvata sia inaccessibile | C/M | No |
| **Q-26** | **Aperta (predisposizione build Android di test)** | `game/export_presets.cfg` e `.github/workflows/android-debug.yml` producono un APK **di debug** per provare il prototipo su un dispositivo: arm64-v8a, renderer Compatibility, portrait, firma con una chiave di debug generata a ogni esecuzione (non un keystore di distribuzione, non nel repository). Identificativo `com.belowzero.game.debug`, `version/code` 1, `version/name` `0.2.8-m2-parziale`, nessuna icona personalizzata: **tutto provvisorio**. Per recuperare l'APK il workflow lo allega come nota Git `refs/notes/apk` al commit sorgente (nessun branch, nessuna release; repository pubblico). Il pacchetto definitivo non si può cambiare dopo la pubblicazione. Nessuna scelta ratificata | Una build installabile è necessaria per gli spike S1–S10; l'identificativo definitivo e la firma di release sono decisioni del proprietario (Q-23) | C/M | No |

---

## 9. Contraddizioni [CX]

### 9.1 Ancora attive

| ID | Tensione | Stato | Cosa serve |
|---|---|---|---|
| **CX-07** | Livelli sovrapposti e continuità verticale | **Risolta con riserva** (P-03 con modifiche) | T-01, T-05 |
| **CX-18** | Pixel art dettagliata vs leggibilità su schermi portrait | **Risolta con riserva** (P-01/P-02) | T-06 (S6/S9) |
| **CX-19** | Commercio senza controparte in un luogo isolato | **Aperta (narrativa)**: la meccanica è risolta (P-17), la controparte è N-15/Q-08 | G-N2 |
| **CX-20** | Mutazioni irreversibili e protagonista | **Parzialmente risolta**: nessuna penalità permanente (Q-09); la parte narrativa è N-07/N-08 | G-N5 |
| **CX-24** | Gore esplicito vs classificazione | **Risolta con riserva** (P-27) | Q-14, T-14 |
| **CX-25** | *(nuova)* C-28 «asset originali, niente immagini AI» vs operatore unico AI | **Risolta con riserva** (Q-21 approvata il 2026-12-13: C-28 resta intatta, nessuna immagine da modelli di immagine; il codice di progetto che genera asset è «originale procedurale»; riserva: la qualità artistica non è garantita dal metodo e si valuta in scena) | S9, approvazione del kit (D-05), R-20 |
| **CX-27** | *(nuova)* Misure richieste su device vs ambiente cloud senza device | **Mitigata** (T-16, T-17, D-09) | Q-22 |

### 9.2 Archivio storico (risolte, con riesame del 2026-12-13)

| ID | Soluzione (rivista) | Effetti collaterali considerati |
|---|---|---|
| **CX-01** | Lavorazioni istantanee (P-16) + clock unico (P-43) | Nessuna produzione passiva: coerente con C-05 |
| **CX-02** | Oggetti chiave fuori zaino; conoscenza in Archivio; reperti fisici recuperabili e «protetti» solo da scarto accidentale (P-12) | Le analisi richiedono il campione fisico: se lo zaino è perso, l'analisi attende, non si blocca la storia |
| **CX-03** | Difficoltà solo runtime (P-18) | Budget risorse validato anche al moltiplicatore minimo ×0,7 |
| **CX-04** | World Plan con ancore (P-04) | Costo del validatore (T-15); contenuti post-rilascio vincolati (Q-19) |
| **CX-05** | Stati di mondo nel delta; ogni stato validato; stanze mutevoli solo su moduli autoriali (P-24) | Costo di validazione per stato: massimo 2 stati |
| **CX-06** | Mappa a snapshot (P-10) | Una discrepanza potrebbe sembrare un bug: solo in stanze autoriali, mai su collegamenti/stazioni |
| **CX-08** | **Risolta (2026-12-13, P-26 ratificata)**: nessun NPC vivo o dialogante previsto, nemmeno dopo G-N3; comunicazioni a due vie solo con sorgente anonima la cui natura resta non definita e non rivelata | La sorgente anonima non è un NPC; il canale non risolve DQ-2 né anticipa N-11; N-02, N-04, N-11, N-13, N-15 restano non definiti |
| **CX-09** | Scanner rivela cavità/anomalie, non percorsi; Piste senza waypoint (P-42) | Piste ≤8 per non diventare un registro missioni |
| **CX-10** | Regola di recuperabilità: le conseguenze ambientali devono essere superabili con gli strumenti posseduti (che non si perdono, P-11) | Conseguenze ridotte quando violerebbero la regola |
| **CX-11** | Luce di emergenza (P-14); sott'acqua: soglia di immersione, sacche d'aria, nessun respiro automatico (P-21) | Creature fotosensibili restano pericolose |
| **CX-12** | Raccolta parziale dello zaino oltre il 125% | — |
| **CX-13** | Deposito come overlay evidenziato prima dello scavo; resa 25% (P-35) | Penalità sempre prevedibile |
| **CX-14** | Nessuno scontro obbligatorio; set piece con via di evasione annotata nel validatore (P-41) | Costo di autore per ogni set piece |
| **CX-15** | Autosave su pausa; pausa automatica (P-28) | Alpha/beta senza garanzia di compatibilità |
| **CX-16** | Regola del ritorno per passaggi unidirezionali (P-30) | Complessità del validatore |
| **CX-17** | **Riclassificata come rischio** (R-01): non è una contraddizione | Durata 20–30 h resta indicativa [C-30] |
| **CX-21** | Antecedente, permanenti, alternative (P-30) | — |
| **CX-22** | Pausa tattica accettata (single-player) | Pericoli con telegraph e conseguenze |
| **CX-23** | Indicatori visivi anche per suoni fantasma (parità) | — |
| **CX-26** | *(nuova, risolta)* «Almeno una scoperta significativa per spedizione» contrastava con l'indirizzo del proprietario: alcune esplorazioni possono lasciare solo inquietudine | GDD §3.2, NARR §9 e §14 corretti: garantita una *fonte di interesse* (scoperta, presagio o inquietudine), non una scoperta |
| **CX-28** | *(nuova, risolta)* Il «respiro automatico» a Energia 0 sott'acqua contraddiceva «pericoli leggibili» e l'assenza di teletrasporto | Rimosso (P-21) |
| **CX-29** | *(nuova, M1, risolta 2026-12-13)* Bersaglio di scavo [P-35]: GDD §5.4 (cardinali prima) vs TECHNICAL_DESIGN §9.1 (diagonale prima) | **Risolta** dal proprietario: cardinali prima (GDD §5.4); spareggio tra cardinali equidistanti sull'asse dell'ultimo movimento; la diagonale non è mai un bersaglio. TD §9.1 allineato; test su evidenziazione/scavo coincidenti e assenza di tasche irraggiungibili |

---

## 10. Processo di aggiornamento e registro delle modifiche

1. Ogni decisione nuova riceve un ID e uno stato; nessuna ipotesi [I] o parametro [B] è un requisito.
2. L'approvazione registra data, autorità (proprietario o delega C-36) e documenti da aggiornare.
3. Le decisioni si citano per ID; i documenti non le ricopiano in forma diversa.
4. Ogni milestone chiude con una revisione del registro.
5. Un controllo automatico (`tools/check_docs.py`, creato in questa fase) verifica ID orfani, stati mancanti e slot N non definiti.

**Registro modifiche**
- **0.2 — 2026-12-13**: revisione di P-01…P-43, Q-01…Q-20, CX-01…CX-24, I/B/T/R/D; aggiunti C-36…C-38, Q-21…Q-23, T-16/T-17, R-19…R-22, D-09/D-10, CX-25…CX-28, I-06; I-05 superata.
- **Nota sul modello (C-37)**: la sessione che ha prodotto la v0.2 e i quattro commit del ciclo (trailer «Sonnet 5.5») è stata eseguita su Sonnet 5.5, non su Opus: l'ambiente non permette alla sessione di cambiare il proprio modello. Le valutazioni P/Q/CX sono state quindi prese con un modello diverso da quello prescritto; sono state sottoposte a **revisione indipendente da un agente Opus/high** (sola lettura) e le sue segnalazioni oggettive sono state applicate; una seconda revisione Opus/high sul commit di ratifica Q-21/Q-22 ha riscontrato 0 difetti bloccanti e le correzioni sono nella v0.2.3. Si raccomanda una ri-valutazione Opus/high delle P «Approvato con modifiche» alla prima sessione Opus.
- **0.2.1 — 2026-12-13**: correzioni dopo la revisione indipendente (stati P-26/P-40, ratifiche, soglia di immersione, pipeline artistica, P-05, CX-26, riferimenti, checker).
- **0.2.2 — 2026-12-13**: ratifica del proprietario di **Q-21** (approvata, tre categorie di asset) e decisione provvisoria **Q-22** (minimo 3 GB RAM, fascia media, test su hardware fisico, dispositivo non identificato); **Q-23** resta aperta. Conseguenze: P-40 da «richiede decisione» ad «Approvato con modifiche» (condizione Q-21 sciolta), CX-25 «risolta con riserva», R-20/D-05 riformulati.
- **0.2.3 — 2026-12-13**: correzioni dopo la seconda revisione indipendente: P-33/P-37 allineati a P-26 («Richiede decisione del proprietario», baseline provvisoria), Q-10 e CX-08 riformulati, scadenza della ratifica anticipata, kit di riferimento (D-05) allineato, residui di P-05 e del genere del protagonista, checker rafforzato.
- **0.2.4 — 2026-12-13**: **ratifica del proprietario di P-26, P-33 e P-37** (decisioni interattive) e accettazione delle quattro modifiche di P-37 (DQ-6, Atto III, B3.3, bestiario). P-26: comunicazioni a due vie con sorgente anonima ambigua consentite, nessun NPC vivo o dialogante previsto nemmeno dopo G-N3 (riapribile, non pianificato); CX-08 risolta. P-33 e P-37: confermate le strutture, con echi opzionali dell'Atto I nel post-game. Restano aperti N-09, N-10, N-11, le varianti dell'epilogo (G-N5) e tutti gli slot N. Aggiunti con questa versione: le regole `deny` per `git push` e `gh pr create` in `.claude/settings.json`; il dossier `docs/RATIFICHE_NARRATIVE.md`; controlli più severi in `tools/check_docs.py` con prove di regressione (`tools/test_check_docs.py`); correzioni dopo la revisione indipendente v0.2.4 (lettere del questionario, sorgente anonima non definita e non rivelata, separazione tra decisioni del proprietario e integrazioni del responsabile, B4.3, Q-10, ordine di CX-08).
- **0.2.5 — 2026-12-13**: consolidamento di **M0** (avvio autorizzato dal proprietario il 2026-12-13); la baseline v0.2.4 non è alterata e nessuna decisione di game design, architettura o narrativa è cambiata. Creato il progetto Godot in `game/` (Godot 4.8-stable, renderer Compatibility, ossatura, runner di test interno) con gli script `tools/setup_godot.py`, `tools/setup_lint.py`, `tools/check_game.py`. Aggiornati T-16 e TECHNICAL_DESIGN §23 con i risultati verificati (download di Godot riuscito; limiti Android: SDK e `dl.google.com` non disponibili) e registrata la scelta del runner interno (clausola Test di P-40; TECHNICAL_DESIGN §20.1). Rimosse dalle istruzioni e dai documenti le affermazioni «non esiste un progetto Godot» (CLAUDE.md, architecture.md, coding-standards.md, quality-gates.md, README, docs/README, ROADMAP, TECHNICAL_DESIGN, ART_DIRECTION §12.2). **C-35 e C-38 non sono modificate**: la loro clausola «in questa fase / finché non si avvia la fase tecnica approvata» è soddisfatta dall'avvio di M0 autorizzato. Aggiunto `docs/spikes/S0-ambiente.md` (esito **Parziale**: export Android e CI non eseguiti); il controllo `check_docs.py` sugli spike dichiarati superati ora richiede il report del singolo spike; la regola sul progetto Godot ammette solo `game/`. Restano non eseguiti S1–S10, ogni misura su dispositivo, l'export Android e la verifica su Windows/GPU.
- **0.2.6 — 2026-12-13**: **M1 autorizzata dal proprietario e implementata come primo prototipo giocabile** (`game/`: generazione deterministica, chunk, scavo con delta persistente, camera, luci, touch, salvataggio). Nessuna decisione ratificata (C-01…C-38) né slot narrativo (N-01…N-15) è stata modificata; nessun testo narrativo è presente nel gioco. Il kit grafico (`tools/art/` → `game/assets/art/`) è procedurale, categoria 2 di Q-21, **in bozza**: D-05 resta aperta (serve la valutazione del proprietario in scena). Parametri provvisori introdotti dal prototipo (soglie di generazione, dimensioni della sezione 4×6 chunk, raggio della lampada, velocità B-01 come da GDD) restano baseline di prototipo da ricalibrare dopo gli spike. Spike S1–S10, misure su dispositivo ed export Android **non eseguiti**; P-02, P-08, P-09 restano baseline di prototipo.
- **0.2.7 — 2026-12-13**: **CX-29 risolta dal proprietario** (bersaglio di scavo: cardinali prima come GDD §5.4; spareggio sull'asse dell'ultimo movimento). TECHNICAL_DESIGN §9.1 allineato; il prototipo evidenzia il bersaglio. Nessuna decisione ratificata (C-01…C-38) e nessuno slot N modificati.
- **0.2.8 — 2026-12-13**: **M2 (vertical slice) avviata dal proprietario** («senza chiedere un'altra autorizzazione») e implementata nel prototipo in parte: sopravvivenza (Salute, Energia, peso), giacimenti con estrazione, crolli in geologia fragile con puntelli, morte con zaino lasciato e recupero, una creatura con contratto di leggibilità, un evento orrorifico minimo, HUD e accessibilità minime. `gen_version` 2 (giacimenti; goldens rigenerati), salvataggio formato 2. Aperte **Q-24** (luce direzionale vs lampada circolare) e **Q-25** (scavo di un giacimento intatto, P-35). Valori provvisori nel codice (B-01, B-02, B-04, B-05, B-07, B-08, B-09, B-12 restano «da bilanciare»). Non implementati e non verificati: vedi `DEVELOPMENT_ROADMAP.md` §5.5. Nessuna decisione ratificata (C-01…C-38) e nessuno slot N modificati.
- **0.2.9 — 2026-12-14**: predisposizione della **build Android di debug** (`game/export_presets.cfg`, `.github/workflows/android-debug.yml`, `tools/android/`): pipeline CI con controlli, export arm64-v8a, verifica dell'APK e test di avvio su emulatore. **Non eseguita** al momento della registrazione: nessun APK prodotto, nessun test su dispositivo. Aperta **Q-26** (identificativo, versione e firma provvisori). Nessuna decisione ratificata (C-01…C-38) e nessuno slot N modificati.
- **0.2.13 — 2026-12-15**: quarto ciclo di M2 (`DEVELOPMENT_ROADMAP.md` §5.5, «Ciclo 4»): prima esperienza di gioco completa della Crosta — ciclo stazione → spedizione → rientro con terminale e pannello (scorta di minerale, puntelli, cavità rilevate, registro), oggetti interagibili con effetto e stato persistente, lampade-rifugio, nascondigli raggiungibili solo scavando, moduli e landmark nuovi (`gen_version` 5 = gen 4 + oggetti e nascondigli; applicazione di Q-19: gen 2, 3 e 4 identiche e caricabili), minaccia con ricerca, tracce e apparizione non violenta, paesaggi sonori per area senza loop nativi. Nessuna nuova decisione: strutture, sistemi e infrastruttura investigativa non esplicativa (reperti anonimi, nessun testo), nessuna rivelazione (gate G-N1 attivo; P-26, P-33, P-37 rispettate). Nessuna decisione ratificata (C-01…C-38) e nessuno slot N modificato; nessun NPC vivo o dialogante. Prova su dispositivo reale **non eseguita**.
- **0.2.12 — 2026-12-14**: terzo ciclo di M2 (`DEVELOPMENT_ROADMAP.md` §5.5, «Ciclo 3»): moduli ambientali neutri e landmark con temi di area (`gen_version` 4, applicazione di Q-19: gen 2 e gen 3 restano identici e caricabili), mappa multilivello con memoria nel salvataggio (campo facoltativo `map`), discesa e risalita animate, minaccia multilivello con creatura che può seguire dal pozzo e stato PROWL (mai attacco diretto), nuove spedizioni con seme diverso e riproducibile. Nessuna nuova decisione: strutture e sistemi, senza rivelazioni (gate G-N1). Prova su dispositivo reale **non eseguita**. Nessuna decisione ratificata (C-01…C-38) e nessuno slot N modificato.
- **0.2.11 — 2026-12-14**: secondo ciclo di M2 (`DEVELOPMENT_ROADMAP.md` §5.5): il mini-piano diventa il mondo giocabile a due livelli collegati da un pozzo (`gen_version` 3, TECHNICAL_DESIGN §7.6), con raggiungibilità verificata sulla geometria reale e percorrenza camminata nei test; salvataggio formato 3 per livelli; i salvataggi `gen_version` 2 restano caricabili e continuano nel mondo a un livello (applicazione di Q-19, nessuna nuova decisione); volumi separati (C-34) e «Nuova spedizione» nel pannello. Prova su dispositivo reale **non eseguita**. Nessuna decisione ratificata (C-01…C-38) e nessuno slot N modificati.
- **0.2.10 — 2026-12-14**: primo ciclo di completamento di M2 (`DEVELOPMENT_ROADMAP.md` §5.5): causa del «mondo grigio» sull'emulatore Android (shader 2D illuminato non collegato dal traduttore GLES dell'emulatore) con autocontrollo di rendering e test su emulatore ANGLE; salvataggio della creatura; audio segnaposto generato dal codice (Q-21; Q-06 resta aperta); World Plan Fase A come dati non integrati; consegna dell'APK tramite nota Git invece di un branch (Q-26). Prova su dispositivo reale **non eseguita**. Nessuna decisione ratificata (C-01…C-38) e nessuno slot N modificati.
- **0.1 — 2026-12-13**: registro iniziale.
