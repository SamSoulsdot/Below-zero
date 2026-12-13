# BELOW ZERO — Registro delle decisioni e delle questioni aperte

> **Questo è il registro di riferimento di tutti gli ID** usati nei documenti (`GDD.md`, `NARRATIVE_DESIGN.md`, `TECHNICAL_DESIGN.md`, `ART_DIRECTION.md`, `DEVELOPMENT_ROADMAP.md`).
> **Regola fondamentale**: una proposta **[P]**, un'ipotesi **[I]** o un parametro **[B]** **non diventano decisioni approvate** finché non vengono marcati come tali in questo file con data e approvatore. I documenti restano coerenti perché citano gli ID, non ricopiano le decisioni.

## Indice

1. Decisioni confermate **[C]**
2. Proposte progettuali da approvare **[P]**
3. Ipotesi di lavoro **[I]**
4. Parametri ancora da bilanciare **[B]**
5. Elementi narrativi volutamente non definiti **[N]**
6. Questioni tecniche da verificare **[T]**
7. Rischi **[R]** e dipendenze **[D]**
8. Domande aperte al committente **[Q]**
9. Contraddizioni individuate nel concept e come sono state trattate **[CX]**
10. Processo di aggiornamento del registro

**Stato possibile di una voce**: `Confermato` · `Da approvare` · `Approvato` · `Respinto` · `Superato`.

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

---

## 2. Proposte progettuali [P]

Scelte fatte per **colmare vuoti** del concept, coerenti con la visione ma **non approvate**. Stato iniziale di tutte: `Da approvare`. La colonna *Impatto* indica cosa cambia se la proposta è respinta.

