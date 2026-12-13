# BELOW ZERO — Dossier decisionale per la ratifica di P-26, P-33 e P-37

> **Stato: CHIUSO — ratifiche concluse il 2026-12-13 (v0.2.4).** Le sezioni 0–4 sono il **dossier originale** (stato prima della ratifica, conservato come traccia storica); l'**esito vincolante** è nella sezione 5 e nel registro `OPEN_QUESTIONS.md` §2. Il registro prevale in caso di conflitto.
>
> *Premessa originale:* documento di lavoro per il proprietario, non canone. Redatto sulla baseline v0.2.3 (commit `5891638`); il §5 è stato aggiunto nella v0.2.4. Non modifica nessuna decisione né nessun documento narrativo: le sezioni «Alternative» e «Conseguenze» descrivono **opzioni strutturali**, non contenuti di storia. Nessun slot **N-01…N-15** viene assegnato. Le raccomandazioni sono pareri del responsabile tecnico, **non decisioni prese**.

## 0. Avvertenze preliminari

1. **Numerazione.** Il registro (`OPEN_QUESTIONS.md` §2) assegna: **P-26** = nessun NPC vivo fino a G-N3; **P-33** = struttura del **post-game**; **P-37** = struttura in **atti e struttura del finale giocato**. La richiesta di preparazione di questo dossier attribuiva «finale» a P-33 e «post-game» a P-37: ho seguito il registro (fonte unica). Il contenuto richiesto è comunque coperto: **il finale è nella scheda P-37 (§3)** e **il post-game nella scheda P-33 (§2)**; il rapporto post-game ↔ finale ↔ Atto I è trattato nella scheda P-33 (§2.8) e richiamato in P-37 (§3.8).
2. **Origine delle proposte.** Le tre proposte sono del v0.1 (commit `51aff7c`), scritte dal responsabile tecnico per colmare vuoti del concept; **non** sono decisioni del proprietario. Nel ciclo v0.2 sono state valutate «Approvato con modifiche» e poi, il 2026-12-13, riportate a **«Richiede decisione del proprietario (baseline provvisoria applicata)»**, perché toccano scelte creative fondamentali (C-36).
3. **Cosa significa «baseline provvisoria applicata»:** la documentazione già scritta segue la proposta (con le modifiche indicate), così che il lavoro non si blocchi; **nessun contenuto definitivo** dell'Atto I viene scritto prima della ratifica (scadenza registro §0).
4. **Confini di questo dossier.** Non si decide nulla su N-01…N-15, né sulla natura di anomalia, segnale, evento iniziale, destino dei membri, rapporto biologia/anomalia, percezioni o ruolo del protagonista, esito del finale (N-09) o contenuto del post-game (N-10).

### Mappa delle dipendenze fra le tre proposte

```
P-26 (nessun NPC fino a G-N3) ──► vincola dialoghi/personaggi in Atto 0–III
        │                          (CX-08, N-04, N-11, N-12, N-13, N-15, Q-08, P-17)
P-37 (atti = regioni; finale) ──► definisce DOVE e QUANDO cadono i gate G-N2…G-N5
        │                          e la struttura Soglia→Discesa→Climax→Esito→Epilogo
        ▼
P-33 (post-game) ───────────────► parte dopo il finale di P-37; dipende da N-09 / N-10, Q-10, Q-11
```

---

## 1. Scheda P-26 — Gestione degli NPC (nessun NPC vivo fino a G-N3)

### 1.1 Testo completo della proposta originale (v0.1)
- **Registro v0.1, riga P-26**: «**Nessun NPC vivo in scena**; voci mediate (radio, terminali, registrazioni testuali)» — *Impatto: «Cambia dialoghi e costi»*.
- **NARRATIVE_DESIGN v0.1 §5.1, punto 5**: «Poco dialogo, nessuna cutscene lunga [C-07]. Nessun NPC vivo in scena [P-26]; le «voci» sono radio, registrazioni (testuali), terminali, messaggi.»

### 1.2 Problema che intende risolvere
- C-07 chiede **pochi dialoghi e nessuna lunga cutscene**; C-08 vieta di definire la natura di anomalia, segnale ed evento iniziale senza approvazione.
- Un personaggio vivo e parlante, per il solo fatto di esistere, **risponde a domande aperte**: **N-04** (destino dei membri), **N-03** (evento iniziale), **N-13** (stato della superficie) e **N-11** (esito delle comunicazioni) a seconda di chi sia e di cosa dica. Mostrarlo in scena prima di G-N3 significherebbe scegliere una risposta senza averla approvata.
- Riduce anche costo e rischio di produzione (animazioni, dialoghi, localizzazione) per un operatore singolo (R-01, R-15).

