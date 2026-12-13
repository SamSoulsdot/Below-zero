# BELOW ZERO — Narrative Design

> Versione 0.2 — baseline (2026-12-13). Le decisioni sono tracciate in `OPEN_QUESTIONS.md`; il tag `[P-nn]` indica una scelta di progetto con stato di valutazione nel registro (non più «proposta non esaminata»).
> Legenda tag identica al GDD: **[C-nn]** confermato · **[P-nn]** proposta · **[I-nn]** ipotesi di lavoro · **[N-nn]** slot narrativo volutamente non definito · **[B-nn]** da bilanciare. Registro completo in `OPEN_QUESTIONS.md`.

---

## 0. Regola zero: ciò che questo documento NON stabilisce

**Questo documento non definisce la natura dell'anomalia, del segnale o dell'evento iniziale.** [C-08]

Definisce invece: la **struttura** del mistero, le **domande** che il giocatore si pone, il **ritmo** con cui si pongono, il **formato** degli indizi, i **vincoli** a cui ogni indizio deve obbedire per non pregiudicare la verità, i **tipi** di orrore e di scoperta. Tutte le «verità» sono **slot** (§2) da riempire solo dopo approvazione.

**Ogni esempio di scena, documento o evento in questo file è un *pattern* illustrativo, non canone.** Un esempio diventa canone solo se promosso esplicitamente in `OPEN_QUESTIONS.md`.

### 0.1 Come evitare di definire la verità per accidente

Tre regole di scrittura, applicate a ogni contenuto:

1. **Regola della compatibilità multipla.** Ogni indizio deve essere coerente con **almeno due** famiglie interpretative di lavoro (§2.2) fino al *Gate di verità* (§3.4). Se un indizio le elimina tutte tranne una, non può essere scritto prima del gate.
2. **Regola dell'osservatore.** I contenuti sono sempre filtrati da una fonte con punto di vista, memoria e strumenti limitati (un tecnico, un medico, un sensore). Nessuna voce onnisciente, nessun «narratore».
3. **Regola dell'asimmetria.** Ogni risposta ottenuta genera almeno una domanda nuova più interessante della precedente.

---

## 1. Premessa e tono

### 1.1 Premessa [C-06]

Il protagonista è un tecnico specializzato in attrezzature minerarie e scientifiche, membro di una spedizione sotterranea. A seguito di un evento misterioso la spedizione perde ogni contatto con la superficie. Il protagonista resta senza contatti con la superficie e senza rifornimenti automatici. **Primo obiettivo**: ripristinare le comunicazioni e capire cosa è successo. Progressivamente emerge che il problema è molto più profondo.

### 1.2 Tono

- **Isolamento freddo** prima, **inquietudine crescente** poi, **orrore viscerale** al culmine, **vertigine epistemica** nel finale.
- Linguaggio tecnico, sobrio, quotidiano: gli orrori sono più forti quando descritti con distacco professionale.
- Umanità nei dettagli (biglietti, abitudini, oggetti personali), mai melodramma.
- Silenzio come strumento: il gioco *non spiega*; mostra e lascia lavorare il dubbio.
- **Registro**: investigativo-scientifico con deriva percettiva. Non è lovecraftiano pomposo, non è slasher.

### 1.3 Le tre promesse narrative

1. **Ogni scoperta cambia leggermente il significato delle precedenti.**
2. **Il giocatore costruisce le proprie ipotesi e il gioco non le giudica** (Bacheca delle ipotesi, [P-25]).
3. **Il mistero non viene mai «risolto» da un monologo**: si arriva a una comprensione parziale, scelta e sofferta.

---

## 2. Struttura del mistero (senza la verità)

### 2.1 Slot narrativi

Gli elementi di fondo sono dichiarati come **slot non assegnati**. Gli autori progettano attorno a questi vuoti.

| ID | Slot | Stato | Vincoli sull'eventuale assegnazione |
|---|---|---|---|
| N-01 | Natura dell'anomalia | **Non definito** | Deve restare plausibile in ≥2 famiglie fino al Gate di verità |
| N-02 | Natura (ed esistenza) del «segnale» citato nel concept | **Non definito** | Il concept lo cita senza definirlo: non si assume che esista come entità |
| N-03 | Evento iniziale (cosa è accaduto alla spedizione) | **Non definito** | Deve spiegare la perdita di contatto senza escludere le altre ipotesi |
| N-04 | Destino dei membri della spedizione | **Non definito** | Il body horror e il dubbio sui sopravvissuti devono restare compatibili |
| N-05 | Origine delle strutture artificiali (Zona sconosciuta) | **Non definito** | Non può essere svelata prima dell'Atto V |
| N-06 | Relazione tra biologia e anomalia (causa/effetto/sintomo) | **Non definito** | Il giocatore deve poter sostenere più letture |
| N-07 | Affidabilità della percezione del protagonista | **Non definito** | Il gioco non dichiara mai «era tutto un'allucinazione» né «era tutto reale» |
| N-08 | Ruolo del protagonista rispetto al mistero (casuale/non casuale) | **Non definito** | Nessun «prescelto» né «testimone neutro» assunti |
| N-09 | Esito del finale principale | **Non definito** | Struttura di gioco definita (§11); contenuto da approvare |
| N-10 | Rivelazioni del post-game | **Non definito** | Non devono chiudere ciò che il finale lascia aperto, a meno di approvazione |
| N-11 | Esito del ripristino delle comunicazioni | **Non definito** | Deve riorientare l'obiettivo da «farsi sentire» a «capire» |
| N-12 | Natura delle «presenze ambigue» | **Non definito** | Compatibili con creatura, anomalia, percezione, altro |
| N-13 | Stato e identità della superficie | **Non definito** | La superficie non deve essere né «distrutta» né «normale» per default |
| N-14 | Cronologia reale (da quanto tempo è sotto la spedizione) | **Non definito** | La cronologia può essere incoerente per design (§5.4) |
| N-15 | Controparte del commercio/scambio e dei rifornimenti | **Non definito** | Può essere un indizio, non deve richiedere risposta |