| ID | Proposta | Dove si usa | Impatto se respinta |
|---|---|---|---|
| **P-01** | **Risoluzione logica a scala intera** (larghezza ≈240–320, target 270) per il mondo in un SubViewport; **UI a risoluzione nativa** per leggibilità e target ≥48 dp | GDD §6; TECH §3.1; ART §2 | Pixel art meno nitida o UI illeggibile |
| **P-02** | **Tile 16×16 px**, protagonista 24×32 | ART §2; TECH | Rifare asset se cambia dopo la produzione |
| **P-03** | **Livelli (quote) come piani 2D separati**; un solo livello attivo alla volta; connettori verticali | GDD §4.1; TECH §7 | Rifare mappa, generazione, caricamento |
| **P-04** | **World Plan** (grafo) generato una volta dal seed, **validato e congelato** nel salvataggio; chunk generati dal plan | GDD §4.3; TECH §6 | Validazione e narrativa controllata più difficili |
| **P-05** | **Chunk 32×32**; finestra 3×3 attiva; generazione in **worker thread** | TECH §7 | Hitch o limiti di prestazioni |
| **P-06** | **RNG proprio a interi** e generazione **indipendente dall'ordine di visita** | TECH §6.2 | Rischio non-determinismo |
| **P-07** | **Collisioni su griglia custom** (no physics sul terreno) | TECH §9.5 | Costo prestazioni e complessità dello scavo |
| **P-08** | Rendering terreno con **`TileMapLayer` per chunk** (2 layer) e autotile calcolato; alternativa renderer custom | TECH §7.4 | Alternativa B |
| **P-09** | **Illuminazione** Light2D con 1 luce con ombre + quantizzazione/dither + **tier di qualità**; alternativa shadowcasting | TECH §10; ART §5 | Alternativa B |
| **P-10** | **Esplorazione via LOS su griglia**; **la mappa memorizza ciò che è stato visto** (snapshot) | GDD §5.15; TECH §11 | Nessuna differenza di mappa per stanze mutevoli |
| **P-11** | **Strumenti equipaggiati restano al protagonista alla morte**; nello zaino: materiali, consumabili, campioni, reperti | GDD §5.8 | Rischio di blocco senza piccone/lampada |
| **P-12** | **Oggetti chiave fuori dallo zaino** (peso 0, non perdibili); la **conoscenza** (documenti, schede reperto) si registra all'Archivio alla scoperta | GDD §5.19 | Rischio di softlock narrativo |
| **P-13** | **Stazioni di calata** (ascensore) come punti di partenza/ritorno, sbloccate progressivamente; nessun teletrasporto libero | GDD §5.16 | Aumenta backtracking o serve fast travel |
| **P-14** | **Luce di emergenza** a Energia 0 (raggio ≈2 celle) | GDD §5.6–5.7 | Rischio di softlock/frustrazione |
| **P-15** | Salute: **recupero lento fino al 40%** fuori pericolo; oltre con kit/stazioni/base | GDD §5.8 | Cambia bilanciamento |
| **P-16** | **Lavorazioni istantanee** in base, nessun timer; fornace consuma carbone | GDD §5.17 | Richiederebbe tempo di base ≠ C-31 |
| **P-17** | **Terminale di scambio a baratto** con scorte limitate rifornite da traguardi narrativi | GDD §5.20 | Commercio a valuta = più gestionale |
| **P-18** | **La difficoltà agisce solo a runtime**, mai sulla generazione | GDD §5.23 | Determinismo compromesso |
| **P-19** | **Classi di interazione**: standard (tap/hold) e **importanti** (hold ≈0,6 s con anello) | GDD §5.3 | Interazioni involontarie |
| **P-20** | **Modelli dei pericoli**: crolli solo in geologia «fragile»; puntelli; gas come zone con ventilazione; acqua come volumi discreti con allagamenti scriptati e pompa; nessuna simulazione fluida | GDD §5.10; TECH §9 | Costi tecnici elevati |
| **P-21** | **Attrezzatura subacquea consuma Energia** (nessun parametro ossigeno) | GDD §5.7, §5.10 | Aggiungerebbe un quarto parametro (viola C-16) |
| **P-22** | **Rumore come meccanica** (corsa, scavo, razzi) che attira creature | GDD §5.1, §5.11 | Meno strumenti di tensione |
| **P-23** | **Direttore di tensione leggero** con guardrail; **l'HUD critico non mente mai** | GDD §5.12; TECH §13 | Eventi horror meno ritmati |
| **P-24** | **Stanze mutevoli**: stati alternativi persistenti, validati | NARR §7.4; TECH §6.7 | Meno horror psicologico «ambientale» |
| **P-25** | **Archivio** con schede e **Bacheca delle ipotesi non valutativa** | GDD §5.19; NARR §5.8 | Meno supporto al dubbio del giocatore |
| **P-26** | **Nessun NPC vivo in scena**; voci mediate (radio, terminali, registrazioni testuali) | NARR §5.1 | Cambia dialoghi e costi |
| **P-27** | **Filtro di intensità** dei contenuti (Esplicito default / Attenuato) | GDD §5.24; NARR §7.1; ART §7.4 | Rischio store/accessibilità |
| **P-28** | **3 slot di campagna**; autosave; console con checkpoint; backup rotante | GDD §5.22; TECH §16 | Cambia UX salvataggi |
| **P-29** | Renderer **Compatibility** (OpenGL ES 3) come predefinito | TECH §18 | Cambio prestazioni/funzioni |
| **P-30** | **Regola dell'antecedente**, **regola dei permanenti**, percorsi alternativi nel gating | GDD §4.4; TECH §6.5 | Rischio di blocchi di progressione |
| **P-31** | Moduli: solo **specchiatura orizzontale**, nessuna rotazione | TECH §5.3 | Più asset o artefatti 3/4 |
| **P-32** | Capienza/pesi di partenza (25 kg base, fino ≈45 kg; vedi B-01) | GDD §5.13 | Bilanciamento |
| **P-33** | **Struttura del post-game**: ritorno al mondo, mondo che riflette l'esito, contenuti opzionali, nessuna nuova meccanica | NARR §11.2 | Definire altrimenti |
| **P-34** | **Localizzazione predisposta** (tutti i testi in chiavi) | TECH §5.4 | Costo di refactoring |
| **P-35** | **Bersaglio dello scavo** (cella frontale, assistenza diagonale); **scavare un deposito intatto riduce la resa al 25%** | GDD §5.4; TECH §9.1 | Meno incentivo a leggere la geologia |
| **P-36** | **Niente scavo verticale libero**; spostamenti verticali solo con connettori | GDD §5.4 | Aumenta complessità della generazione |
| **P-37** | **Struttura in atti** (Prologo + 5 atti + finale + post-game) e struttura del finale giocato | NARR §3, §11 | Riorganizzare i beat |
| **P-38** | **Budget di contenuti per regione** (documenti, scene, moduli, creature) | GDD §10; NARR §2.5 | Ricalibrare produzione |
| **P-39** | **Colore semantico**, regole di leggibilità, **calibrazione luminosità** all'avvio, viola-bianco riservato all'anomalia | ART §3, §11 | Perdita di leggibilità |
| **P-40** | **Strumenti di produzione**: Aseprite, Git LFS, GUT o gdUnit4, CI headless | TECH §20; ART §12 | Alternativa equivalente |
| **P-41** | **Contratto di leggibilità delle creature** (silhouette, firma sonora, telegraph ≥0,5 s) e **nessuno scontro obbligatorio** | GDD §5.11; NARR §6.3 | Rischio di frustrazione |
| **P-42** | **Piste** (indizi testuali con aree sfumate, senza waypoint) come guida non esplicita | GDD §5.15; TECH §11.5 | Rischio di disorientamento (R-17) |
| **P-43** | **Tempo di spedizione**: orologio unico `GameClock` fermo in base/menu/mappa/inventario/ricerca; eventi basati su di esso | GDD §5.21; TECH §4.5 | Ambiguità di C-31 |