### 1.3 Soluzione nella baseline provvisoria (con le differenze dall'originale)
- **Vincolo operativo fino a G-N3**: nessun NPC vivo **o dialogante** in scena; voci mediate (radio, terminali, registrazioni testuali, messaggi).
- **Differenze rispetto al testo originale** (modifiche del responsabile tecnico, da ratificare insieme): (a) il vincolo è **temporaneo**, con scadenza al gate G-N3, e non più implicitamente permanente; (b) aggiunto «**o dialogante**»; (c) esplicitato che il vincolo **non vieta figure ambigue** e **non decide N-04**.
- Dove vive: `NARRATIVE_DESIGN.md` §5.1 punto 5; registro P-26, CX-08.
- **Dopo G-N3 la baseline non dice nulla**: non autorizza né vieta gli NPC; la scelta è rimandata a quel gate.

### 1.4 Cosa significano in pratica «NPC», «vivo», «dialogante» (da chiarire in ratifica)
La baseline non definisce questi termini con precisione. Per decidere servono tre distinzioni, oggi **non** fissate:
1. **Figura ambigua non dialogante** (es. sagoma, presenza, traccia di movimento): ammessa dalla baseline; è anche il perimetro di N-12 (presenze ambigue, G-N4) e del beat B4.2.
2. **Voce mediata a senso unico** (registrazione, log, messaggio): ammessa.
3. **Canale a due vie con risposta interattiva** (es. radio con scambio di battute): **non chiaro** — la baseline vieta «dialogante», ma la radio è citata come voce ammessa. Per i dialoghi «a due vie» oggi la regola va letta come: **ammessa solo se la sorgente non è un personaggio identificabile e viva**; questa lettura è un'interpretazione del responsabile, **non** una regola scritta.

### 1.5 Alternative realistiche
| # | Alternativa | In breve |
|---|---|---|
| **A** | **Baseline**: nessun NPC vivo/dialogante fino a G-N3; decisione al gate | Vincolo temporaneo, poi scelta consapevole |
| **B** | **Vincolo permanente**: nessun NPC vivo in tutto il gioco | Isolamento totale per progetto |
| **C** | **NPC consentiti dall'inizio** (nessun vincolo, o con soli casi ammessi: es. un solo interlocutore) | Personaggi in scena fin dall'Atto 0/I |
| **D** | **Canale a due vie ambiguo ammesso** (interazione testuale/radio con interlocutore non identificato), niente corpo in scena | Via di mezzo fra A e C |

### 1.6 Conseguenze narrative e di gameplay per alternativa
| | Narrativa | Gameplay / produzione | Rischi |
|---|---|---|---|
| **A** | Mantiene tutte le risposte N-03/N-04/N-11/N-13 aperte fino a G-N3; isolamento coerente con il tono; indizi solo da documenti, luoghi, tracce | Costo minimo; nessuna IA di dialogo, nessun albero di scelte; commercio via terminale (P-17) senza controparte | Dopo G-N3 un NPC eventuale arriverebbe «tardi»: va deciso se e come |
| **B** | Rende l'isolamento un principio; **esclude in anticipo** un'intera famiglia di risposte a N-04/N-13 (es. contatto fisico con altri) → **restringe indirettamente gli slot** | Il più economico e prevedibile | Va contro la protezione narrativa se non è una scelta dichiarata del proprietario; non reversibile a basso costo |
| **C** | Porta in scena un esito parziale di N-04/N-03/N-13 già nell'Atto I | Richiede dialoghi, caratterizzazione, animazione, localizzazione, più testi coerenti | **Viola C-08/protezione narrativa** se avviene prima di G-N3; probabile riscrittura se la verità scelta non lo consente; R-01/R-15 |
| **D** | Può trasmettere informazione senza corpo; la sorgente può restare indeterminata | Richiede un sistema di dialogo a risposte predefinite (costo medio) e testi in compatibilità multipla | **Tocca N-11 e N-13** (chi risponde?) se non strettamente anonimo; confine fragile con «NPC» |