**Regola**: nel Writer's Bible interno (privato; posizione, custodia e accesso dell'operatore AI da decidere: Q-23), ogni documento riporta per ogni slot a quali ipotesi è compatibile (§2.3). Finché il Gate di verità non è passato, nessun documento può essere *incompatibile* con più di una famiglia.

### 2.2 Famiglie interpretative di lavoro [I-01]

**Strumento di scrittura, non canone.** Servono a testare che gli indizi restino ambigui. Etichette provvisorie:

| Famiglia | Idea di lavoro (generica) |
|---|---|
| **H-BIO** | L'origine del problema è principalmente biologica/ecologica |
| **H-ART** | L'origine del problema è principalmente artificiale/tecnologica/strutturale |
| **H-PERC** | L'origine del problema è principalmente percettiva/cognitiva (il problema è anche *in chi guarda*) |
| **H-ALT** | Una spiegazione che non appartiene a nessuna delle precedenti |

Le famiglie **non sono ipotesi che il gioco offre al giocatore**: sono bussole per gli scrittori. Le *schede-ipotesi* della Bacheca (§5.8) sono formulate in modo diverso, in linguaggio da personaggio, e **non corrispondono 1:1** alle famiglie.

### 2.3 Test di compatibilità (per ogni contenuto)

Ogni documento/scena viene valutato con una griglia: `[H-BIO] [H-ART] [H-PERC] [H-ALT]` ∈ {coerente, neutro, incoerente}. Criteri:

- **Prima del Gate di verità**: almeno 2 «coerente» e **nessun «incoerente» non intenzionale**; ogni «incoerente» deve essere deliberato e documentato (es. «esclude H-X temporaneamente per la durata di un depistaggio»).
- Ogni contraddizione tra fonti ha uno **stato dichiarato nel Writer's Bible** (§5.5).

### 2.4 Domande drammatiche (misteri principali)

Il giocatore si pone, in quest'ordine approssimativo, le seguenti domande. **Sono domande, non risposte.**

| ID | Domanda | Atto di emersione | Tipo di risposta attesa |
|---|---|---|---|
| **DQ-1** | Cos'è successo alla spedizione? | Prologo | Parziale, dispersa |
| **DQ-2** | Perché le comunicazioni non tornano? | Prologo–Atto I | Parziale, poi riformulata |
| **DQ-3** | Dove sono gli altri? Cosa ne è stato? | Atto I | Frammentaria, dolorosa |
| **DQ-4** | Le creature sono ciò che sembrano? | Atto II–III | Ambigua |
| **DQ-5** | Posso fidarmi di ciò che vedo, sento, leggo? | Atto II–IV | Mai chiusa |
| **DQ-6** | La miniera è naturale? | Atto III–IV | Messa in dubbio o riformulata nell'Atto V (in che modo: N-05) |
| **DQ-7** | Cosa c'è laggiù e perché non dovrebbe esistere? | Atto V | Asintotica (si avvicina, non si esaurisce) |
| **DQ-8** | Cosa significa tutto questo per me/la superficie? | Finale | Scelta e conseguenza |

### 2.5 Misteri secondari

**Locali, opzionali, auto-conclusivi o volutamente irrisolti.** Nessuno deve essere necessario per completare la storia, ognuno deve alimentare il tono. Categorie (con **pattern di esempio non canonici**):

| Categoria | Pattern illustrativo (non canone) |
|---|---|
| **Stanze incongruenti** | Una stanza chiusa dall'interno dove non c'è nulla di rotto |
| **Registri incoerenti** | Un elenco turni con una voce che non si ritrova in nessun altro documento |
| **Oggetti personali** | Un oggetto caro lasciato in un luogo impossibile da raggiungere senza equipaggiamento |
| **Tracce di metodo** | Tracce di scavo fatte da qualcuno che sapeva dove andare |
| **Suoni** | Una frequenza che compare in più luoghi, sempre prima di un evento |
| **Strutture** | Un macchinario integrato nel tessuto in un modo che non può essere accidentale |
| **Vuoti** | Un luogo dove ci si aspetta di trovare qualcosa e non c'è nulla |

Obiettivo: ≈25–35 misteri secondari nell'intero gioco [P-38].

---

## 3. Struttura narrativa

### 3.1 Struttura a atti ([P-37], ratificata dal proprietario il 2026-12-13)

Semi-aperta [C-07]: **eventi principali prestabiliti** (beat), **libertà nell'ordine delle scoperte** all'interno di ciascun atto e tra aree opzionali. Gli atti coincidono con le regioni **solo come riferimento organizzativo, non come vincolo narrativo**; la narrazione *sovrappone* gli atti attraverso indizi anticipatori.