---

## 3. Ipotesi di lavoro [I]

Strumenti provvisori da **validare con test**; non sono né requisiti né decisioni.

| ID | Ipotesi | Come si valida |
|---|---|---|
| **I-01** | **Famiglie interpretative di lavoro** H-BIO, H-ART, H-PERC, H-ALT usate **solo come bussola di scrittura** per testare l'ambiguità | Revisione narrativa; test di compatibilità |
| **I-02** | **Gas infiammabile + razzi = esplosione**: interazione sistemica opzionale (priorità O) | Playtest M4+ |
| **I-03** | **Bestiario di lavoro** (nomi provvisori, non canone) | Concept art, test di creatura |
| **I-04** | **Varianti dell'epilogo** legate alla completezza delle scoperte o alle ipotesi marcate | Decisione Q-10 |
| **I-05** | **Durate di sviluppo** per un team di 2–4 persone | Ricalibrazione dopo M1 e M3 |

---

## 4. Parametri ancora da bilanciare [B]

Tutti i valori sono **punti di partenza** e vanno validati con playtest/bilanciamento. Sono *runtime* (configurabili), mai nella generazione.

| ID | Parametro | Valore iniziale | Come si bilancia |
|---|---|---|---|
| **B-01** | Capienza zaino (base/max); pesi; slot barra rapida (4–6); max marcatori | 25 kg / ≈45 kg; vedi GDD §7 | Playtest su spedizioni tipiche |
| **B-02** | Penalità di sovraccarico | ×0,65 velocità a 125% | Test di fuga |
| **B-03** | Velocità e accelerazione | 3,0 / 5,0 celle/s; acc. 0,12 s; dec. 0,10 s | Test di controllo |
| **B-04** | Salute e danni; durata invulnerabilità | 100; 0,8 s | Test di morte |
| **B-05** | Energia: capacità, consumo lampada, scanner, trivella, bobina, subacquea | 600; 0,4 u/s; 15 u; 2 u/s; 25 u; 1 u/s | Durata di spedizione 15–30 min |
| **B-06** | Tempi di scavo per durezza e potenza strumenti | 0,35/0,8/1,6/3,2/5,0 s; potenza 1,0/1,6/2,5 | Ritmo e tempo |
| **B-07** | Rese di estrazione, dimensione dei giacimenti, **budget di risorse** (≥150%), % tempo di raccolta pura (≤15%) | 1–3 per colpo; 4–20 celle | Analisi di tempo, anti-grinding |
| **B-08** | Rigenerazione salute | fino al 40% dopo 20 s senza pericolo | Test di morte |
| **B-09** | Frequenza e intensità eventi di tensione; intervalli | ≥90 s tra eventi maggiori; ≥90 s tra cue musicali; 1 picco ogni 8–12 min | Playtest di tensione |
| **B-10** | Durata razzo; raggio lampada | 30 s; ≈8 celle | Test di leggibilità |
| **B-11** | Raggio di ascolto delle creature e rumore | da definire per creatura | Test di creature |
| **B-12** | Soglie di stabilità; tempo minimo di avviso del crollo | ≥2,5 s | Test di giustizia |
| **B-13** | Moltiplicatori di difficoltà | creature ×0,6/1/1,4; risorse ×0,7/1/1,3; danni ×0,6/1/1,5; energia ×0,6/1/1,4 | Playtest per preset |
| **B-14** | Durata e contenuto per regione | 3–5 / 4–6 / 4–6 / 4–6 / 5–7 h | Misure dopo M3 |
| **B-15** | Creature attive simultanee; densità di creature/pericoli | 8–12 | Prestazioni e leggibilità |
| **B-16** | Densità POI/moduli per chunk; numero di livelli per regione | ≈22–26 livelli totali | Plan e playtest |
| **B-17** | Rapporti di baratto, scorte | da definire | Analisi di economia minima |
| **B-18** | Frequenza di autosave | ≈3 min | Costo/UX |
| **B-19** | Durata tipica di sessione/spedizione | 10–25 / 15–30 min | Telemetria locale in playtest |
| **B-20** | Costi di sblocco/lavorazione; numero di lavorazioni (≈8) | da definire | Analisi di progressione |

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