### 1.7 Dipendenze
- **Decisioni confermate**: C-07 (pochi dialoghi), C-08 (non definire la verità), C-09 (minacce biologiche e dubbio).
- **Slot**: N-04 (G-N3), N-03 (G-N3), N-11 (G-N2), N-12 (G-N4), N-13 (G-N4/G-N5), N-15 (G-N2, opzionale).
- **Domande**: Q-08 (controparte del commercio, aperta); Q-09/Q-10 non dipendono.
- **Altre proposte**: P-17 (commercio opzionale, il «chi» è N-15), P-25 (Bacheca delle ipotesi), P-37 (posizione dei gate), P-33 (nessun NPC nel post-game? non specificato).
- **Contraddizioni**: **CX-08** (attiva, «risolta con riserva»); CX-26 (nessuna scoperta imposta) non interferisce.
- **Gate**: **G-N3 «Gate di verità»** (prima dei contenuti definitivi dell'Atto IV, idealmente prima dell'Atto III) — copre dunque Prologo, Atto I, Atto II e, di norma, l'Atto III.
- **Beat toccati**: B1.1, B1.3 (tracce e comunicazioni), B3.3 (tracce umane: già riscritto «l'età delle tracce resta in compatibilità multipla»), B4.2 (presenza ambigua).
- **Roadmap**: l'MVP (M3, Regione 1) e la Regione 2 vengono scritti interamente sotto questo vincolo.

### 1.8 Conseguenze di una decisione diversa in futuro
- **Passare da A a «NPC ammessi» dopo G-N3**: additivo e a basso costo (nessun contenuto precedente va riscritto, perché era compatibile con entrambe le letture).
- **Passare da C ad A/B**: dopo aver prodotto NPC, ritirarli richiede **riscrittura dei documenti e delle scene** che li citano.
- **Cambiare idea su B** (da permanente a «consentiti»): costoso se nel frattempo i testi hanno dato per scontata l'assenza di sopravvissuti.
- **Se si anticipa G-N3**: vanno approvati prima N-01, N-02, N-03, N-04, N-06, N-14, cioè la «verità interna» — scelta creativa maggiore, già protetta dalla roadmap.

### 1.9 Raccomandazione (parere, non decisione)
**Ratificare l'alternativa A**, con due precisazioni da scrivere in ratifica: (1) definire che «dialogante» esclude qualunque interlocutore identificabile come personaggio, e come trattare il canale a due vie (alt. D) — oppure rimandarlo a G-N3; (2) stabilire che **a G-N3 la scelta è esplicita**, non automatica. **Motivi**: è la sola opzione che non restringe né definisce alcuna risposta fino al gate, riduce il costo per un operatore singolo, è coerente con C-07 e C-08, ed è **reversibile al costo minimo** (introdurre NPC dopo è additivo; ritirarli no). L'alternativa B è una decisione creativa forte che spetta solo al proprietario.

---

## 2. Scheda P-33 — Struttura del post-game

### 2.1 Testo completo della proposta originale (v0.1)
- **Registro v0.1, riga P-33**: «**Struttura del post-game**: ritorno al mondo, mondo che riflette l'esito, contenuti opzionali, nessuna nuova meccanica» — *Impatto: «Definire altrimenti»*.
- **NARRATIVE_DESIGN v0.1 §11.2** (testo integrale): «Dopo il finale il giocatore **torna alla miniera** in esplorazione libera. Struttura: il mondo **riflette** l'esito (stati di mondo modificati, nuovi suoni, nuove assenze) [N-10]. **Contenuti secondari**: documenti non trovati, aree opzionali profonde, misteri secondari irrisolti, un *ultimo livello opzionale* che *approfondisce senza chiudere*. **Archivio completo**: tutte le schede e le Piste restano consultabili. **Nessun new game+** definito (Q-11). Il post-game **non introduce meccaniche nuove**: riusa i sistemi per l'ultimo livello di padronanza.»
- Tabella degli atti (§3.1, riga «Post-game»): regione «Tutte», registro tonale «Eco», obiettivo del giocatore «Esplorare e interpretare», funzione «Approfondire senza chiudere (N-10)».

### 2.2 Problema che intende risolvere
- **C-07** prevede «finale principale + esplorazione libera/contenuti secondari» e **C-30** «campagna semi-aperta con finale e post-game»: il post-game **esiste già come decisione confermata**; manca la sua **struttura**.
- Evita che il finale sia un punto di arresto che lascia contenuti opzionali irraggiungibili (documenti non trovati, Piste aperte).
- Non deve né chiudere ciò che il finale lascia aperto, né fissare la verità prima di G-N5.

### 2.3 Soluzione nella baseline provvisoria (con le differenze dall'originale)
Contenuto della baseline (`NARRATIVE_DESIGN.md` §11.2 e registro P-33):
1. **Ritorno al mondo** in esplorazione libera, in **tutte** le regioni.
2. **Mondo che riflette l'esito**: **solo come aggancio strutturale** (stati di mondo modificati, nuovi suoni, nuove assenze); **il contenuto è N-10** e resta non definito.
3. **Contenuti secondari**: documenti non trovati, aree opzionali profonde, misteri secondari irrisolti, un ultimo livello opzionale che approfondisce senza chiudere.
4. **Archivio completo** consultabile.
5. **Nessun New Game+** (Q-11 chiusa; rigiocabilità = nuova campagna con nuovo seed e storia invariata).
6. **Nessuna meccanica nuova**.
- **Differenza dall'originale**: la frase «il mondo riflette l'esito» è stata **declassata a hook strutturale**, perché prima di N-09/N-10 non si può dire *come* il mondo cambi.
- **Priorità produttiva**: il post-game è in **M8 (Alpha)**; ordine di taglio: **è il primo contenuto sacrificabile** (roadmap «Piano B», livello 1; GDD stima «Finale/Post-game 1–2 h + opzionale»).

### 2.4 Struttura narrativa del finale a cui il post-game si aggancia (richiamo)
Il finale giocato è l'oggetto di **P-37** (scheda §3): Soglia (B5.2) → Discesa finale → Climax non combattivo (BF.1) → Esito (N-09, **non definito**) → Epilogo (BF.2, breve; «il giocatore torna *nel* mondo»). Il post-game parte **dopo l'Epilogo**.

### 2.5 Alternative realistiche
| # | Alternativa | In breve |
|---|---|---|
| **A** | **Baseline**: ritorno al mondo, contenuti opzionali, Archivio, nessuna meccanica nuova | Esplorazione libera post-finale |
| **B** | **Nessun post-game**: il finale chiude la campagna; si ricarica un salvataggio precedente | Più semplice; **contrasta con C-30** (conferma «finale e post-game») |
| **C** | **Post-game minimo**: solo ritorno alla base/Archivio per consultazione, senza ripartire nella miniera | Costo molto basso; rinuncia all'esplorazione libera di C-07 |
| **D** | **Post-game esteso con contenuto o meccanica nuovi** (aree, sfide, strumenti) | Più ricco; contrasta con «nessuna meccanica nuova», raddoppia il volume (R-01) |
| **E** | **Salvataggio pre-finale** come unica via d'accesso al contenuto extra (nessun «mondo dopo il finale») | Evita la gestione di uno stato «campagna conclusa», ma non permette «il mondo riflette l'esito» |

### 2.6 Conseguenze narrative e di gameplay per alternativa
| | Narrativa | Gameplay / produzione |
|---|---|---|
| **A** | Mantiene il dubbio: nuovi indizi senza spiegare; N-10 resta separato dall'esito; coerente col tono «Eco» | Costo medio-basso (riuso sistemi); richiede **uno stato di campagna conclusa** nel salvataggio (oggi **non specificato** in `TECHNICAL_DESIGN.md`: da definire solo dopo ratifica); primo taglio se manca tempo |
| **B** | Chiusura netta; nessun «eco» | Costo minimo; **richiede modificare C-30** e C-07 (decisione del proprietario) |
| **C** | Eco limitato a testi/Archivio | Costo minimo; perde l'esplorazione libera |
| **D** | Rischio di chiudere o spiegare troppo (contro C-08 e N-10) | Costo alto; viola la baseline «nessuna meccanica nuova»; rischia il Piano B |
| **E** | Nessun post-game «nel mondo che riflette»: l'esito resta solo nell'Epilogo | Nessun nuovo stato di salvataggio, ma contenuti extra legati al ripristino di un vecchio salvataggio (confusione sullo stato) |

### 2.7 Dipendenze
- **Confermate**: **C-07**, **C-30** (esistenza del post-game), C-13 (scavo ed estrazione restano i sistemi usati), C-32 (salvataggio).
- **Slot**: **N-09** (esito, G-N5), **N-10** (post-game, «dopo G-N5»), N-07, N-08 (G-N5).
- **Domande**: **Q-10** (varianti epilogo; struttura *proposta*, ratifica P-37), **Q-11** (chiusa: nessun NG+), Q-09 (mutazioni: meccanica chiusa, narrativa N-07/N-08).
- **Ipotesi**: **I-04** (varianti dell'epilogo da completezza delle scoperte).
- **Altre proposte**: **P-37** (finale), P-25 (Bacheca delle ipotesi: «nessun effetto sul finale finché Q-10 è aperta»), P-38 (budget di contenuto provvisori).
- **Contraddizioni**: CX-20 (mutazioni irreversibili e protagonista; parte narrativa a G-N5).
- **Gate**: G-N5 (prima del finale); N-10 si decide **dopo** G-N5; roadmap **M8 / G8** e Piano B livello 1.
- **Rischio**: R-01 (volume dei contenuti).

### 2.8 Rapporto con il finale e con l'Atto I
- **Con il finale**: il post-game è l'«Eco» (registro tonale) *dopo* l'Epilogo; il suo contenuto dipende da **N-09** (esito) e **N-10**, entrambi **non definiti**. Fino a G-N5 si può scrivere solo la **cornice**. Il post-game non può contraddire né spiegare l'esito.
- **Con l'Atto I** (Crosta, tono «Assenza»; beat B1.1–B1.3): **i documenti non fissano alcun legame strutturale diretto**. Esistono solo tre punti di contatto, tutti oggi **in compatibilità multipla**: (a) **B1.3** chiude l'Atto I con un successo ambiguo e **N-11** (esito delle comunicazioni) si decide a **G-N2**; (b) **DQ-2** («perché le comunicazioni non tornano?») nasce nel Prologo–Atto I e B1.3 «non la risolve»; (c) il post-game riguarda «tutte» le regioni, quindi anche la Crosta, ma **non è specificato** se i contenuti opzionali ripropongano elementi dell'Atto I. Non si assume nulla: è una scelta di design da fare **dopo** N-09/N-10, non adesso.

### 2.9 Conseguenze di una decisione diversa in futuro
- **Da A a B/C**: si tagliano contenuti (nessuna riscrittura del resto); **richiede però cambiare C-30/C-07** se si elimina del tutto l'esplorazione libera.
- **Da B/C ad A**: si aggiunge contenuto e lo stato «campagna conclusa» nel salvataggio; costo medio, ma occorre aver lasciato i **ganci strutturali** nel World Plan e nel salvataggio (decisione tecnica da prendere prima di M7/M8).
- **Verso D**: rischia di anticipare risposte (N-10) e di rompere la regola «nessuna meccanica nuova»; è la modifica più costosa.
- **La struttura può essere ratificata ora senza fissare N-10**: l'hook «mondo che riflette l'esito» resta puramente formale.

### 2.10 Raccomandazione (parere, non decisione)
**Ratificare l'alternativa A**, mantenendo **«il mondo riflette l'esito» come solo hook strutturale** e **dichiarando il post-game il primo contenuto tagliabile** (come già in roadmap). **Motivi**: è l'unica coerente con C-07 e C-30, non anticipa alcuna risposta (N-10 resta aperto), riusa i sistemi esistenti, ed è la più economica fra quelle che mantengono l'esplorazione libera. Segnalo di **non chiudere ora** la questione del rapporto con l'Atto I (§2.8).

---

## 3. Scheda P-37 — Struttura in atti e struttura del finale giocato

### 3.1 Testo completo della proposta originale (v0.1)
- **Registro v0.1, riga P-37**: «**Struttura in atti** (Prologo + 5 atti + finale + post-game) e struttura del finale giocato» — *Impatto: «Riorganizzare i beat»*.
- **NARRATIVE_DESIGN v0.1 §3.1** (sintesi, il testo completo è nella tabella): struttura **semi-aperta [C-07]**: eventi principali prestabiliti (beat), libertà nell'ordine delle scoperte; gli atti coincidono con le regioni «per chiarezza di produzione»; la narrazione *sovrappone* gli atti con indizi anticipatori. Atti: **0 Prologo** (Base), **I** Crosta, **II** Cristalline, **III** Falda, **IV** Ecosistema profondo, **V** Zona sconosciuta, **Finale**, **Post-game**.
- **NARRATIVE_DESIGN v0.1 §11.1** (testo integrale): «Il **finale** è **giocato**, non mostrato: usa le meccaniche apprese (luce, suono, scavo, evasione, lettura del terreno). **Struttura**: (1) **Soglia** (B5.2): punto di non ritorno **avvisato**; il giocatore può prepararsi (equipaggiamento, ritorno alla base per l'ultima volta). (2) **Discesa finale**: sequenza di aree autoriali con tensione crescente. (3) **Climax** (BF.1): una situazione interattiva *non combattiva* nella quale le scelte (non le statistiche) determinano l'esito. (4) **Esito** (N-09): da approvare. Vincolo: non spiega, non chiude ogni dubbio. (5) **Epilogo** (BF.2): breve; il giocatore torna *nel* mondo. **Varianti dell'epilogo**: **ipotesi** [I-04] di piccole variazioni dipendenti dalla *completezza* delle scoperte e/o dalle schede-ipotesi marcate (non da una «morale»). Da decidere (Q-10).»

### 3.2 Problema che intende risolvere
- Dare alla storia una **struttura producibile** da un operatore singolo (5 regioni, C-11) mantenendo la semi-apertura di C-07.
- Fissare **dove e quando** cadono i **gate narrativi** (G-N1…G-N5) rispetto alla produzione.
- Definire la **struttura** del finale (non l'esito): giocato, non combattivo, coerente con C-07 (nessuna lunga cutscene) e con l'anti-gestionale (nessun combattimento obbligatorio).

### 3.3 Soluzione nella baseline provvisoria (con le differenze dall'originale)
- **Atti = regioni solo per la produzione**; la narrazione sovrappone gli atti con indizi (beat in ordine parziale, DAG).
- **Finale giocato**: Soglia (B5.2) → Discesa finale → Climax non combattivo (BF.1) → Esito (**N-09 non definito**) → Epilogo (BF.2).
- **Modifiche introdotte dal responsabile tecnico rispetto al v0.1** (tutte da ratificare insieme):
  1. «**Solo per la produzione**» (nell'originale non era esplicitato).
  2. **DQ-6** «La miniera è naturale?»: risposta attesa da «Rovesciata nell'Atto V» a «**Messa in dubbio o riformulata** nell'Atto V (in che modo: N-05)».
  3. **Atto III**: obiettivo da «Seguire la spedizione verso il basso» a «**Scendere, seguendo le tracce lasciate**».
  4. **B3.3**: «Incontro con tracce umane **recenti**» → «tracce umane (l'**età delle tracce** resta in compatibilità multipla, N-04/N-14)».
  5. Stadio 4 del bestiario: «Biologia che somiglia a progetto/memoria» → «rapporto con la miniera **resta aperto (N-06)**»; stadio 5 «repliche» → «presenze ambigue».
  6. **B1.3** (chiusura dell'Atto I): «**successo ambiguo**», scritto in compatibilità multipla; N-11 si decide a G-N2 (dopo l'MVP) e **B1.3 può essere riscritto dopo la closed beta**.
  7. Varianti dell'epilogo restano **ipotesi (I-04)**, non parte della baseline.

### 3.4 Struttura narrativa del finale — descrizione integrale
| Passo | Cosa è deciso | Cosa **non** è deciso |
|---|---|---|
| **Soglia (B5.2)** | Punto di non ritorno **avvisato**; nessuna perdita irreversibile; il giocatore può prepararsi e tornare alla base per l'ultima volta | Cosa c'è oltre la soglia; perché sia un punto di non ritorno |
| **Discesa finale** | Sequenza di aree **autoriali** a tensione crescente | Contenuto, luoghi, presenze (N-05, N-12) |
| **Climax (BF.1)** | **Giocato**, **non combattivo**; le **scelte**, non le statistiche, determinano l'esito; usa le meccaniche apprese (luce, suono, scavo, evasione, lettura del terreno) | Quali scelte, quale conflitto, quanti esiti possibili |
| **Esito (N-09)** | Non spiega, non chiude ogni dubbio | **Tutto** il contenuto; decisione a **G-N5** |
| **Epilogo (BF.2)** | **Breve**; il giocatore torna *nel* mondo | Contenuto; varianti (I-04, Q-10) |

Collegamenti: scelta del finale ↔ **DQ-8** («cosa significa per me/la superficie?», «scelta e conseguenza»); N-07/N-08 (percezione e ruolo del protagonista) a G-N5.

### 3.5 Alternative realistiche
| # | Alternativa | In breve |
|---|---|---|
| **A** | **Baseline**: atti = regioni (produzione), finale giocato non combattivo con esito aperto | Struttura attuale |
| **B** | **Atti indipendenti dalle regioni** (es. meno atti trasversali) | Narrazione e produzione disaccoppiate |
| **C** | **Finale con combattimento/boss** | Climax basato su statistiche e combattimento |
| **D** | **Finale non giocato** (scena/cutscene) | Più semplice da produrre |
| **E** | **Finali multipli**: più esiti principali oltre alle varianti dell'epilogo | C-07 dice «finale principale» (ambiguo sul numero) |
| **F** | **Rimandare la struttura del finale** a G-N5 e ratificare ora solo gli atti | Meno vincoli ora, più rischio dopo |

### 3.6 Conseguenze narrative e di gameplay per alternativa
| | Narrativa | Gameplay / produzione |
|---|---|---|
| **A** | Segue le regioni, facilita i gate; i beat sono ancorati ai nodi autoriali del plan (NARR §3.3); il finale riusa le meccaniche apprese | Coerente con C-05, C-07, C-11; costo prevedibile; Atto I da scrivere **prima** di N-11 |
| **B** | Più libertà di ritmo, ma i beat non sono più legati a una regione e al World Plan | Rende più difficile il posizionamento deterministico dei beat (R-03); riscrive gate e roadmap |
| **C** | Stravolge il tono (horror psicologico, evasione) | Viola il principio «nessun combattimento obbligatorio» (GDD pilastro 6 e §12); richiede bilanciamento di combattimento; **contrasta con la baseline** |
| **D** | Chiusura più controllabile, **ma** contraddice C-07 («nessuna lunga cutscene») e la regola «finale giocato» | Costo minimo; perde la tensione guadagnata dal gioco |
| **E** | Maggiore rigiocabilità, ma **moltiplica** N-09 e le conseguenze dell'Epilogo | Moltiplica contenuti, test del validatore e post-game (R-01); Q-11 chiude il New Game+ |
| **F** | Si evita di fissare la struttura prima del tempo | Il finale giocato richiede preparazione tecnica anticipata (mappe, luce, set piece): rischio di costi a ridosso di M7 |

### 3.7 Dipendenze
- **Confermate**: **C-07** (semi-aperto, finale principale), **C-08**, **C-11** (5 regioni), **C-30** (campagna con finale e post-game), C-05 (non gestionale).
- **Slot e gate**: **N-09** (G-N5), **N-11** (G-N2), N-01/N-02/N-03/N-04/N-06/N-14 (G-N3), N-05/N-12/N-13 (G-N4), N-07/N-08 (G-N5). **G-N1…G-N5** sono definiti dalla struttura in atti.
- **Domande**: **Q-10** (varianti dell'epilogo; struttura *proposta*), Q-09, Q-11, Q-20 (storia indipendente dal seed).
- **Altre proposte**: **P-26** (NPC fino a G-N3), **P-33** (post-game), P-25, P-30 (validatore dei beat), P-17.
- **Contraddizioni**: CX-26 (nessuna scoperta imposta), CX-20, CX-08, CX-07.
- **Rischi**: R-02 (coerenza degli indizi), R-03 (procedurale vs ritmo), R-01.
- **Roadmap**: M3 (MVP chiude l'Atto I con B1.3), M7 (Regione 5 + finale, G7), G-N3 che precede l'Atto IV.

### 3.8 Rapporto con l'Atto I e con il post-game
- **Atto I**: l'MVP (M3) produce Prologo e Atto I **prima** di G-N2 (N-11). Per questo la baseline prevede **B1.3 in compatibilità multipla** («successo ambiguo») con possibile riscrittura dopo la closed beta. È **il punto più delicato della ratifica**: ratificare P-37 vuol dire accettare questa scelta e i suoi costi di riscrittura. L'alternativa è **anticipare G-N2** prima di G3 (definendo prima N-11), con il rischio di anticipare la direzione narrativa.
- **Post-game**: parte dopo l'Epilogo; vedi scheda P-33 (§2.4 e §2.8).

### 3.9 Conseguenze di una decisione diversa in futuro
- **Cambiare il numero o l'ordine degli atti** dopo la ratifica: riscrive tutti i beat M, i gate, la roadmap (M4–M7) e il World Plan; il costo cresce con ogni regione prodotta.
- **Cambiare la struttura del finale dopo M7**: costoso (set piece, scena giocata, Epilogo).
- **Aggiungere finali multipli dopo**: moltiplica N-09 e le varianti dell'Epilogo; **non** richiede riscrivere gli atti.
- **Eliminare il vincolo «solo per la produzione»** (legare le regioni alla storia): rende più difficile ricollocare i beat.
- **Anticipare G-N2**: riduce il rischio di riscrittura di B1.3, ma sposta una decisione di storia prima dell'MVP.

### 3.10 Raccomandazione (parere, non decisione)
**Ratificare l'alternativa A**, mantenendo **esplicitamente aperti**: l'**esito (N-09)**, le **varianti dell'epilogo (I-04/Q-10)**, il **numero di esiti** (alt. E) e il momento in cui decidere **N-11**. **Motivi**: A è la struttura più semplice che rispetta C-07, C-11, C-05 e l'anti-gestionale, ancora i beat al World Plan (R-03), e **non assegna alcuno slot**. Segnalo che le **modifiche elencate al §3.3** (DQ-6, Atto III, B3.3, B1.3) sono state introdotte per **ridurre la restrizione indiretta degli slot**: il proprietario può respingerle senza intaccare la struttura.

---

## 4. Risposte che deve fornire il proprietario

### Scheda decisionale P-26 — NPC fino a G-N3
| # | Domanda | Opzioni |
|---|---|---|
| 1 | **Ratifica del vincolo** «nessun NPC vivo o dialogante fino a G-N3» | ☐ Ratifico A (raccomandata) ☐ Voglio B (permanente) ☐ Voglio C (NPC dall'inizio, indicare quali) ☐ Voglio D (canale a due vie ambiguo) ☐ Altro |
| 2 | **Definizione di «dialogante»**: il canale a due vie con sorgente anonima è consentito prima di G-N3? | ☐ Sì ☐ No ☐ Decidere a G-N3 |
| 3 | **Dopo G-N3**: la scelta sugli NPC si prende al gate o è già deciso? | ☐ Al gate G-N3 ☐ Già deciso: ______ |

### Scheda decisionale P-33 — Post-game
| # | Domanda | Opzioni |
|---|---|---|
| 1 | **Ratifica della struttura** del post-game | ☐ Ratifico A (raccomandata) ☐ B (nessun post-game: richiede di modificare C-30) ☐ C (solo base/Archivio) ☐ D (esteso) ☐ E (solo salvataggio pre-finale) ☐ Altro |
| 2 | **«Il mondo riflette l'esito»** | ☐ Solo hook strutturale (N-10 aperto) ☐ Altro: ______ |
| 3 | **Priorità produttiva** | ☐ Primo contenuto tagliabile (come in roadmap) ☐ Obbligatorio nell'MVP finale |
| 4 | **Rapporto con l'Atto I** (§2.8) | ☐ Non deciderlo ora ☐ Indicare una direzione: ______ |

### Scheda decisionale P-37 — Atti e finale
| # | Domanda | Opzioni |
|---|---|---|
| 1 | **Ratifica della struttura in atti** (atti = regioni solo per produzione) | ☐ Ratifico A (raccomandata) ☐ B (atti indipendenti) ☐ Altro |
| 2 | **Struttura del finale** (Soglia → Discesa → Climax non combattivo → Esito → Epilogo) | ☐ Ratifico A ☐ C (con combattimento) ☐ D (non giocato) ☐ E (finali multipli: quanti?) ☐ F (decidere a G-N5) |
| 3 | **Varianti dell'epilogo (I-04/Q-10)** | ☐ Restano ipotesi, decisione a G-N5 ☐ Introdurle in baseline ☐ Escluderle |
| 4 | **Modifiche del responsabile tecnico** (§3.3: DQ-6, Atto III, B3.3, bestiario) | ☐ Le accetto ☐ Le respingo tutte ☐ Le valuto una per una |
| 5 | **Momento di decisione di N-11 e chiusura dell'Atto I** | ☐ B1.3 multi-compatibile, riscrivibile dopo la closed beta (baseline) ☐ Anticipare G-N2 prima di G3 |

> **Dopo le risposte** il responsabile tecnico aggiornerà prima il registro, poi i documenti, riportando lo stato di ciascuna P a «Approvato» o «Approvato con modifiche» e chiudendo o aggiornando CX-08, Q-10 e le scadenze di ratifica. Fino a quel momento valgono la baseline provvisoria e il vincolo di **non scrivere contenuti definitivi dell'Atto I**.

---

## 5. Esito della ratifica (decisioni del proprietario, 2026-12-13)

Il proprietario ha deciso con un **questionario interattivo del 2026-12-13**. Le **lettere** (A, C, D) che compaiono qui sotto si riferiscono **esclusivamente a quel questionario** e **non** alle alternative delle schede 1–3 di questo dossier, che hanno una numerazione diversa: vale la **sostanza scritta per esteso**. Il registro (`OPEN_QUESTIONS.md` §2) e i documenti dipendenti sono stati aggiornati nella v0.2.4. Ogni tabella separa le **decisioni del proprietario** dalle **integrazioni o proposte del responsabile tecnico**, che non sono decisioni del proprietario.

### 5.1 P-26 — NPC e comunicazioni → **Approvato con modifiche (ratificato)**
**Decisioni del proprietario**
| Punto | Decisione |
|---|---|
| Comunicazioni a due vie | Consentite con **sorgente anonima** fin dall'inizio (opzione D del questionario) |
| Natura della sorgente | Deve restare **ambigua** |
| NPC vivo o dialogante | **Nessuno previsto, nemmeno dopo G-N3** (opzione C del questionario) |
| Riapertura | La decisione potrà essere **riaperta** in futuro, ma **non costituisce contenuto pianificato** |

**Chiarimenti e integrazioni del responsabile tecnico (non decisioni del proprietario)**
- La natura della sorgente resta **non definita e non rivelata**: nessun testo la attribuisce, neppure indirettamente, a una categoria; l'eventuale verità interna spetta al proprietario ai gate.
- La sorgente anonima **non è un NPC**; il canale **non risolve DQ-2** (B0.2: l'esito non è ottenere risposta) e **non anticipa N-11**. N-02, N-04, N-11, N-13, N-15 restano non definiti.
- **Proposta tecnica, non approvata come requisito**: interfaccia di scambio messaggi a risposte predefinite, da specificare nel GDD prima di M3 (compito di design); costo stimato in R-01.
- Il vincolo non è più legato al gate G-N3 (differenza dalla baseline provvisoria).

### 5.2 P-33 — Post-game → **Approvato con modifiche (ratificato)**
**Decisioni del proprietario**
| Punto | Decisione |
|---|---|
| Struttura | Post-game **esplorativo, senza seconda campagna** |
| «Il mondo riflette l'esito» | Attraverso **conseguenze ambientali e narrative**; il *come* resta N-10 (non definito) |
| Priorità produttiva | **Contenuto secondario e primo elemento sacrificabile** in caso di problemi produttivi |
| Rapporto con l'Atto I | Può riprendere **alcuni elementi dell'Atto I**, **senza renderli obbligatori**; quali elementi **non è definito** |

**Già presente nella proposta e nel registro (non nuova decisione)**: ritorno al mondo, Archivio completo, nessuna meccanica nuova, nessun New Game+ (Q-11). **Da specificare (responsabile tecnico)**: lo stato «campagna conclusa» nel salvataggio, prima di M7/M8.

### 5.3 P-37 — Atti e finale → **Approvato con modifiche (ratificato)**
**Decisioni del proprietario**
| Punto | Decisione |
|---|---|
| Atti e regioni | Corrispondono **solo come riferimento organizzativo**, non come vincolo narrativo |
| Finale | Soglia → Discesa → Climax non combattivo → Esito → Epilogo (l'esito N-09 resta non definito) |
| Varianti dell'epilogo | Ipotesi (I-04) **da valutare a G-N5** |
| B1.3 e N-11 | B1.3 **multi-compatibile e riscrivibile dopo la closed beta**; **G-N2 non viene anticipato prima di G3** |
| Quattro modifiche proposte dal responsabile tecnico (§3.3) | **Accettate**, nella formulazione attuale: DQ-6 «messa in dubbio o riformulata nell'Atto V (N-05)»; Atto III «scendere, seguendo le tracce lasciate»; B3.3 «tracce umane» con l'età in compatibilità multipla (N-04/N-14); bestiario §6.2 fasi 4–5 con **indicazioni di lavoro non canoniche** |

**Integrazioni del responsabile tecnico**: la marcatura formale [I-03] della tabella del bestiario; l'allineamento documentale di B4.3 a DQ-6 («messa in discussione della certezza»), autorizzato il 2026-12-13 senza introdurre interpretazioni nuove.

### 5.4 Cosa resta aperto (rinviato, non una nuova ratifica)
- **N-01…N-15**: tutti non definiti; in particolare **N-09** e **N-10** (G-N5 e dopo), **N-11** (G-N2), N-04/N-14 (G-N3).
- **Varianti dell'epilogo** (I-04, Q-10): valutazione a **G-N5**.
- **Elementi dell'Atto I** ripresi nel post-game: da definire dopo N-09/N-10.
- **Stato «campagna conclusa»** nel salvataggio: da specificare prima di M7/M8.
- **Specifica del canale a due vie** nel GDD: compito di design prima di M3.
- Restano **non ratificate** (consigliate, non bloccanti): P-13, P-17, P-27.