| Atto | Regione | Registro tonale (etichetta) | Obiettivo del giocatore | Obiettivo reale della struttura |
|---|---|---|---|---|
| **0 — Prologo** | Base | Quiete rotta | Capire dove siamo, riparare le comunicazioni | Insegnare i sistemi, piantare DQ-1/DQ-2 |
| **I** | Crosta | **Assenza** | Raggiungere i componenti per ripristinare il collegamento; trovare tracce | Insediare l'ordinario perché possa incrinarsi; DQ-3 |
| **II** | Cristalline | **Interferenza** | Ripristinare/estendere il collegamento; capire cosa disturba | Prime anomalie fisiche; esito delle comunicazioni (N-11); DQ-4 |
| **III** | Falda | **Pressione** | Scendere, seguendo le tracce lasciate | Isolamento, informazione corrotta, memoria; DQ-5 |
| **IV** | Ecosistema profondo | **Crescita** | Attraversare/capire un ambiente vivo | Body horror al culmine; DQ-4 e DQ-6 si intrecciano |
| **V** | Zona sconosciuta | **Struttura** | Raggiungere ciò che c'è sotto | Rovesciamento delle certezze; DQ-7 |
| **Finale** | Zona sconosciuta | Soglia | Scegliere come finire | Esito (N-09) |
| **Post-game** | Tutte | Eco | Esplorare e interpretare | Approfondire senza chiudere (N-10) |

*(I «registri tonali» sono scelte di atmosfera, non rivelazioni.)*

### 3.2 Beat principali (struttura, non contenuto)

Ogni beat ha: **funzione**, **condizione di innesco**, **vincoli di contenuto**. I **beat obbligatori** (M) sono prestabiliti; gli **opzionali** (O) arricchiscono.