**Vincolo permanente [C-08]**: nessun documento di questo repository assegna un valore a questi slot. Eventuali esempi nei documenti sono **pattern illustrativi non canonici**.

---

## 6. Questioni tecniche da verificare [T]

Tutte le verifiche vanno fatte **su dispositivo Android reale** (`DEVELOPMENT_ROADMAP.md` §2, milestone M0).

| ID | Questione | Spike | Decisione dipendente |
|---|---|---|---|
| **T-01** | Costo di `TileMapLayer`/`set_cell` spalmato su chunk 32×32 | S1 | P-08 (A vs B) |
| **T-02** | Costo di Light2D con ombre e occluder su Mali/Adreno medi | S2 | P-09 (A vs B shadowcasting), tier |
| **T-03** | **Determinismo cross-device/versione motore**; politica di compatibilità tra `gen_version` | S4 | P-06; Q-19 |
| **T-04** | Tempo di generazione di chunk in GDScript su worker thread; necessità di GDExtension | S3 | P-05 |
| **T-05** | Memoria (PSS) e VRAM su 3 GB | Soak | Budget §1.3 TECH |
| **T-06** | Scala intera, aspect ratio estremi, notch, pieghevoli; verifica di tile 16 e larghezza logica | S6, S9 | P-01, P-02 |
| **T-07** | Latenza audio su Android | S7 | Config audio |
| **T-08** | Atomicità dei salvataggi su `user://` e ciclo di vita Android | S8 | P-28 |
| **T-09** | Termica e batteria in sessioni lunghe | Soak | Profili adattivi |
| **T-10** | Comfort e latenza input multi-touch | S5 | Layout controlli |
| **T-11** | Sicurezza dei thread nei worker (risorse, scene) | S3 | Architettura generazione |
| **T-12** | Navigazione IA: mappa di distanza condivisa vs `AStarGrid2D` | Prototipo IA | IA creature |
| **T-13** | Dimensione di APK/AAB (<150 MB) | Build | Atlanti e audio |
| **T-14** | Requisiti export Android (targetSdk, 64-bit, permessi, Play) | Build | Release |
| **T-15** | Complessità e tempo del validatore di progressione | Prototipo plan | Strategia di validazione |

---

## 7. Rischi [R] e dipendenze [D]

### 7.1 Rischi

| ID | Rischio | Prob. | Impatto | Mitigazione (sintesi) | Doc. |
|---|---|---|---|---|---|
| **R-01** | Volume dei contenuti vs risorse del team | Alta | Alto | Slice+MVP per misurare; Piano B; riuso | ROADMAP §8, §11 |
| **R-02** | Coerenza degli indizi senza verità approvata | Media | Alto | Compatibilità multipla; G-N3 | NARR §0, §2 |
| **R-03** | Generazione procedurale vs ritmo narrativo | Media | Alto | Ancore autoriali; validazione dei beat | NARR §10 |
| **R-04** | Prestazioni dell'illuminazione su Android | Media | Alto | Spike S2; tier; shadowcasting | TECH §10 |
| **R-05** | Prestazioni di generazione/chunk in GDScript | Media | Alto | Worker; spalmatura; GDExtension | TECH §18 |
| **R-06** | Precisione dei controlli touch | Media | Alto | Aim assist; playtest | GDD §5.1 |
| **R-07** | Bilanciamento: grinding o scarsità | Media | Medio | Budget; cursori | GDD §7 |
| **R-08** | Scope creep verso gestionale | Alta | Alto | Guardrail GDD §12 | GDD §12 |
| **R-09** | Softlock e percorsi non validi | Media | Alto | Validatore; bot; migliaia di seed | TECH §6.5 |
| **R-10** | Leggibilità del pixel art scuro su schermi piccoli | Media | Alto | Asset Gym; calibrazione | ART §11 |
| **R-11** | Integrità dei salvataggi e compatibilità tra versioni | Media | Alto | Atomicità; migrazioni | TECH §16 |
| **R-12** | Policy store/contenuti espliciti | Bassa-Media | Alto | Filtro intensità; classificazione | TECH §21 |
| **R-13** | Affaticamento dell'horror | Media | Medio | Varietà; budget di spavento | NARR §9 |
| **R-14** | Variabilità di memoria/termica tra dispositivi | Media | Medio | Tier; soak | TECH §18 |
| **R-15** | Volume e coerenza della produzione artistica | Alta | Alto | Kit di riferimento; riuso | ART §12 |
| **R-16** | Testabilità di mondi procedurali | Media | Medio | Test headless; golden seed | TECH §20 |
| **R-17** | Perdita di orientamento senza navigatore | Media | Alto | Landmark; Piste; marcatori | GDD §5.15 |
| **R-18** | Non-determinismo cross-device/versione motore | Bassa-Media | Alto | RNG intero; `gen_version`; golden test | TECH §6.2 |

### 7.2 Dipendenze

| ID | Dipendenza | Bloccata da | Blocca |
|---|---|---|---|
| **D-01** | Risorse di team e competenze (Q-01) | Decisione del committente | Tutte le stime |
| **D-02** | Dispositivo di riferimento (Q-13) | Decisione | Tutte le misure |
| **D-03** | Esito degli spike M0 | Lavoro tecnico | Architettura definitiva |
| **D-04** | Gate narrativi G-N1…G-N5 | Approvazione degli slot N | Scrittura contenuti per regione |
| **D-05** | Kit di riferimento artistico approvato | Asset Gym | Produzione di massa degli asset |
| **D-06** | Produzione audio/musica (Q-06) | Decisione del committente | Audio finale |
| **D-07** | Lingua primaria e localizzazioni (Q-05) | Decisione | Scrittura e UI |
| **D-08** | Account/policy store e classificazione (Q-14) | Decisione | Release |

---

## 8. Domande aperte al committente [Q]