| ID | Beat | Tipo | Funzione | Vincoli di contenuto |
|---|---|---|---|---|
| **B0.1** | Risveglio e quiete rotta | M | Orientare, fissare il tono | Nessuna spiegazione |
| **B0.2** | Primo tentativo di contatto | M | Fissare DQ-2 | L'esito non è ottenere risposta |
| **B1.1** | Prime tracce della spedizione | M | Rendere reale l'assenza (DQ-3) | Normalità apparente, indizi minimi |
| **B1.2** | Primo evento anomalo discreto | M | Piantare il sospetto | Ambiguo (guasto/suggestione/altro) |
| **B1.3** | Componenti recuperati / collegamento riparato | M | Chiudere l'atto con un successo ambiguo | Esito → N-11 (G-N2, non anticipato prima di G3); **non** risolve DQ-2; multi-compatibile e riscrivibile dopo la closed beta [P-37] |
| **B2.1** | Riformulazione dell'obiettivo | M | Da «farsi sentire» a «capire» | Nessuna rivelazione, solo cambio di domanda |
| **B2.2** | Prima contraddizione tra fonti | M | Insegnare il dubbio | Contraddizione *risolvibile in due modi* |
| **B2.3** | Primo fenomeno fisico non spiegabile | M | Lasciare la «fisica normale» | Compatibile con ≥2 famiglie |
| **B3.1** | Passaggio alla verticalità ostile | M | Isolamento | — |
| **B3.2** | Documento corrotto / informazione mancante | M | Memoria e perdita | Il «vuoto» è un indizio |
| **B3.3** | Incontro con tracce umane (l'età delle tracce resta in compatibilità multipla, N-04/N-14) | M | Alzare la posta (DQ-3) | Non rivela lo stato dei membri |
| **B4.1** | Prima esposizione di body horror integrato | M | Tono dell'Atto IV | Funzione narrativa dichiarata |
| **B4.2** | Incontro con una «presenza» ambigua | M | Scuotere DQ-4/DQ-5 | N-12 resta aperto |
| **B4.3** | Messa in discussione della certezza sulla natura della miniera | M | Avviare DQ-6 | **Non** definisce la verità |
| **B5.1** | Ingresso in strutture artificiali | M | Cambiare registro e scala | N-05 resta aperto |
| **B5.2** | Soglia (punto di non ritorno avvisato) | M | Dare al giocatore la scelta di prepararsi | Avviso chiaro, nessuna perdita irreversibile |
| **BF.1** | Climax giocato | M | Mettere in gioco le meccaniche apprese | Esito → N-09 |
| **BF.2** | Epilogo | M | Chiusura sobria | Non spiega; lascia il dubbio |
| **BP.n** | Beat post-game | O | Approfondire senza chiudere | N-10 |

**Beat opzionali** (O): ≈3–5 per regione (scene, tracce, richiami), definiti nel Writer's Bible.

### 3.3 Libertà e controllo dell'ordine

- Le scoperte non sono lineari: i documenti di un atto possono essere trovati in qualsiasi ordine; **ogni documento è scritto per funzionare in isolamento e in combinazione**.
- I beat obbligatori seguono un **ordine parziale** (DAG): `B1.1 → B1.2 → B1.3 → B2.1 → …`; i beat opzionali sono liberi.
- **Gate di accesso**: le regioni si aprono per **strumenti e scoperte**, non per tempo (regola dell'antecedente, GDD §4.4).
- **Backtracking**: la nuova conoscenza cambia il significato delle aree già visitate (stati alternativi: §7.4).
- **Controllabilità vs procedurale**: i beat obbligatori sono **ancorati** a nodi autoriali del plan (set piece/moduli), mai a posizioni casuali (§10).

### 3.4 Gate narrativi (di produzione)

| Gate | Quando | Cosa deve essere deciso |
|---|---|---|
| **G-N1** | Prima dell'Atto I completo | Tono, formato dei documenti, lessico, stile; nome progetto interno (Q-02, Q-03) |
| **G-N2** | Prima dell'Atto II completo | Esito N-11 (l'esito delle comunicazioni) e, se serve, N-15 — *non* la natura dell'anomalia |
| **G-N3 «Gate di verità»** | **Prima di scrivere i contenuti definitivi dell'Atto IV** (e idealmente dell'Atto III) | Approvazione di N-01, N-02, N-03, N-04, N-06, N-14 (almeno come verità *interna* del Writer's Bible, mai mostrata per intero) |
| **G-N4** | Prima dell'Atto V | N-05, N-12, N-13 |
| **G-N5** | Prima del finale | N-07, N-08, N-09 |

*Raccomandazione*: il Gate di verità va superato **prima** della produzione dell'Atto III. Finora si scrive in compatibilità multipla; dopo, si può selezionare e potenziare indizi coerenti con la verità scelta, mantenendo l'ambiguità voluta verso il giocatore.

---

## 4. Progressione delle rivelazioni

### 4.1 Livelli di rivelazione (R)

Ogni livello è definito come **tipo di consapevolezza del giocatore**, non come fatto del mondo.

| Livello | Consapevolezza del giocatore | Atto principale | Indizio «sentinella» (pattern) |
|---|---|---|---|
| **R0** | «Qualcosa è andato storto» (guasto, incidente) | 0–I | Danni apparenti, assenza |
| **R1** | «Non è stato solo un incidente tecnico» | I–II | Un dettaglio che non torna |
| **R2** | «La spedizione era legata a qualcosa di cui non conosco la natura» | II | Documenti con scopi non dichiarati |
| **R3** | «I fenomeni non sono solo geologici» | II–III | Prima anomalia fisica non spiegabile |
| **R4** | «Non posso fidarmi del tutto di ciò che percepisco/leggo» | III–IV | Contraddizioni, differenze di mappa, oggetti spostati |
| **R5** | «La miniera/ciò che c'è sotto non è ciò che pensavo» | IV–V | Struttura che sconfessa un'ipotesi consolidata |
| **R6** | «Devo scegliere sapendo di non sapere tutto» | Finale | Dilemma giocato, non detto |

Il giocatore **non arriva mai a una certezza**, arriva a **una posizione**.

### 4.2 Distribuzione per regione

| Regione | Livelli R coperti | Densità tipica (per ora di gioco) |
|---|---|---|
| Crosta | R0 → R1 | 4–5 documenti, 1 scena maggiore, 1 anomalia discreta |
| Cristalline | R1 → R3 | 4–5 documenti, 1–2 scene, 1–2 fenomeni |
| Falda | R2 → R4 | 3–4 documenti (più corrotti/mancanti), 1–2 scene |
| Ecosistema | R3 → R5 | 3–4 documenti, 2 scene body horror |
| Zona sconosciuta | R4 → R6 | 4–5 documenti, scene strutturali, presenze |

### 4.3 Anticipazioni e ritorni

- **Foreshadowing**: ogni regione contiene almeno 2 elementi che *acquistano senso* solo più tardi (cercando l'ambiguità multipla, §0.1).
- **Ritorni**: aree già visitate possono presentare *stati alternativi* attivati da beat (§7.4), mai per sorpresa non leggibile.

### 4.4 Ritmo informativo

Obiettivo di design **in media sulla regione, non per ogni spedizione**: ≈1 nuovo frammento significativo ogni 5–8 minuti di esplorazione [B-09], ≈1 domanda *nuova* ogni 2–3 risposte parziali.

---

## 5. Narrazione ambientale, documenti e reperti

### 5.1 Principi [C-07]

1. **Mostrare prima di dire.** Una scena vale più di un log.
2. **Il documento è un oggetto con voce.** Ha autore, scopo, linguaggio, errori.
3. **Niente info-dump.** Max 150 parole per documento; i testi lunghi sono spezzati in frammenti recuperabili in ordine libero.
4. **Ogni luogo ha una storia leggibile in 10 secondi** (cosa è successo qui) e una in 2 minuti (cosa significa).
5. **Poco dialogo, nessuna cutscene lunga** [C-07]. **Nessun NPC vivo o dialogante è previsto**, nemmeno dopo G-N3 [P-26, ratificata]: la decisione può essere riaperta in futuro ma non è contenuto pianificato. Le «voci» sono radio, registrazioni (testuali), terminali, messaggi. **Sono consentite comunicazioni a due vie con una sorgente anonima**, la cui natura **resta non definita e non rivelata**: la sorgente **non è un NPC**, il canale **non risolve DQ-2** né **anticipa N-11**, e N-02, N-04, N-11, N-13, N-15 restano non definiti. Il vincolo non decide il destino dei membri (N-04) né esclude figure ambigue non dialoganti.

### 5.2 Tipologie di documenti

| Tipo | Fonte | Funzione narrativa |
|---|---|---|
| **Log di terminale** | Sistema/personale | Cronologia, gerarchia, tecnicismi |
| **Appunti manoscritti** | Persona | Intimità, errori, ansia |
| **Rapporto scientifico** | Laboratorio | Dati, tono neutro, lacune |
| **Registro strumenti** | Sensore | Letture anomale |
| **Comunicazioni radio (testo)** | Persona/sistema | Urgenza, interferenza |
| **Etichette di campione** | Laboratorio | Mini-indizi |
| **Schemi/mappe annotate** | Persona | Spazio e intenzione |
| **Graffiti/incisioni** | Ignoto | Ambiguità |
| **Immagini pixel (foto, schemi)** | Archivio | Prove visive deboli |

### 5.3 Struttura di un documento (scheda autoriale)

`ID · tipo · autore (punto di vista) · data interna · regione · beat collegato (se presente) · fonti correlate · stato di contraddizione · griglia di compatibilità (H-BIO/H-ART/H-PERC/H-ALT) · testo ≤150 parole`.

### 5.4 Fonti inaffidabili e cronologia incerta

- Le **date** possono essere incoerenti tra fonti (alcune sono errori, altre indizi): lo stato è dichiarato nel Writer's Bible.
- Le **autorità** possono essere erronee: ogni autore ha un modello mentale limitato (competenza, stress, sonno).
- Il **tempo interno** (N-14) può risultare non lineare, **senza** che nessun documento lo dichiari come tale.

### 5.5 Tassonomia delle contraddizioni

| Tipo | Descrizione | Uso |
|---|---|---|
| **A — Errore umano** | Una fonte ha sbagliato; risolvibile con altra fonte | Insegna a incrociare |
| **B — Divergenza reale** | Due fonti non conciliabili | Insegna il dubbio |
| **C — Rivelatrice** | La contraddizione, interpretata, cambia la lettura | Premia l'attenzione |
| **D — Lacuna** | Un'informazione che dovrebbe esserci non c'è | Evoca assenza |

Ogni contraddizione deve avere nel Writer's Bible un **tipo dichiarato** e, per A e C, la **risoluzione**; per B e D, la **ragione per cui resta irrisolta**.

### 5.6 Tableaux ambientali (pattern illustrativi)

Scene in cui lo spazio racconta: *accampamento abbandonato a metà di un gesto*; *barricata dall'interno / dall'esterno*; *strumenti lasciati in funzione*; *segni ripetuti su più superfici*; *resti in stato non determinabile (morto? trasformato? altro?)*; *macchinari integrati nel tessuto*; *stanza identica ma con un dettaglio cambiato*; *luogo sonoro senza elementi visivi*. **Ogni tableau ha 3 livelli di lettura** (colpo d'occhio, osservazione, comprensione).

### 5.7 Reperti fisici e analisi

- I **reperti** hanno scheda, peso, rarità; i **campioni** sono oggetti analizzabili.
- **Analisi di laboratorio** [GDD §5.19]: il risultato dipende dal **campione** e dagli **strumenti** (livello del laboratorio): analisi iniziali sono **parziali**; riesaminare con strumenti migliori **può chiarire o complicare**.
- **Analisi in contraddizione** tra campioni diversi è un meccanismo previsto (tipo B/C).
- Le analisi **non dicono mai «cos'è»**; dicono «cosa osserviamo» e «cosa non torna».

### 5.8 Ipotesi del giocatore [P-25]

- **Bacheca delle ipotesi**: schede formulate dai personaggi (non dal sistema), che il giocatore può marcare (plausibile/dubbia/scartata) e collegare a evidenze. **Il gioco non valuta**.
- Le schede compaiono quando sono accumulate evidenze sufficienti: sono *domande scritte*, non risposte.
- Eventuale effetto sul finale o sull'epilogo: **da decidere (Q-10)**; per default nessun effetto.

---

## 6. Creature e minacce

### 6.1 Principio guida [C-09]

Le minacce **sembrano inizialmente biologiche** (creature, mutazioni, ecosistemi anomali) e **progressivamente mettono in dubbio la natura di ciò che il giocatore osserva**. Il giocatore perde progressivamente la certezza di distinguere biologico / percettivo / altro.

### 6.2 Fasi della natura delle minacce

*(Tabella di lavoro **non canonica** [I-03]: etichette provvisorie, non rivelazioni.)*

| Fase | Regione | Natura apparente | Dubbio introdotto |
|---|---|---|---|
| **1** | Crosta | Fauna e muffe: «piccoli problemi biologici» | Nulla è davvero fuori dalla norma (ma qualcosa è fuori posto) |
| **2** | Cristalline | Creature reattive a luce/suono; fenomeni fisici | Il comportamento sembra *informato* |
| **3** | Falda | Creature d'acqua; presenze fugaci | Cosa è creatura e cosa è percezione? |
| **4** | Ecosistema | Organismi, tessuti integrati, figure deformate | Biologia il cui rapporto con la miniera resta aperto (N-06) |
| **5** | Zona sconosciuta | Apparati, presenze ambigue | Cos'è reale, cos'è ricordato, cos'è inteso? |

### 6.3 Contratto di leggibilità (applicato a ogni creatura)

Silhouette riconoscibile · firma sonora unica · telegraph ≥0,5 s · debolezza/contromisura · modo di evitarla · ruolo narrativo dichiarato · stato di persistenza. Se una creatura non ha un ruolo narrativo, **non entra nel gioco** (se non come fauna d'atmosfera innocua).

### 6.4 Bestiario di lavoro (etichette provvisorie, **non canone** [I-03])

| Creatura / minaccia | Regione | Comportamento (sintesi) | Funzione narrativa | Evasione |
|---|---|---|---|---|
| **Roditore di galleria** | 1 | Fuggono dalla luce, rosicchiano cavi | Fauna d'atmosfera; ordinarietà *quasi* perfetta | Indifferenti |
| **Strisciante del soffitto** | 1 | Imboscata dalla roccia/crepe (rumore di raschio) | Insegna a *ascoltare* | Luce, non fermarsi sotto crepe |
| **Colonia fungina** | 1–2 | Statica, spore, sigilla passaggi | Primo segno di biologia integrata | Aggirare, fiamme (opz.), maschera |
| **Risonante** | 2 | Attratto dal suono, cristalli che amplificano | Insegna il rumore come meccanica | Silenzio, distrazione |
| **Fototropo** | 2 | Attratto dalla luce | Inversione delle regole di luce | Spegnere/ridurre luce |
| **Eco** | 2–3 | Fenomeno acustico che *risponde* | Primo dubbio percettivo | Ignorare/riconoscere |
| **Cacciatore di corrente** | 3 | Imboscata in acqua | Pericolo d'acqua leggibile | Stare fuori dall'acqua |
| **Pallido** | 3 | Cieco, caccia il rumore | Tensione silenziosa | Silenzio, trappole |
| **Figura sommersa** | 3 | Immobile, ambigua (resto? presenza?) | Dubbio su chi sia stato | Non guardarla / guardarla |
| **Tessuto vivo** | 4 | Si espande, sigilla, reagisce alla luce | Ambiente come organismo | Luce, tagli |
| **Figura deformata** *(pattern non canonico [I-03])* | 4 | Imita gesti di lavoro | Dubbio sulla spedizione (N-04) | Distrazione, evasione |
| **Nidiata** | 4 | Sciame piccolo | Pressione | Luce, aree strette |
| **Presenza ambigua** | 4–5 | Ai margini della luce, non attaccabile | N-12 (aperto) | Non applicabile / osservare |
| **Apparato attivo** | 5 | Struttura che reagisce | Ambiente come agente (N-05) | Studio del pattern |
| **Grande Presenza** | 4–5 | Set piece (non combattibile) | Scala e stupore | Evasione scriptata |

**Nota**: i nomi sono segnaposto per la produzione; nessuna etichetta qui costituisce lore.

### 6.5 Mutazioni

- **Progressive e irreversibili** [C-09] a livello di *mondo*: stati salvati nel delta (una stanza può infettarsi progressivamente: tessuto crescente, 3 fasi).
- Le mutazioni **non** vengono mai usate come semplice decorazione: ogni stadio è una *informazione* (cosa cresce, dove, perché lì).
- **Mutazioni del protagonista**: **meccanica chiusa** (Q-09):  nessun malus meccanico permanente; solo segni narrativi/percettivi cosmetici coerenti con N-07.

---

## 7. Body horror e horror psicologico

### 7.1 Principi del body horror [C-09][C-10]

- **Funzionale**: ogni manifestazione informa o inquieta *con uno scopo* (indica una relazione, una trasformazione, un'assenza).
- **Integrato nell'ambiente**: tessuti, membrane, escrescenze su pareti e macchinari; anatomie innaturali non gratuite.
- **Graduale**: non scioccare prima di aver costruito la norma.
- **Esplicito quando serve**: scene viscerali **funzionali** (§7.3). Con **filtro d'intensità** (Esplicito default / Attenuato) per accessibilità e store [P-27].

### 7.2 Scala di intensità del body horror

| Livello | Descrizione | Dove |
|---|---|---|
| **L1 — Indizio** | Una macchia, un tessuto sospetto | Crosta |
| **L2 — Alterazione** | Strutture che non dovrebbero essere vive | Cristalline–Falda |
| **L3 — Integrazione** | Biologia che fa parte di macchinari/pareti | Ecosistema |
| **L4 — Anatomia esposta** | Resti, trasformazioni, scene viscerali **narrative** | Ecosistema |
| **L5 — Soglia** | Una scena che non si dimentica e *cambia la lettura* | Atto IV/V, non più di 3 in tutto il gioco |

**Regola dei 3 L5**: i momenti estremi sono pochi, preparati e *memorabili*.

### 7.3 Test di funzione del gore

Per ogni scena viscerale: *«Cosa impara il giocatore da questa immagine che non potrebbe imparare altrimenti?»* Se la risposta è vuota, la scena si riduce o si rimuove.

### 7.4 Horror psicologico [C-09]

Strumenti, tutti sotto i guardrail del GDD §5.12:

| Strumento | Descrizione | Garanzie |
|---|---|---|
| **Isolamento** | Silenzio, distanze, assenza di voci | Mai senza ancoraggio ludico |
| **Suoni senza provenienza** | Rumori spazializzati in modo ambiguo | Hanno indicatori visivi di accessibilità |
| **Sensazione di essere osservati** | Sagome ai bordi della luce, oggetti spostati | Mai danno diretto senza telegraph |
| **Ambienti mutevoli** [P-24] | Stanze con stati alternativi persistenti e validati | La mappa può mostrare la differenza; i percorsi critici restano percorribili |
| **Presenze ambigue** | Non attaccabili, ambigue | N-12 aperto |
| **Informazioni contraddittorie** | Tassonomia A–D (§5.5) | Stato dichiarato |
| **Alterazioni percettive** | Distorsioni brevi di luce/audio/HUD cosmetico | HUD critico non mente; riducibili |

### 7.5 Perdita progressiva della certezza (progressione)

| Fase | Dubbio |
|---|---|
| 1 | «Forse ho bisogno di una pausa» |
| 2 | «Forse il sensore è guasto» |
| 3 | «Questo documento non può essere vero» |
| 4 | «Questa stanza è diversa» |
| 5 | «Io non sono in grado di sapere cosa sia diverso» |

---

## 8. Eventi narrativi

### 8.1 Classi di eventi

| Classe | Descrizione | Garanzia |
|---|---|---|
| **M — Obbligatori (beat)** | Eventi principali prestabiliti (§3.2) | Ancorati a nodi autoriali raggiungibili |
| **T — Innescati** | Reazioni a scoperte, strumenti, luoghi (trigger) | Condizioni esplicite |
| **A — Ambientali** | Eventi di atmosfera dal direttore di tensione | Guardrail del GDD §5.12 |
| **S — Scoperta** | Scene, documenti, tableaux | Posizione deterministica |
| **P — Persistenti** | Cambiamenti di mondo permanenti | Salvati nel delta |

### 8.2 Struttura tecnica di un beat

Sintesi (dettagli in `TECHNICAL_DESIGN.md` §13): `ID · condizioni (flag, regione, oggetto, strumento, tempo di spedizione) · effetti (flag, spawn, audio, sblocchi, stati alternativi) · priorità · ripetibilità · note di accessibilità`.

### 8.3 Eventi iniziali (pattern per la vertical slice, non canone)

Per la vertical slice (`DEVELOPMENT_ROADMAP.md` §5) servono: **1 evento horror** (suono + presenza ambigua) e **1 scoperta narrativa** (terminale/oggetto con contraddizione di tipo B, compatibile con ≥2 famiglie). Dettagli in §12.

### 8.4 Eventi persistenti

Le mutazioni, le strutture attivate e le creature uniche eliminate sono *eventi persistenti*: ogni evento ha il suo **stato di mondo** salvato; nessun evento si ripete a meno che previsto.

---

## 9. Ritmo e tensione

### 9.1 Il ritmo dell'esperienza

| Livello | Struttura |
|---|---|
| **Sessione (10–25 min)** | Almeno una *fonte di interesse* (scoperta, presagio o inquietudine), un momento di tensione, un respiro. **Non** è obbligatoria una scoperta significativa: alcune esplorazioni lasciano solo incertezza e anticipazione |
| **Spedizione (15–30 min)** | Orientamento → progressione → incontro → fonte di interesse (scoperta, presagio o sola inquietudine) → rientro |
| **Regione (3–7 h)** | Arrivo (curiosità) → deriva (inquietudine) → set piece → decompressione → rilancio |
| **Campagna (20–30 h)** | Quiete → inquietudine → orrore → vertigine → scelta |

### 9.2 Curva di tensione

Per regione: `curiosità 20% → inquietudine 40% → picco 60–80% → respiro 30% → rilancio 50%`. **Un picco ogni 8–12 minuti di gioco attivo** [B-09], con *respiri* garantiti da luoghi sicuri (base, stazioni, stanze quiete).

### 9.3 Budget di spavento

| Tipo | Frequenza | Regola |
|---|---|---|
| **Micro-turbamento** (suono, ombra) | Ogni 4–8 min | Mai consecutivi uguali |
| **Evento ambientale** | Ogni 10–15 min | Cooldown 90 s [B-09] |
| **Incontro** | Ogni 8–15 min | Mai obbligatorio |
| **Set piece** | 1–3 per regione | Preparati e unici |
| **Scena L5** | ≤3 totali | Eccezionali |

**Anti-assuefazione**: nessun tipo di spavento è ripetuto >2 volte senza *varianti significative*; l'horror cresce per *significato*, non per volume.

### 9.4 Respiro e sicurezza

Base, stazioni, ambienti quieti: *luoghi di comprensione*. In base, la narrazione può turbare (suoni, ritrovamenti, discrepanze) **senza mai** minacciare il giocatore.

### 9.5 Ritmo del progresso

Un tratto di gioco senza alcuna fonte di interesse (scoperta, presagio, inquietudine, anticipazione) non dovrebbe superare ≈15 minuti; i tratti di sola inquietudine sono ammessi e voluti. Non dovrebbero passare più di ≈90 minuti senza una svolta di struttura (nuovo strumento, nuova area, nuovo evento). Misurato in playtest.

---

## 10. Narrazione e generazione procedurale: come coesistono

**Principio**: la generazione varia *spazio*; la narrativa vive in *ancore*.

1. **Ancore autoriali** (nodi del World Plan): ogni beat obbligatorio e ogni area memorabile è un **modulo autoriale** posizionato dal plan in uno slot di un tipo preciso («nodo di Atto II, a profondità X, adiacente a Y»).
2. **Vincoli di posizionamento**: distanza minima/massima dalla stazione, profondità, regione, assenza di conflitto con altri beat.
3. **Ordine parziale** garantito dal plan (DAG dei beat, §3.3): validazione automatica.
4. **Documenti**: assegnati a **slot di documento** del tipo corretto (terminale, appunto, ecc.) *deterministicamente* da seed + budget (il set di documenti di una regione è fisso; la loro *posizione* varia, non il loro numero né il loro contenuto).
5. **Eventi di tensione**: guidati dal direttore, non dal PCG; non possono consumare né anticipare un beat.
6. **Test**: per ogni seed validato, la **simulazione di progressione** deve raggiungere tutti i beat M e il numero atteso di documenti (≥95% dei documenti raggiungibili senza strumenti opzionali).
7. **Rigiocabilità narrativa**: lo stesso seed produce lo stesso mondo; seed diversi producono **geografie diverse con la stessa storia**. La storia non cambia con il seed (Q-20 chiusa: nessuna variante narrativa legata al seed; Q-16: il seed è solo tecnico).

**Rischio** [R-03]: un generatore che sposta troppo i beat può spezzare il ritmo. Mitigazione: *finestre di posizionamento* ristrette per i beat M (±1 nodo), validazione e test.

---

## 11. Finale e post-game [C-07]

### 11.1 Finale principale (struttura, non esito)

- Il **finale** è **giocato**, non mostrato: usa le meccaniche apprese (luce, suono, scavo, evasione, lettura del terreno).
- **Struttura** [P-37, ratificata]:
  1. **Soglia** (B5.2): punto di non ritorno **avvisato**; il giocatore può prepararsi (equipaggiamento, ritorno alla base per l'ultima volta).
  2. **Discesa finale**: sequenza di aree autoriali con tensione crescente.
  3. **Climax** (BF.1): una situazione interattiva *non combattiva* nella quale le scelte (non le statistiche) determinano l'esito.
  4. **Esito** (N-09): da approvare. Vincolo: non spiega, non chiude ogni dubbio.
  5. **Epilogo** (BF.2): breve; il giocatore torna *nel* mondo.
- **Varianti dell'epilogo**: **ipotesi** [I-04] di piccole variazioni dipendenti dalla *completezza* delle scoperte e/o dalle schede-ipotesi marcate (non da una «morale»). Ipotesi mantenuta, da valutare a G-N5 (Q-10).

### 11.2 Post-game [P-33, ratificata]

Dopo il finale il giocatore **torna alla miniera** in esplorazione libera (**senza seconda campagna**). Struttura:

- Il mondo **riflette** l'esito del finale attraverso **conseguenze ambientali e narrative** (stati di mondo modificati, nuovi suoni, nuove assenze) [N-10]: il *come* non è definito.
- Il post-game **può riprendere alcuni elementi dell'Atto I**, **senza renderli obbligatori**; quali elementi resta da definire (dopo N-09/N-10).
- **Priorità produttiva**: il post-game nel suo insieme è **contenuto secondario e primo elemento sacrificabile** in caso di problemi produttivi.
- **Contenuti**: documenti non trovati, aree opzionali profonde, misteri secondari irrisolti, un *ultimo livello opzionale* che *approfondisce senza chiudere*.
- **Archivio completo**: tutte le schede e le Piste restano consultabili.
- **Nessun new game+** definito (Q-11).
- Il post-game **non introduce meccaniche nuove**: riusa i sistemi per l'ultimo livello di padronanza.

---

## 12. Contenuti per la Vertical Slice (pattern, non canone)

La slice deve dimostrare qualità narrativa con un impegno minimo (vedi `DEVELOPMENT_ROADMAP.md` §5).

| Elemento | Pattern proposto | Vincoli |
|---|---|---|
| **Ambientazione** | Base (stanza di comunicazione) + 2 livelli di Crosta | — |
| **Prologo breve** | Quiete rotta, primo tentativo di contatto fallito | Nessuna spiegazione |
| **Scena ambientale** | Un accampamento abbandonato a metà di un gesto | 3 livelli di lettura |
| **Evento horror** | Suono senza fonte + sagoma al limite della luce + lampada che vacilla | Nessun danno; telegraph; riducibile |
| **Scoperta narrativa** | Un terminale con un log che si contraddice con un appunto trovato in precedenza | Contraddizione di tipo B (compatibile con ≥2 famiglie) |
| **Campione** | Un reperto da portare al laboratorio (opz.) | — |
| **Chiusura** | Ritorno alla base e nuova domanda aperta | Non risolvere DQ-1/DQ-2 |

---

## 13. Regole di scrittura (stile)

1. Frasi brevi, lessico professionale, nessun *purple prose*.
2. Ogni documento ha una **voce riconoscibile**.
3. **Mai spiegare** ciò che l'ambiente ha già mostrato.
4. Mai usare la parola «anomalia» come spiegazione: è un'etichetta usata dai personaggi, non un concetto del gioco.
5. **Evitare cliché lovecraftiani** (nomi antichi, grimori); privilegiare la dimensione tecnica e quotidiana.
6. Le **lingue**: testi in chiavi di localizzazione (`TECHNICAL_DESIGN.md` §5, [P-34]); italiano come lingua primaria, inglese previsto (Q-05).
7. **Protagonista**: nessun nome né genere canonici (Q-02); nei **testi di gioco** si evitano gli accordi di genere; il maschile grammaticale dei documenti di design («il Tecnico», «il protagonista») è un generico non canonico. Segnaposto («il Tecnico», «il Sito», «la Spedizione») non canonici fino a G-N1 (Q-03). I **personaggi** della spedizione (nomi, ruoli, relazioni) saranno definiti nel Writer's Bible *dopo* G-N1; il protagonista non ha nome/genere assunti (Q-02).

---

## 14. Criteri di accettazione narrativi

- **Raggiungibilità**: tutti i beat M sono raggiungibili in tutti i seed validati (test automatico).
- **Compatibilità**: ogni documento passa il test di compatibilità (§2.3) prima del Gate di verità.
- **Ritmo**: in playtest, intervallo mediano tra fonti di interesse ≤10 minuti; nessun segmento >15 minuti senza scoperta, presagio o inquietudine. Le spedizioni «di sola inquietudine» sono accettabili purché non siano più di due consecutive.
- **Dubbio**: ≥70% dei playtester a fine slice formula ≥2 ipotesi *diverse* sulla spedizione.
- **Funzione del gore**: 100% delle scene L4/L5 supera il test di funzione (§7.3).
- **Indipendenza dallo zaino**: nessun contenuto narrativo essenziale richiede il recupero di uno zaino.
- **Leggibilità del testo**: documenti leggibili a dimensione normale con 1 sola mano; versione ingrandita disponibile.