| ID | Domanda | Perché serve | Proposta provvisoria |
|---|---|---|---|
| **Q-01** | Dimensioni del team e ruoli disponibili (sviluppo, arte, scrittura, audio)? | Stime e Piano B | Ipotesi 2–4 persone [I-05] |
| **Q-02** | Nome, genere, voce (o assenza) del protagonista? | Scrittura | Protagonista senza nome/genere assunto, non parlante |
| **Q-03** | Nome della miniera, della spedizione e dell'ente promotore? | Writer's Bible | Segnaposto interni non canonici |
| **Q-04** | Il «segnale» citato nel concept esiste come entità/fenomeno? Quale ruolo narrativo ha? | N-02 | Resta slot aperto |
| **Q-05** | Lingue di lancio (italiano? inglese?) e lingua di scrittura primaria? | Scrittura, UI, costi | Chiavi di localizzazione sin dall'inizio [P-34] |
| **Q-06** | Chi produce musica/audio? Licenze (tema originale, librerie)? Font? | Audio, budget | Originale; font con licenza OFL |
| **Q-07** | Modello di distribuzione (a pagamento, gratuito con IAP, altro)? | Design e store | Premium senza pubblicità (coerente con offline) |
| **Q-08** | Chi/che cosa è la controparte del commercio? | N-15 | Terminale con scorte, senza spiegare |
| **Q-09** | Il protagonista subisce mutazioni/sintomi (anche solo narrativi)? | Narrativa, body horror | Solo segni cosmetici/percettivi, nessun malus permanente |
| **Q-10** | Finale singolo o varianti di epilogo? Su cosa dipendono? | Struttura del finale | Finale singolo + varianti minime [I-04] |
| **Q-11** | New Game+ o rigiocabilità con nuovo seed? | Campagna/post-game | Nuovo seed possibile, nessun NG+ definito |
| **Q-12** | Supporto per tablet, gamepad, landscape, tastiera? | Controlli, UI | Solo portrait; tablet in portrait; gamepad/tastiera solo debug |
| **Q-13** | Dispositivo/e di riferimento minimo (Android, RAM, GPU)? | Prestazioni | Android 2020-class, 3 GB RAM, Mali-G52/Adreno 610 |
| **Q-14** | Classificazione età/policy desiderata; filtro di intensità accettabile? | Rischio R-12 | Matura; filtro di intensità presente [P-27] |
| **Q-15** | È ammesso usare immagini AI **come moodboard interna** (mai come asset finale)? | Pipeline | Ammesso solo come riferimento interno, mai incluso |
| **Q-16** | Il giocatore può scegliere/inserire il seed? | Design | Seed casuale; inserimento opzionale (O) |
| **Q-17** | Si mostrano orologio/statistiche di gioco al giocatore? | UI, tono | Statistiche discrete nell'Archivio; nessun timer visibile |
| **Q-18** | Export/import manuale dei salvataggi? | Salvataggio | Opzionale (O) |
| **Q-19** | **Politica di compatibilità** delle partite tra versioni con modifiche alla generazione (congelare i chunk visitati oppure versionare)? | T-03, R-11 | Nessuna modifica alla generazione dopo il rilascio senza `gen_version` |
| **Q-20** | Le **varianti di racconto** legate al seed sono desiderabili (post-lancio)? | Narrativa | No: la storia non cambia con il seed |

---

## 9. Contraddizioni e tensioni individuate nel concept

Analisi del concept: dove due requisiti confermati entrano in tensione, **come sono stati trattati** (con proposta, non decisione definitiva).

| ID | Tensione | Trattamento (proposta) |
|---|---|---|
| **CX-01** | Il tempo si ferma in base [C-31], ma la base ha macchinari di produzione | **Lavorazioni istantanee** [P-16] e `GameClock` unico [P-43] |
| **CX-02** | «Reperti importanti protetti» [C-20] vs «zaino lasciato alla morte con tutto il contenuto» [C-18] | **Oggetti chiave fuori zaino**, conoscenza registrata all'Archivio [P-12]; i reperti fisici *possono* andare nello zaino (recuperabile) |
| **CX-03** | Generazione **deterministica** [C-12] vs difficoltà modificabile in corsa (quantità risorse) [C-33] | Difficoltà **solo runtime** [P-18]; resa per colpo, non quantità generata |
| **CX-04** | Contenuti narrativi **controllati** vs **procedurale** [C-12][C-07] | **World Plan** con ancore autoriali [P-04]; validazione dei beat |
| **CX-05** | Mutazioni **irreversibili** [C-09] vs persistenza + passaggi sempre percorribili [C-26] | Stati di mondo salvati nel delta; ogni stato validato; **stanze mutevoli** [P-24] |
| **CX-06** | «Ambienti apparentemente mutevoli» [C-09] vs **mappa affidabile** [C-25] | La mappa **memorizza ciò che il giocatore ha visto** [P-10]; collegamenti/stazioni sempre accurati |
| **CX-07** | Vista top-down [C-03] vs **mappa multilivello con livelli sovrapposti** e rampe automatiche [C-25][C-26] | **Livelli come piani 2D separati**, un solo livello attivo [P-03] |
| **CX-08** | «Pochi dialoghi» [C-07] vs comunicazioni radio e presenze | **Nessun NPC vivo in scena**, voci mediate [P-26] |
| **CX-09** | «Nessun navigatore» [C-25] vs scanner geologico [C-25] | Lo scanner rivela cavità/anomalie, **non** percorsi; Piste senza waypoint [P-42] |
| **CX-10** | Conseguenze ambientali alla morte [C-18] vs **recupero non impossibile** | **Regola di recuperabilità**: verifica di raggiungibilità dello zaino e riduzione della conseguenza |
| **CX-11** | Energia unica per lampada e dispositivi [C-16] → rischio buio totale e softlock | **Luce di emergenza** [P-14] |
| **CX-12** | Sovraccarico fino al 125% [C-20] vs recupero di zaini di grande peso | Raccolta **parziale**; il resto resta nello zaino |
| **CX-13** | Scavo e estrazione distinti [C-13] ma i depositi sono nelle pareti | Deposito come **overlay**; scavare un deposito intatto riduce la resa [P-35] |
| **CX-14** | Scontri **evitabili** [C-19] vs creature che presidiano luoghi narrativi | **Nessuno scontro obbligatorio**; ogni incontro con ≥2 soluzioni [P-41] |
| **CX-15** | «Nessun evento a app chiusa» [C-31] vs Android che chiude i processi | Autosave su pausa; pausa automatica [P-28] |
| **CX-16** | Passaggi **unidirezionali** [C-26] vs **no softlock** | **Regola del ritorno** [P-30]; stazioni e anelli |
| **CX-17** | Durata **20–30 h** [C-30] vs risorse limitate | Piano B; durata indicativa da validare (R-01) |
| **CX-18** | Pixel art **dettagliata** [C-03] vs leggibilità su schermi portrait | Risoluzione logica a scala intera + UI nativa [P-01][P-02]; verifica T-06 |
| **CX-19** | Commercio [C-15] senza controparte in un luogo isolato [C-06] | Baratto con terminale [P-17]; controparte non definita [N-15] |
| **CX-20** | Mutazioni irreversibili [C-09] vs protagonista non combattente | Mutazioni del protagonista **da decidere** (Q-09) |
| **CX-21** | Progressione tecnologica per superare ostacoli [C-15] vs percorsi alternativi e raggiungibilità dei beat | **Antecedente**, **permanenti**, alternative [P-30] |
| **CX-22** | Tempo fermo in inventario/mappa [C-31] consente «pausa tattica» durante i pericoli | Accettata (single-player); i pericoli hanno telegraph e conseguenze |
| **CX-23** | Audio come informazione [C-29] vs suoni senza provenienza e accessibilità [C-34] | **Indicatori visivi anche per suoni fantasma** (parità) |
| **CX-24** | Gore esplicito [C-09] vs classificazione/accessibilità | **Filtro di intensità** [P-27] |

---

## 10. Processo di aggiornamento del registro

1. Ogni decisione nuova riceve un ID e lo stato `Da approvare` finché non è approvata.
2. L'approvazione registra **data**, **approvatore** e **versione dei documenti** da aggiornare.
3. Quando una proposta è approvata, i documenti **non** vengono riscritti ovunque: si **cambia solo il tag** (`[P-nn]` → `[C-nn]`) dove opportuno, mantenendo gli ID.
4. Se una proposta è respinta, si segue la colonna *Impatto* e si aggiornano i documenti interessati nella stessa sessione.
5. Ogni milestone chiude con una **revisione del registro** (decisioni prese, parametri tarati, rischi chiusi).
6. **Nessuna ipotesi [I] o proposta [P] può essere citata come requisito** in un task di sviluppo.
