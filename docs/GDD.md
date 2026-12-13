# BELOW ZERO — Game Design Document

> Versione 0.2 — baseline (2026-12-13). Le decisioni sono tracciate in `OPEN_QUESTIONS.md`; il tag `[P-nn]` indica una scelta di progetto con stato di valutazione nel registro (non più «proposta non esaminata»). Documento di riferimento per il design.
> Documenti correlati: `NARRATIVE_DESIGN.md`, `TECHNICAL_DESIGN.md`, `ART_DIRECTION.md`, `DEVELOPMENT_ROADMAP.md`, `OPEN_QUESTIONS.md` (registro di tutte le decisioni e gli ID citati qui).

---

## 0. Come leggere questo documento

### 0.1 Legenda dello stato di ogni affermazione

| Tag | Significato |
|---|---|
| **[C-nn]** | **Confermato**: requisito del concept originale. Non si rinegozia senza decisione esplicita. |
| **[P-nn]** | **Scelta di progetto** introdotta per colmare un vuoto del concept. Lo **stato** (Approvato / con modifiche / Rinviato a verifica tecnica / Richiede decisione del proprietario / Respinto) e le eventuali verifiche sono nel registro `OPEN_QUESTIONS.md` §2. |
| **[I-nn]** | **Ipotesi di lavoro**: strumento o assunzione provvisoria, da validare con test. |
| **[N-nn]** | **Slot narrativo** volutamente non definito (vedi `NARRATIVE_DESIGN.md`). |
| **[B-nn]** | **Parametro da bilanciare**: i valori numerici in questo documento sono punti di partenza, non decisioni. |
| **[T-nn]** | **Verifica tecnica** necessaria (vedi `TECHNICAL_DESIGN.md`). |

Tutti gli ID sono definiti in `OPEN_QUESTIONS.md`. **Ogni valore numerico non marcato [C] è provvisorio** fino ai playtest e agli spike (OPEN_QUESTIONS §4 e §6).

### 0.2 Priorità dei sistemi

| Sigla | Significato |
|---|---|
| **S** | Necessario per la **Vertical Slice** |
| **M** | Necessario per l'**MVP** |
| **F** | Necessario per la release completa |
| **O** | Opzionale / post-lancio |

### 0.3 Terminologia

- **Quota / livello**: piano 2D di gioco a una data profondità. Il giocatore è sempre su un solo livello.
- **Cella**: unità di griglia del mondo (tile logico 16×16 px, [P-02]).
- **Chunk**: blocco 32×32 celle ([P-05]).
- **Spedizione**: periodo tra la calata dalla base e il ritorno (volontario o per morte).
- **Stazione di calata**: punto di ascensore/discesa sbloccato, usato come origine e ritorno delle spedizioni ([P-13]).
- **Deposito**: vena o concentrazione di materiale estraibile. **Scavo** e **estrazione** sono sistemi distinti [C-13].
- **Reperto / documento / campione**: oggetti narrativi, vedi §5.19.
- **Pista**: indizio testuale nell'Archivio che orienta il giocatore senza marcatori esatti ([P-42]).

---

## 1. Visione del gioco

**BELOW ZERO** è un'avventura narrativa horror-mystery per Android, in verticale, completamente offline. Il giocatore è un tecnico di attrezzature minerarie e scientifiche, che resta senza contatti con la superficie in una miniera sconfinata dopo che la spedizione ha perso ogni contatto. Scavare è il modo per andare *oltre*: ogni galleria aperta è una domanda nuova, non una risorsa in più. [C-04][C-06]

**Promessa al giocatore**: *«Scenderai più in profondità di quanto avresti dovuto, e dubiterai di ciò che hai visto.»*

**Cosa il giocatore deve ricordare** a fine partita: le scoperte, i silenzi, le stanze, gli eventi. Non il numero di minerali o di edifici. [C-04]

**Cosa BELOW ZERO non è** [C-05]: un gestionale, un survival con fame/sete, un roguelike, un action. Non ha personale, catene produttive, economia, difesa della base, combattimento continuo.

### 1.1 Gerarchia di priorità progettuale [C-04]

1. Narrativa e mistero
2. Esplorazione e atmosfera horror
3. Scavo e sopravvivenza
4. Base, risorse e tecnologia

**Regola d'arbitrato**: quando due sistemi entrano in conflitto, vince quello più in alto nell'elenco. Esempio: se un sistema di risorse rende noiosa un'esplorazione, si riduce il sistema di risorse.

### 1.2 Pubblico e sessione tipica

- Giocatore adulto, sessioni mobile da 10–25 minuti (una spedizione = 1–2 sessioni) [B-19].
- Il gioco deve essere **interrompibile in qualsiasi momento** (chiamata, notifica, app in background) senza perdite ingiuste: autosave su pausa, nessun evento a app chiusa [C-31][C-32].
- Contenuto maturo (body horror esplicito): classificazione adeguata e filtro di intensità ([P-27], rischio R-12).

---

## 2. Core pillars

| # | Pilastro | Significato operativo | Test di coerenza |
|---|---|---|---|
| **1** | **Il mistero guida tutto** | Ogni area, oggetto e creatura deve porre o raffinare una domanda. La storia non è un'etichetta sul gameplay. | «Cosa impara o si chiede il giocatore qui?» Se la risposta è «niente», l'elemento va rimosso o rielaborato. |
| **2** | **L'oscurità è il materiale di costruzione** | Luce, buio, suono e silenzio sono le meccaniche primarie dell'horror. La lampada è lo strumento più importante del gioco. | Il gioco funziona (e fa paura) anche con HUD minimo e musica spenta. |
| **3** | **Scavare è esplorare, non produrre** | Lo scavo apre spazio e domande; i materiali sono un effetto collaterale utile, finito e leggibile. Niente grinding. | Un giocatore che ignora l'estrazione ma legge il terreno può progredire. |
| **4** | **Dubbio, non confusione** | Informazioni frammentarie e talvolta contraddittorie, ma sempre *giocabili*: il giocatore non deve mai non sapere cosa fare *meccanicamente*, anche quando non sa cosa credere *narrativamente*. | Separazione netta tra incertezza narrativa (voluta) e incertezza di gameplay (da eliminare). |
| **5** | **Pericoli leggibili, paura giusta** | Il giocatore può sempre capire e prevenire ciò che lo ferisce. L'orrore nasce da ciò che *significa*, non da morti ingiuste. | Ogni morte deve essere spiegabile dal giocatore dopo 5 secondi. |
| **6** | **Tecnico, non eroe** | Il protagonista risolve problemi con strumenti, ambiente e prudenza. Evita, non distrugge. | Nessun combattimento obbligatorio; nessuna build da «guerriero». |

---

## 3. Core gameplay loop

### 3.1 Loop di campagna (ore)

```
BASE: analizza campioni e reperti → interpreta (Archivio, Piste) → lavora materiali → prepara equipaggiamento
   │
   ▼
CALATA dalla Stazione (ascensore) con zaino, barra rapida e un'idea di dove andare
   │
   ▼
SPEDIZIONE: esplora · scava · estrae · legge terminali e scene · evita/respinge minacce
   │              ▲                                    │
   │              └────── nuove domande ◄───────────── scoperta
   ▼
RITORNO (volontario, o per morte con zaino lasciato sul posto)
   │
   ▼
BASE: i campioni vengono analizzati → risultati parziali o contraddittori → nuove Piste e nuovi strumenti → nuove aree raggiungibili
```

**Il motore del loop è la domanda, non la ricompensa.** Il giocatore torna in superficie per capire, e riscende per verificare.

### 3.2 Loop di spedizione (15–30 min) [B-19]

1. **Orientamento**: scegliere una direzione guidati da Piste, mappa, scanner e riferimenti ambientali (nessun navigatore) [C-25].
2. **Progressione**: scavo/esplorazione con gestione di luce (Energia), peso e rumore.
3. **Incontro**: un'area memorabile, un evento ambientale, una minaccia, un dilemma (proseguire/tornare).
4. **Scoperta o presagio**: un documento, una scena, un campione, un passaggio nascosto, oppure soltanto un'inquietudine che anticipa ciò che verrà.
5. **Decisione di rientro**: Energia/peso/salute/zaino pieno spingono al ritorno. Il rientro è sempre una *scelta leggibile*.

**Ritmo per spedizione** (vedi `NARRATIVE_DESIGN.md` §9): ogni spedizione offre almeno una **fonte di interesse** (una scoperta, un presagio o soltanto inquietudine e anticipazione), con un momento di tensione e uno di respiro. **Non** si impone una scoperta significativa a ogni spedizione: alcune esplorazioni possono lasciare soltanto incertezza.

### 3.3 Loop di microgameplay (30–90 s)

Leggere l'ambiente (geologia, luce, suono) → decidere (scavare, estrarre, aggirare, aspettare) → eseguire (azione contestuale) → ricevere feedback (crepe, suoni, luce) → nuova informazione.

### 3.4 Cosa NON è nel loop (guardrail anti-gestionale) [C-05]

Nessun timer di produzione, nessuna coda, nessun upkeep, nessuna manutenzione obbligatoria, nessuna difesa della base, nessuna ottimizzazione di rapporti. Se una proposta richiede un foglio di calcolo per giocare bene, è fuori scope.

---

## 4. Mondo ed esplorazione

### 4.1 Struttura del mondo [C-11]

Rete di caverne interconnesse, **non** una sequenza di livelli indipendenti. Elementi obbligatori: gallerie e diramazioni, camere naturali, collegamenti speciali, pozzi verticali, passaggi nascosti, percorsi alternativi, punti di riferimento riconoscibili, aree memorabili.

**Modello a livelli** [P-03]: il mondo è una pila di piani 2D (quote). I collegamenti verticali (rampe, scale, pozzi, ascensori) portano da un piano all'altro. Un solo livello è attivo/caricato alla volta; i livelli adiacenti compaiono solo in mappa. **Continuità** [P-03]: tutti i livelli condividono lo stesso spazio di coordinate (x, y, z); un connettore verticale ha la **stessa posizione (x, y)** sui due livelli, quindi un pozzo sbocca sempre sotto se stesso e la mappa sovrapposta è coerente. Per rampe, scale e pozzi i dati dei chunk del livello vicino sono precaricati, così il passaggio non ha attese percepibili.

**Regioni e livelli indicativi** [B-14][B-16] (numero totale di livelli ~22–26, da validare):

| Regione | Quote indicative | Durata stimata [C-30] |
|---|---|---|
| 1. Crosta terrestre | Q0–Q3 (la base è a Q0) | 3–5 h |
| 2. Grotte cristalline | Q3–Q8 | 4–6 h |
| 3. Falda sotterranea | Q8–Q13 | 4–6 h |
| 4. Ecosistema profondo | Q13–Q18 | 4–6 h |
| 5. Zona sconosciuta | Q18–Q24+ | 5–7 h |

Le regioni si **sovrappongono in fasce di transizione** (1–2 livelli e/o 2–3 chunk) con regole di generazione miste: nessun confine netto [C-11].

### 4.2 Identità delle cinque regioni

Ogni regione ha identità visiva, geometrica, sonora, ambientale e ludica [C-11]. Dettaglio visivo in `ART_DIRECTION.md`, narrativo in `NARRATIVE_DESIGN.md`.

| | **1. Crosta terrestre** | **2. Grotte cristalline** | **3. Falda sotterranea** | **4. Ecosistema profondo** | **5. Zona sconosciuta** |
|---|---|---|---|---|---|
| **Geometria** | Gallerie lunghe, camere irregolari, puntellamenti umani | Camere ampie, geodi, pilastri, pareti sfaccettate, passaggi stretti | Laghi, canali, sifoni, rive, camere allagate | Cavità curve e organiche, tane, volte basse | Corridoi e vani geometrici troppo regolari, scale di proporzioni sbagliate |
| **Luce dominante** | Ambra (lampada), poche lampade di cantiere | Ciano/turchese dai cristalli, abbagli | Riflessi, luce rifratta, buio d'acqua | Bioluminescenza verde-spettrale | Luci di macchinari, viola-bianco anomalo |
| **Suono** | Gocciolii, scricchiolii, vento di galleria | Risonanze, tintinnii, ronzii | Acqua, correnti, eco umida | Respiri, pulsazioni, fruscii di tessuto | Quasi-silenzio, toni elettronici, assenze |
| **Pericolo ludico** | Crolli, gas, fauna piccola | Scariche, gas, cristalli instabili, creature sensibili al suono | Allagamenti, annegamento (Energia), creature d'acqua | Creature, tessuti che sigillano passaggi, spore | Apparati attivi, anomalie percettive, passaggi unidirezionali |
| **Ruolo ludico** | Insegna tutto (scavo, luce, peso, morte) | Insegna Energia, suono, scanner | Insegna verticalità, acqua, irreversibilità | Insegna evasione, body horror, spazi mutevoli | Mette in crisi le certezze del giocatore |
| **Registro narrativo** | Assenza | Interferenza | Pressione | Crescita | Struttura |

*(I «registri narrativi» sono etichette di lavoro tonali, non spiegazioni: vedi `NARRATIVE_DESIGN.md` §4.)*

### 4.3 Generazione procedurale: visione di design [C-12]

Obiettivo: **mondo ricco e rigiocabile nella geometria, ma controllato nel ritmo narrativo.** La generazione varia *dove* e *come* sono le cose, mai *se* e *quando* possono essere scoperte le cose narrativamente essenziali.

Cinque principi di design:

1. **Scheletro autoriale, carne procedurale** [P-04]. Un *World Plan* (grafo di nodi: camere chiave, stazioni, set piece, connettori, ostacoli) viene generato una volta dal seed, validato e congelato. La geometria di dettaglio si genera dal plan solo quando serve.
2. **Moduli progettati a mano per le aree memorabili.** Aree narrative, punti di riferimento, stazioni: sempre moduli autoriali, inseriti dal plan. La procedura adatta *l'ambiente attorno*.
3. **Distribuzione geologica credibile.** I materiali seguono strati, filoni e contesti (non pioggia uniforme). Il giocatore impara a leggere la roccia.
4. **Non tutto deve premiare.** Alcune camere esistono per atmosfera, inquietudine, valore esplorativo. Budget di ricompense per area, non per camera.
5. **Validazione garantita.** Il plan viene scartato e rigenerato (deterministicamente) se non supera i controlli (§4.4).

### 4.4 Garanzie di validazione (requisiti di design)

| Garanzia | Descrizione |
|---|---|
| **Raggiungibilità** | Ogni nodo obbligatorio è raggiungibile dalla base con le capacità disponibili in quel punto della progressione. |
| **Regola dell'antecedente** [P-30] | Un ostacolo che blocca il percorso critico richiede solo strumenti i cui ingredienti sono ottenibili *prima* di quell'ostacolo. |
| **Regola dei permanenti** | Il percorso critico richiede solo strumenti *permanenti*, mai consumabili finiti. |
| **Percorsi alternativi** | Tra regioni consecutive esiste almeno un ciclo (≥2 percorsi disgiunti) dove possibile; ogni ostacolo non essenziale ha una via alternativa. |
| **Regola del ritorno** | Da qualunque punto raggiunto esiste un percorso di ritorno verso una stazione con le capacità possedute. Un passaggio unidirezionale sbocca sempre in un'area con ritorno (stazione, ascensore o loop). |
| **Budget risorse** | La somma di risorse generate copre ≥150% del fabbisogno di progressione (a difficoltà predefinita), anche con quantità ridotta. |
| **Raggiungibilità dei beat** | Tutti i beat narrativi principali sono piazzati su nodi raggiungibili, rispettando l'ordine parziale degli atti (§`NARRATIVE_DESIGN.md` §3). |
| **Recuperabilità zaino** | Lo zaino lasciato dopo una morte è sempre raggiungibile (§5.9). |

### 4.5 Persistenza del mondo [C-12]

Le modifiche del giocatore sono **delta** separati dalla generazione iniziale: gallerie scavate, depositi esauriti, strutture attivate, creature uccise/spostate, zaini lasciati, stati degli eventi. Nulla ricompare (depositi) o si richiude (gallerie), salvo crolli/allagamenti che sono eventi persistenti anch'essi. Dettagli in `TECHNICAL_DESIGN.md` §8.

---

## 5. Sistemi di gioco

Template per ogni sistema: **Descrizione · Comportamento · Interazioni · Priorità · Criteri di accettazione (CA)**.

---

### 5.1 SYS-01 — Movimento e controlli [C-22][C-24]

**Descrizione.** Movimento libero a 360° con joystick virtuale a sinistra; azioni a destra; camminata e corsa con pulsante dedicato.

**Comportamento.**
- Direzione analogica; velocità proporzionale all'inclinazione del joystick (zona morta ≈10%); diagonale normalizzata.
- Accelerazione/decelerazione fluide [B-03]: ~0,12 s per raggiungere la velocità, ~0,10 s per fermarsi.
- Velocità iniziali [B-03]: camminata 3,0 celle/s; corsa 5,0 celle/s.
- **Corsa**: pulsante dedicato (hold, con opzione toggle in accessibilità). Nessuna stamina (non esiste un quarto parametro [C-16]). Il costo della corsa è il **rumore** ([P-22], §5.11): attira creature sensibili e riduce la capacità di ascoltare.
- Sovraccarico: vedi §5.13.
- Animazioni a 8 direzioni; direzione di sguardo separata dalla direzione di movimento quando si interagisce (si guarda il bersaglio).
- Collisione con celle solide su griglia (§`TECHNICAL_DESIGN.md` §9, [P-07]); scivolamento lungo gli spigoli.

**Interazioni.** Rumore (creature), peso (velocità), acqua (rallentamento), gas/crolli (movimento obbligato di fuga), camera (anticipo), UI (layout configurabile).

**Priorità.** S.

**CA.**
- Latenza input→movimento visibile ≤ 100 ms su dispositivo di riferimento.
- Nessun «scatto» sugli spigoli: attraversare un varco largo 1 cella con joystick impreciso riesce nel ≥95% dei tentativi (test di playtest).
- 60 fps stabili durante il movimento con chunk streaming (§`TECHNICAL_DESIGN.md` §18).
- Joystick e pulsanti utilizzabili con pollici di dimensioni diverse (test con ≥5 persone) e in modalità mancini.

---

### 5.2 SYS-02 — Camera [C-24]

**Descrizione.** Camera top-down dinamica, fluida, con lieve anticipo nella direzione del movimento.

**Comportamento.** Anticipo (look-ahead) ≈ 2–3 celle nella direzione di movimento con smorzamento; zoom fisso (la leggibilità del pixel art non ammette zoom libero); snap ai pixel logici; vincoli ai bordi del mondo; scossoni (shake) controllabili e disattivabili (accessibilità).

**Interazioni.** HUD (area visibile ridotta dal joystick: il personaggio è tenuto leggermente sopra il centro, ≈40% dall'alto, per non essere coperto dai pollici), eventi horror (micro-scosse), accessibilità.

**Priorità.** S.

**CA.** Il protagonista non è mai coperto dai controlli; nessun jitter percepibile con snap; shake disattivabile senza perdere informazioni di gioco.

---

### 5.3 SYS-03 — Interazione contestuale [C-23]

**Descrizione.** Un pulsante principale riconosce l'elemento davanti al protagonista e propone l'azione corretta: scavare, estrarre, analizzare, raccogliere, attivare, aprire.

**Comportamento.**
- **Bersaglio**: l'elemento interagibile più prioritario nel cono frontale (portata ≈1,2 celle). Priorità: oggetto/entità > deposito > terreno scavabile.
- L'icona del pulsante cambia con l'azione; il bersaglio ha un contorno evidenziato (lo stesso schema, non colore soltanto, [P-39]).
- **Classi di interazione** [P-19]:
  - *Standard* (raccogliere, estrarre, scavare, leggere): tap o hold con anello di progresso.
  - *Importanti* (attivare strutture, aprire sigilli, azioni irreversibili o narrative, usare oggetti chiave): **hold lungo ≈0,6 s con anello e icona esplicita**, mai una pressione accidentale [C-23].
- Se più azioni sono possibili, il pulsante principale esegue la prioritaria; un pulsante secondario compare solo quando serve (es. «Scansiona»).
- Nessuna azione distruttiva o irreversibile con un solo tap involontario. **Alternativa accessibile** al hold: tap + conferma esplicita (impostazione di accessibilità).

**Interazioni.** Scavo, estrazione, inventario, Archivio, strutture, zaini, accessibilità (alternativa al hold).

**Priorità.** S.

**CA.** In test, ≥90% dei nuovi giocatori esegue l'azione corretta al primo tentativo senza istruzioni testuali; nessuna azione importante attivata involontariamente in 20 minuti di playtest per giocatore.

---

### 5.4 SYS-04 — Scavo delle gallerie [C-13]

**Descrizione.** Rimuove terreno e roccia, apre passaggi, crea collegamenti, può rivelare cavità e depositi; **non garantisce materiali**.

**Comportamento.**
- **Bersaglio** [P-35]: la cella solida davanti al protagonista (preferenza per le 4 direzioni cardinali, con assistenza per le diagonali). Evidenziata.
- **Durezza per classe** [B-06]: H1 terra/detriti · H2 roccia tenera · H3 roccia · H4 roccia dura · H5 cristallo massiccio / strutture rinforzate · H∞ indistruttibile (roccia di confine, materiale anomalo, strutture).
- **Tempo di scavo** = tempo_base(H) ÷ potenza strumento. Valori iniziali [B-06]: tempo_base H1 0,35 s · H2 0,8 s · H3 1,6 s · H4 3,2 s · H5 5,0 s. Potenza: Piccone base 1,0 (fino a H3) · Piccone rinforzato 1,6 (fino a H4) · Trivella elettrica 2,5 (fino a H5, consuma Energia).
- Uno strumento insufficiente non scava e dà un feedback chiaro («troppo duro»: suono sordo, scintille, nessuna crepa).
- **Feedback progressivo**: crepe a 3 stadi, frammenti, polvere, suono specifico per materiale; il colpo finale ha un suono e un frammento distinti.
- **Resa**: la roccia comune produce *detriti* senza raccolta automatica; materiale utile solo da tabelle geologiche («non garantisce sempre»). I detriti non pesano finché non raccolti volontariamente (utili per puntelli/barricate, §5.10).
- **Cavità e rivelazioni**: scavare può aprire in cavità, sacche di gas, falde, vene nascoste, passaggi nascosti.
- **Rumore** [P-22]: scavare produce rumore (raggio dipendente dal materiale e dallo strumento).
- **Stabilità**: vedi §5.10 (crolli solo in geologia «fragile» leggibile).
- **Limiti**: non si scava verso il basso o l'alto [P-36]; gli spostamenti verticali avvengono solo attraverso connettori. I livelli hanno una roccia di confine indistruttibile.
- **Persistenza**: ogni cella scavata è un delta salvato.
- **Interazione con depositi**: scavare una cella con deposito **intatto** lo danneggia (resa 25%, [P-35]) — incentivo a *leggere* e a estrarre prima di scavare.

**Interazioni.** Estrazione, rumore/creature, crolli, gas/acqua (aprire una cella può liberare gas o allagare un settore), mappa (nuove celle esplorate), peso, Energia (trivella).

**Priorità.** S.

**CA.**
- Un giocatore nuovo capisce senza testo che «roccia scura/venata = più dura» entro 10 minuti (test).
- Scavare 100 celle consecutive non genera cali sotto i 55 fps.
- Ogni cella scavata si ripresenta aperta dopo salvataggio/caricamento (test automatico).
- Nessun tunnel scavato può causare softlock (vedi §4.4).

---

### 5.5 SYS-05 — Estrazione dei depositi [C-13]

**Descrizione.** Interessa vene minerarie riconoscibili; quantità limitata; durezza e strumento determinano il tempo; depositi esauriti in modo persistente.

**Comportamento.**
- Un **deposito** è un overlay su una cella (solida o a terra) con tipo, durezza e quantità residua.
- Riconoscibile: sprite/venatura distinta per tipo, colore semantico ([P-39]), scintillio (non rumoroso), scanner (conferma, non scopre dal nulla).
- **Estrazione** = azione separata dallo scavo: hold sulla vena, progressione con feedback, produce 1–3 unità per «colpo completato» fino a esaurimento [B-07].
- Cluster di 4–20 celle-vena per giacimento; quantità totale finita; **nessuna rigenerazione** [C-13].
- A esaurimento la vena diventa roccia sterile (visivamente distinta) e l'evento è salvato nel delta.
- Con difficoltà «Quantità risorse» (§5.23) varia la **resa per unità estratta**, non la generazione [P-18].
- Il peso totale e lo zaino pieno limitano naturalmente la quantità trasportabile.

**Anti-grinding.** Il budget globale (§4.4) garantisce risorse sufficienti ma mai in eccesso; i materiali più preziosi sono legati a luoghi, non a farming ripetibile. Nessuna ricetta richiede quantità tali da forzare sessioni di raccolta ripetitiva (target: ≤15% del tempo di gioco in raccolta pura, B-07).

**Interazioni.** Scavo, inventario/peso, base (lavorazione), progressione, difficoltà.

**Priorità.** S (un tipo), M (set completo).

**CA.** In test, il giocatore trova ≥1 giacimento per spedizione nelle regioni 1–2 senza strumenti di scansione; nessun playtester dichiara «grind» come problema in ≥3 su 5 sessioni; i depositi esauriti non ricompaiono mai (test automatico).

---

### 5.6 SYS-06 — Illuminazione e visibilità (gameplay) [C-27]

**Descrizione.** La luce è informazione e rischio. La lampada ambrata del minatore è lo strumento centrale. Altre fonti: cristalli, bioluminescenza, macchinari, anomalie, razzi.

**Comportamento.**
- Raggio della lampada e cono/alone dipendono dal livello della lampada e dall'Energia (§5.7).
- Oltre il raggio la visibilità cala a «sagome» nel buio profondo; **leggibilità del gameplay garantita**: pericoli e interagibili vicini emettono un lieve bagliore o contorno ([P-39]).
- Le creature **reagiscono alla luce** in modi diversi (attratte, respinte, indifferenti, accecate): elemento centrale della leggibilità e dell'evasione.
- I razzi luminosi (consumabili) illuminano un'area per ~30 s [B-10] e modificano il comportamento delle creature.
- Le sorgenti ambientali possono essere meccaniche (un cristallo che ferisce se toccato, una lampada da riattivare).
- **Luce di emergenza** [P-14]: a Energia 0 la lampada scende a una luce minima (≈2 celle), insufficiente per tenere lontane le creature fotosensibili, ma sufficiente per orientarsi: evita softlock e frustrazione, preserva il terrore.

**Interazioni.** Energia, creature, esplorazione/mappa (celle illuminate = scoperte), accessibilità (flash/tremolio), prestazioni (tier di qualità).

**Priorità.** S.

**CA.** Il giocatore riesce sempre a distinguere un muro da un passaggio entro 3 celle con luminosità schermo ≥40%; con la lampada al minimo la scena resta navigabile; sistema luci entro budget (§`TECHNICAL_DESIGN.md` §18).

---

### 5.7 SYS-07 — Energia [C-16]

**Descrizione.** Energia unica che alimenta lampada e dispositivi (scanner, trivella, bobina elettrica, attrezzatura subacquea [P-21]).

**Comportamento (valori iniziali [B-05]).**
- Capacità base 600 unità; la lampada consuma ≈0,4 u/s (≈25 min di luce continua); scanner ≈15 u per impulso; trivella ≈2 u/s mentre in uso; bobina ≈25 u/uso; attrezzatura subacquea ≈1 u/s sott'acqua.
- Ricarica gratuita e completa alla base; in spedizione con **celle energetiche** (consumabile, peso 0,8 kg) o punti di ricarica ambientali (limitati, narrativamente situati).
- Soglie visibili: la lampada si attenua a 25% e 10%; segnali sonori leggibili.
- **Mai a zero senza rete di sicurezza**: luce di emergenza [P-14].
- Con 0 Energia i dispositivi sono spenti. **Sott'acqua** [P-21]: l'attrezzatura richiede un'Energia minima per immergersi (≥25%, [B-05]), avvisa a 30/15/5%, e i passaggi sommersi hanno **sacche d'aria** garantite dal plan; a 0 Energia sommersi l'annegamento è graduale e telegrafato. Non esiste nessuna risalita automatica.

**Interazioni.** Illuminazione, scanner, trivella, acqua, creature (luce), difficoltà «Consumo energia».

**Priorità.** S.

**CA.** Un giocatore attento completa una spedizione tipica da 20 min senza restare senza luce; il consumo è leggibile (barra e attenuazione); nessuna morte per Energia esaurita sott'acqua senza almeno 2 avvisi.

---

### 5.8 SYS-08 — Salute, danni e morte [C-16][C-18]

**Descrizione.** Salute (0–100 [B-04]). Il danno ha fonti leggibili (crollo, gas, acqua, creature, anomalie).

**Comportamento.**
- Ferite con feedback chiari (suono, schermo, direzione); invulnerabilità breve dopo il colpo (≈0,8 s) per evitare combo ingiuste.
- **Recupero** [P-15]: nessuna rigenerazione a salute piena; recupero lento fino al 40% quando non in pericolo da ≥20 s [B-08]; oltre questa soglia solo con kit medici o alla base/stazione.
- Danni molto alti (crollo diretto, gas senza maschera) sono sempre preceduti da un **avviso** (≥2 s di segnali visivi e sonori) [C-17].
- **Morte** (Salute = 0) [C-18]:
  1. Breve transizione (non una cutscene lunga).
  2. Il protagonista ritorna alla base.
  3. Lo zaino **resta nel luogo della morte** (§5.9) con contenuto intatto.
  4. Il punto è segnato sulla mappa.
  5. **Equipaggiamento (strumenti equipaggiati) rimane al protagonista** [P-11]: piccone, lampada, scanner e strumenti permanenti non si perdono mai. La barra rapida torna vuota (i consumabili stavano nello zaino).
  6. Oggetti chiave e conoscenza (Archivio) non sono mai persi [P-12].
  7. La spedizione riparte dalla stazione scelta.
- **Nessuna penalità aggiuntiva** (niente perdita di progressione, XP, tempo); il costo è il recupero.

**Interazioni.** Zaini, mappa, difficoltà «Danni», creature, pericoli, Archivio.

**Priorità.** S.

**CA.** In test, ≥80% dei giocatori capisce la causa della propria morte; il recupero di uno zaino è tentato in ≥70% dei casi (indicatore di motivazione); nessuna morte in loop senza possibilità di recupero (§5.9).

---

### 5.9 SYS-09 — Zaini lasciati e recupero [C-18]

**Descrizione.** Alla morte si genera uno zaino con tutto il contenuto trasportato. Morti successive generano nuovi zaini senza cancellare i precedenti.

**Comportamento.**
- Lo zaino è un'entità persistente nel delta del chunk, con icona sulla mappa (con numero d'ordine e quota) [C-18].
- **Posizionamento**: nella cella sicura percorribile più vicina al punto di morte (non dentro roccia, non sommersa, non in un'area inaccessibile). Se il punto di morte era un pericolo (acqua profonda, crollo), lo zaino va nel punto di accesso più vicino, e la conseguenza ambientale resta.
- **Conseguenze ambientali** (modulate da difficoltà): creature nelle vicinanze, aree allagate/crollate, gas residuo. **Regola di recuperabilità**: dopo ogni conseguenza si verifica che esista un percorso verso lo zaino con strumenti già posseduti dal giocatore (inclusa la possibilità di scavare una deviazione); altrimenti la conseguenza viene ridotta.
- **Recupero**: interagire (azione importante). Il contenuto confluisce nell'inventario; se supererebbe il 125% di peso, si prende il possibile e il resto resta nello zaino (con marcatore).
- Più zaini: ciascuno ha la sua icona; non c'è limite di numero [C-18]. I dati sono compatti e istanziati solo nei chunk caricati.
- **Recupero assistito** (difficoltà): opzione «Zaino sicuro» che azzera le conseguenze ambientali (§5.23).

**Interazioni.** Morte, mappa, generazione/persistenza, peso, creature, Archivio.

**Priorità.** S (versione base), M (conseguenze ambientali).

**CA.** Test automatico: 1000 morti simulate in punti casuali producono sempre un zaino raggiungibile da una stazione con gli strumenti permanenti posseduti; salvataggio/caricamento preservano zaini e contenuto.

---

### 5.10 SYS-10 — Pericoli ambientali [C-17]

Tutti i pericoli sono **leggibili e prevenibili**. Ogni pericolo ha: segnale precoce (visivo+sonoro), contromisura, danno prevedibile.

**Crolli** [P-20].
- Solo in celle/zone con geologia **«fragile»** (roccia fratturata, volte larghe, zone già scavate di recente), riconoscibile con tessuto visivo specifico.
- Stati: *stabile → instabile* (crepe, polvere, scricchiolii) → *cedimento* dopo ≥2,5 s [B-12] con area di impatto segnalata a terra.
- Contromisure: **puntelli** (consumabile, aumenta la stabilità in raggio ≈3 celle), non scavare in aree fragili, spostarsi.
- Effetto: celle riempite da *macerie* (scavabili, mai muro indistruttibile); danno solo a chi sta nell'area segnalata.
- Può essere usato strategicamente contro le creature (far cadere una volta).

**Gas tossici** [P-20].
- **Zone** (non simulazione fluida) con densità a 3 livelli, riconoscibili dalla foschia, dal suono e dal rilevatore.
- Danno nel tempo (lento) senza **maschera filtrante** (consuma un filtro; permanente + consumabile); *ventilazione* aprendo un secondo passaggio riduce progressivamente la densità (soluzione sistemica leggibile).
- Gas infiammabile (solo regioni 2+): i razzi luminosi lì causano un'esplosione (avviso: simbolo sul razzo e suono) [I-02, priorità O].

**Acqua e allagamenti** [P-20][P-21].
- Acqua come **volumi discreti** (bacini) con stati: pieno, parziale, svuotato. Nessuna simulazione fluida.
- Guadi bassi rallentano; acqua profonda richiede **attrezzatura subacquea** (consuma Energia, §5.7).
- Aprire un varco verso un bacino può innescare un allagamento **scriptato** del settore connesso: riempimento progressivo con avviso, mai istantaneo. È reversibile con una **pompa portatile** (azione importante; consuma Energia).
- Allagamenti non rendono mai inaccessibile un percorso critico in modo permanente.

**Creature e anomalie**: §5.11 e §5.12.

**Interazioni.** Scavo, Energia, difficoltà «Conseguenze ambientali», mappa (zone note di pericolo segnabili), zaini, narrazione (certi pericoli sono luoghi memorabili).

**Priorità.** S (crolli base), M (gas), F (acqua e set completo).

**CA.** Ogni pericolo si manifesta con ≥2 segnali differenti (vista + udito) prima di infliggere danno significativo; nessun pericolo può bloccare in modo permanente un percorso critico; in playtest, ≥90% dei danni da pericoli ambientali è attribuito dai giocatori a un errore proprio e non a «sfortuna».

---

### 5.11 SYS-11 — Creature e combattimento difensivo [C-19]

**Descrizione.** Il protagonista è un tecnico, non un combattente. Il combattimento è prevalentemente difensivo; gli scontri sono evitabili; le creature sono riconoscibili e servono il mistero, non simulano un ecosistema.

**Principi.**
- **Ogni creatura ha un contratto di leggibilità**: silhouette distinta, firma sonora distinta, telegraph (preavviso) di attacco ≥0,5 s, debolezza/contromisura, modo di evitarla.
- **Nessun scontro obbligatorio**: ogni incontro è risolvibile con evasione, luce, distrazione, trappole o aggiramento [C-19].
- **Numero massimo di creature attive simultanee**: ≈8–12 [B-15] (prestazioni e leggibilità).
- Ogni creatura ha un **ruolo narrativo**: non esiste fauna «di riempimento» se non per atmosfera sparsa e tracce (scarsa e innocua).

**Strumenti difensivi** (in ordine di introduzione):
1. **Piccone** (colpo corto, recupero 0,6 s): respinge e *interrompe* gli attacchi in preparazione; non uccide quasi mai (danno minimo) [B-04].
2. **Razzi luminosi**: lanciabili, ≈30 s di luce; attirano/respingono/accecano secondo la creatura.
3. **Trappole** (a molla/filo; M): ostacolano, non uccidono in modo affidabile.
4. **Dispositivi elettrici** (bobina; M): stordimento in raggio breve, costo di Energia.
5. **Ambiente**: crolli intenzionali, gas, acqua, buio, puntelli.

**Comportamento.** Percezione (vista, udito, luce), stati (inattiva, in allerta, indagine, inseguimento, ritirata, ricerca), rumore del giocatore come attrazione ([P-22]). Dettagli IA in `TECHNICAL_DESIGN.md` §12; bestiario in `NARRATIVE_DESIGN.md` §8.

**Persistenza.** Creature uniche/tane (non fauna errante) sono entità persistenti con stato; la fauna errante si rigenera deterministicamente per chunk con contatore di visite; le creature uccise/neutralizzate in modo permanente restano tali [C-32].

**Interazioni.** Luce, rumore, scavo, crolli, gas, morte, narrazione, difficoltà «Pericolosità creature».

**Priorità.** S (un incontro scriptato), M (3–4 creature), F (bestiario completo).

**CA.** Ogni creatura è riconosciuta correttamente (nome interno o funzione) dopo il primo incontro da ≥80% dei playtester; ogni incontro ha ≥2 soluzioni dimostrate; nessuna creatura richiede riflessi <300 ms oltre al telegraph.

---

### 5.12 SYS-12 — Fenomeni anomali e direttore di tensione [C-09]

**Descrizione.** Elementi di horror psicologico: suoni senza provenienza, presenze ambigue, ambienti mutevoli, informazioni contraddittorie, alterazioni percettive.

**Comportamento.**
- **Direttore di tensione leggero** [P-23]: variabile `tensione` (0–100) alimentata da buio, tempo in aree nuove, Energia bassa, assenza di respiro; decade in luoghi sicuri. Programma **eventi ambientali** da pool autoriali con cooldown e guardrail.
- **Guardrail**: nessun evento durante menu/mappa/inventario/base; nessun evento nei 90 s successivi a un altro evento maggiore [B-09]; nessun evento che causi danno diretto mentre il giocatore è fragile (<25% salute) *senza avviso*; intensità ridotta con impostazioni di accessibilità.
- **Tipi di fenomeno**: suono senza fonte (con spazializzazione ambigua), sagoma ai bordi della luce (svanisce se illuminata), oggetto spostato rispetto alla memoria, stanza in stato alternativo ([P-24]), HUD con micro-interferenze *cosmetiche* (la salute/energia reali non mentono mai [P-23]), incongruenze di mappa (la mappa conserva ciò che si ricorda: le differenze emergono dal confronto, [P-10]).
- **Regola d'onore**: un fenomeno psicologico non danneggia mai il giocatore in modo non leggibile; se può ferire, è una minaccia con regole (vedi §5.11).
- **Parità con l'accessibilità**: i segnali sonori fantasma generano gli stessi indicatori visivi dei segnali reali (nessun vantaggio per chi usa gli indicatori) [C-34].

**Interazioni.** Audio, luce, creature, narrazione, mappa, accessibilità.

**Priorità.** S (1 evento), M (set base), F.

**CA.** In playtest, ≥70% dei giocatori riporta almeno un momento di «non sono sicuro di ciò che ho visto»; nessun fenomeno è descritto come «bug» o «ingiusto» da ≥2 su 5 giocatori; con «riduzione effetti» attiva nessun lampeggio >3 Hz.

---

### 5.13 SYS-13 — Inventario e peso [C-20]

**Descrizione.** Inventario basato sul peso, senza slot-Tetris.

**Comportamento.**
- **Peso in kg**, capienza base 25 kg [B-01] con potenziamenti dello zaino (fino a ≈45 kg).
- **Materiali raggruppati** (una riga per tipo, quantità e peso totale); **strumenti e consumabili distinti**; **reperti** in una sezione dedicata con protezione.
- **Reperti importanti** (documenti, campioni chiave): richiedono conferma esplicita per essere scartati; non si possono gettare accidentalmente; gli **oggetti chiave** (tessere, parti di progressione) sono fuori dallo zaino e senza peso [P-12].
- **Strumenti equipaggiati** (piccone, lampada, scanner, zaino, ecc.) distinti dagli oggetti trasportati [C-20]; il loro peso è incluso o trascurabile [B-01].
- **Peso complessivo sempre visibile** nell'HUD (indicatore compatto) e nell'inventario.
- **Sovraccarico** [C-20]:
  - ≤100%: normale.
  - 100–125%: velocità ridotta linearmente fino a ×0,65 a 125% [B-02], accelerazione peggiore, corsa limitata; manovre e fuga più difficili.
  - >125%: **non si può raccogliere altro**.
  - Se si supera il 125% per una causa non volontaria (recupero zaino), si prende il possibile.
- L'inventario **si apre in tempo fermo** (§5.21).

**Interazioni.** Movimento, estrazione, zaino perduto, base (deposito), UI, accessibilità.

**Priorità.** S (versione base), M (completo).

**CA.** Dopo 10 minuti il giocatore sa dire «quanto posso ancora portare» senza aprire l'inventario; le azioni in inventario sono eseguibili con ≤3 tocchi; nessuno scarto accidentale di reperti nei test.

---

### 5.14 SYS-14 — Equipaggiamento e barra rapida [C-21]

**Descrizione.** Equipaggiamento personalizzabile alla base; barra rapida configurabile **prima** della spedizione.

**Comportamento.**
- Slot di equipaggiamento (≈6): *strumento da scavo, lampada, scanner/dispositivo, zaino, protezione (maschera/tuta, M), dispositivo di discesa* (corda/rampino).
- **Barra rapida** (4–6 slot, [B-01]) per consumabili e dispositivi: razzi, cella energetica, kit medico, puntelli, trappola, bobina.
- Non modificabile in spedizione (decisione di preparazione, coerente con [C-21]); in spedizione si può solo cambiare l'elemento attivo tra quelli assegnati.
- Presets di equipaggiamento (2–3 salvabili) per ridurre attriti.

**Interazioni.** Inventario, base, interfaccia, progressione.

**Priorità.** S (minima), M.

**CA.** La preparazione di una spedizione richiede ≤60 s con preset; la barra rapida è raggiungibile col pollice destro senza coprire l'azione principale.

---

### 5.15 SYS-15 — Mappa multilivello, scanner, marcatori [C-25]

**Descrizione.** Mappa automatica delle zone esplorate, multilivello, marcatori personali, scanner geologico, nessun navigatore.

**Comportamento.**
- **Esplorazione**: una cella è «vista» se entro raggio di luce e in linea di vista (§`TECHNICAL_DESIGN.md` §11, [P-10]). La mappa **memorizza ciò che il giocatore ha visto** (snapshot), non lo stato attuale: eventuali cambiamenti (stanze mutevoli, crolli) emergono come differenze al ritorno.
- **Multilivello integrato** [C-25]: selettore di livello (quote in metri), livello attivo ad alta leggibilità, **livelli adiacenti attenuati** (≈30%) in sovrimpressione opzionale, icone dei collegamenti verticali, **zoom e pan touch** (pinch, drag, doppio tap = centra).
- **Marcatori personali**: 8 icone (pericolo, risorsa, sicuro, domanda, ecc.), max 100 totali [B-01]; creazione con pressione prolungata o dal pulsante «segna qui».
- **Segni automatici**: zaini perduti, stazioni, strutture attivate, ascensori; **nessun segnale della strada da seguire**.
- **Scanner geologico** (dispositivo, usa Energia): impulso (raggio 8–14 celle secondo livello) che rivela **cavità e anomalie non raggiunte** come «echi» sfumati; non traccia percorsi, non distingue sicurezza, può dare letture ambigue/instabili nelle zone anomale [N-07 compatibile]. Livello 3: sondaggio ±1 livello.
- **Piste** [P-42]: dall'Archivio, indizi testuali con zone approssimate (nessun waypoint preciso); **al massimo 8 attive**, compaiono solo dopo documenti letti, non sono un registro missioni.

**Interazioni.** Esplorazione, narrazione (Piste), persistenza, UI, scanner/Energia, zaini.

**Priorità.** S (mappa singolo livello), M (multilivello, marcatori), F (scanner avanzato).

**CA.** In test di orientamento, ≥80% dei giocatori ritrova la base o un punto segnato senza aiuti esterni entro tempi ragionevoli; la mappa si aggiorna in tempo reale senza cali di fps; le differenze di snapshot sono visibili ma mai fuorvianti sul gameplay (collegamenti verticali e passaggi reali sono sempre accurati, la discrepanza riguarda l'ambiente narrativo).

---

### 5.16 SYS-16 — Attraversamento verticale [C-26]

**Descrizione.** Ibrido: rampe automatiche, scale/passaggi interagibili, corde e dispositivi, ascensori e piattaforme permanenti, alcuni passaggi unidirezionali senza softlock.

**Comportamento.**
- **Rampe**: transizioni automatiche tra livelli adiacenti (cambio di livello senza interazione, con breve dissolvenza).
- **Scale e pozzi**: azione standard; i **pozzi** richiedono **corda/rampino** (permanente, si installa e resta), discesa libera, risalita con corda installata.
- **Ascensori e piattaforme permanenti**: attivati (azione importante), ripristinabili dalla narrativa; costituiscono le **stazioni di calata** [P-13].
- **Passaggi unidirezionali**: salti in pozzi, crolli, chiusure; sempre con **regola del ritorno** (§4.4): sbocco in area con ritorno o con modo di crearne uno.
- **Sblocco progressivo** delle stazioni: ogni stazione attivata diventa punto di partenza/arrivo delle spedizioni successive.
- **Rete di calata** [P-13]: le stazioni formano un **albero radicato nella base** (asse principale + stazioni satellite, ≈10–14 in tutto il gioco). Sono zone sicure (nessun pericolo né creatura), fisiche nel mondo, attivate da riparazioni/narrativa. Nessun teletrasporto libero e nessun consumabile di ritorno rapido in baseline.

**Interazioni.** Generazione (plan e connettori), mappa, base, progressione, salvataggio (posizione), zaini.

**Priorità.** S (rampa/scala), M (corda, ascensore), F (tutti).

**CA.** Nessun softlock in 1000 seed validati (§`TECHNICAL_DESIGN.md` §6); cambio di livello ≤0,6 s; tornare a una stazione attiva è sempre possibile da qualunque punto.

---

### 5.17 SYS-17 — Base e macchinari [C-14]

**Descrizione.** La base è un hub funzionale, non un gestionale. Struttura modulare progressiva: stanze e macchinari funzionali.

**Stanze e macchinari** [C-14]:

| Modulo | Funzione | Sblocco (proposta) |
|---|---|---|
| **Camera di comunicazione** | Radio/terminale principale; centro narrativo; console di salvataggio | Presente |
| **Deposito** | Magazzino senza gestione (materiali non trasportati) | Presente |
| **Banco di lavoro** | Crea strumenti, potenziamenti, consumabili | Presente (ricette limitate) |
| **Fornace** | Lavora materiali grezzi (lingotti, laminati, vetro) | Atto I |
| **Laboratorio** | Analizza campioni e reperti; produce risultati e sblocchi | Atto I |
| **Stanza di preparazione** | Equipaggiamento, barra rapida, preset | Presente |
| **Archivio** | Reperti, documenti, Piste, Bacheca ipotesi | Presente |
| **Terminale di scambio** | Commercio secondario a baratto [P-17]; fuori dall'MVP | Priorità F |
| **Stazione di calata** | Ascensore verso le stazioni sbloccate | Presente |

**Comportamento.**
- **Lavorazioni istantanee** [P-16]: nessun timer, nessuna coda; il tempo interno è fermo in base (§5.21). La fornace consuma carbone come combustibile. Poche lavorazioni (≈8 in tutto il gioco [B-20]).
- **Nessuna manutenzione obbligatoria** [C-14].
- **Sicurezza**: la base è un luogo sicuro meccanicamente; la narrativa può renderla inquietante (suoni, ritrovamenti), ma mai pericolosa. Zero eventi con danno in base.
- **Struttura modulare progressiva**: nuove stanze si sbloccano per **eventi narrativi e scoperte**, non per accumulo di risorse (principio anti-gestionale).
- **Deposito**: capacità praticamente illimitata (limite tecnico alto); nessuna gestione.
- **Base come mappa**: scena autoriale fissa (non procedurale).

**Interazioni.** Progressione, Archivio, equipaggiamento, salvataggio, tempo interno (fermo), narrativa.

**Priorità.** S (una stanza minima), M (set completo), F.

**CA.** Tutte le operazioni di base (preparazione, lavorazione, analisi, salvataggio) si completano in ≤90 s totali per ritorno tipico; nessuna operazione richiede più di 3 passaggi di UI; nessun giocatore riferisce «gestione della base» come attività dominante.

---

### 5.18 SYS-18 — Progressione e sblocchi [C-15]

**Descrizione.** Progressione ibrida basata su **materiali lavorati, campioni, reperti e scoperte scientifiche**. **Niente XP o punti ricerca generici.** La progressione tecnologica permette di superare ostacoli e raggiungere nuove aree, mantenendo percorsi alternativi.

**Meccanismo.** Un **Progetto** (blueprint) è una ricetta di strumento/miglioramento. Si sblocca per: (a) **analisi** di un campione/reperto specifico al laboratorio; (b) lettura di un documento; (c) scoperta ambientale (un dispositivo funzionante da copiare); mai per grinding. Si costruisce con **materiali lavorati** al banco/fornace.

**Catalogo strumenti iniziale (≈20; priorità in `DEVELOPMENT_ROADMAP.md` §9; sblocco da definire in fase di contenuto)**:

| Famiglia | Strumenti |
|---|---|
| Scavo | Piccone base → rinforzato → trivella elettrica |
| Luce | Lampada base → ampliata (batteria) → a cristallo |
| Scansione | Scanner base → avanzato → multilivello |
| Zaino | Capienza +5 kg ×4 livelli |
| Protezione | Maschera filtrante · isolamento elettrico · attrezzatura subacquea |
| Verticalità | Corda e rampino |
| Sicurezza | Puntelli (consumabile) · pompa portatile |
| Difesa | Razzi · trappole · bobina elettrica |
| Supporto | Kit medico · cella energetica |

**Matrice ostacoli/soluzioni** (valida per il percorso critico: ogni ostacolo ha almeno una soluzione con strumenti permanenti disponibili «a monte»):

| Ostacolo | Soluzione primaria | Soluzione alternativa |
|---|---|---|
| Roccia H4 | Piccone rinforzato | Aggirare tramite altro percorso |
| Roccia H5 / strutture rinforzate | Trivella elettrica | Passaggio di servizio o via alternativa |
| Gas tossico | Maschera filtrante | Ventilare con nuovo scavo; aggirare |
| Pozzo verticale | Corda e rampino | Ascensore/scala alternativa |
| Acqua profonda | Attrezzatura subacquea | Pompa portatile (drenare) |
| Scariche cristalline | Isolamento elettrico | Temporizzazione/schermi di cristallo |
| Sigilli di strutture | Oggetto chiave o analisi | Varchi di manutenzione (se la narrativa lo consente) |
| Creature di guardia | Evasione, luce, trappole | Tragitto alternativo |

**Interazioni.** Laboratorio, materiali, generazione (gating), narrazione (sblocchi legati a scoperte).

**Priorità.** S (nessuna progressione), M (primi 6–8 strumenti), F (catalogo completo).

**CA.** Il giocatore può spiegare «perché ho questo strumento» (legandolo a una scoperta) per ≥80% degli sblocchi; nessun sblocco richiede più di 20 min di sola raccolta.

---

### 5.19 SYS-19 — Archivio, reperti, documenti, analisi [C-07]

**Descrizione.** Il sistema che porta la narrazione ambientale e investigativa nelle mani del giocatore.

**Elementi.**
- **Documenti** (terminali, appunti, rapporti): testo breve (40–150 parole), con tipologia e fonte. Raccolti = registrati nell'Archivio all'istante, **indipendentemente dallo zaino** [P-12].
- **Reperti fisici**: oggetti trasportabili con scheda; il **campione fisico** serve per l'analisi; la **scheda** nell'Archivio persiste.
- **Analisi di laboratorio**: input = campione/reperto + eventuale strumento; output = **risultati autoriali** selezionati per stato (strumenti, flag), spesso **parziali o in contraddizione** con altre analisi/documenti. Mai un «tooltip di verità».
- **Archivio**: elenco di documenti, schede reperto, analisi, **Piste** [P-42] (domande aperte e indizi), e **Bacheca delle ipotesi** [P-25]: schede-ipotesi autoriali non valutative (il gioco **non dice mai** se hai ragione); il giocatore può contrassegnarle («plausibile», «dubbia», «scartata») e collegare evidenze; **nessun effetto meccanico sul gioco** salvo eventuali varianti dell'epilogo (Q-10).
- **Tracciamento della lettura** per evitare ripetizioni e per attivare beat.

**Interazioni.** Narrazione (flag e beat), base, mappa (Piste), accessibilità (lettura ingrandibile).

**Priorità.** S (un terminale e un reperto), M (Archivio, laboratorio, Piste), F (Bacheca).

**CA.** Il giocatore ritrova un documento letto in ≤3 tocchi; i risultati di analisi non risultano mai in contraddizione *non intenzionale* con i documenti (revisione narrativa); nessun contenuto narrativo richiede di recuperare uno zaino per essere letto.

---

### 5.20 SYS-20 — Commercio secondario [C-15]

**Descrizione.** Commercio limitato a componenti e consumabili comuni. Nessuna economia elaborata.

**Comportamento** [P-17].
- **Terminale di scambio** in base: **baratto** di materiali in rapporti fissi, scorte limitate che si rinnovano a **traguardi narrativi** (non a timer).
- Nessuna valuta, nessun prezzo variabile.
- La **controparte** è volutamente non definita (Q-08, N-15) e potenzialmente fonte di domande narrative; il sistema non dipende da questa decisione.
- Può cedere: componenti elettrici comuni, filtri, celle energetiche, razzi, kit medici; **mai** strumenti critici o reperti.

**Priorità.** F (non essenziale all'MVP).

**CA.** Il commercio non è mai necessario per completare la storia; cancellarlo dal gioco non lo rende impossibile.

---

### 5.21 SYS-21 — Tempo interno [C-31]

**Descrizione.** Tempo di spedizione per eventi e consumi.

**Comportamento** [P-43].
- **Avanza** durante esplorazione, scavo, estrazione e combattimento.
- **Si ferma** in inventario, mappa, menu, base e ricerca (laboratorio).
- **Nessun evento** durante la chiusura dell'app; l'app in background mette in pausa il gioco.
- Usato per: consumo di Energia, cicli di creature/eventi, allagamenti scriptati, tensione, tempi di analisi *non* (le analisi sono istantanee).
- Il tempo di gioco totale (statistico) è separato dal tempo di spedizione.
- **Nota di design (CX-22)**: aprire inventario/mappa mette il gioco in pausa e può essere usato per «pensare» durante un pericolo: è accettato (gioco single-player, nessuna competizione); le minacce in tempo reale hanno comunque telegraph e conseguenze.

**Priorità.** S.

**CA.** Nessun evento di gioco accade durante pause, menu, mappa o app in background (test automatico con simulazione di eventi di sistema).

---

### 5.22 SYS-22 — Salvataggio [C-32]

**Descrizione.** Salvataggio locale ibrido: automatico + console nella base.

**Comportamento** [P-28].
- **3 slot di campagna**.
- **Autosave** su: ingresso/uscita dalla base, cambio di livello, scoperte narrative, ogni N minuti di spedizione (≈3 min [B-18]), uscita app/pausa (Android).
- **Console di salvataggio** nella base: salvataggio manuale con punto di ripristino (copia del salvataggio corrente).
- **Persiste**: inventario, materiali, gallerie, depositi esauriti, posizione, strutture, creature ed eventi persistenti, progressione, zaini lasciati, mappa, marcatori, impostazioni di difficoltà, plan congelato [C-32].
- Integrità: scrittura atomica, backup rotante, checksum, versione di salvataggio con migrazioni (§`TECHNICAL_DESIGN.md` §16).
- Nessun cloud (offline [C-01]); esportazione manuale file di salvataggio: opzionale (O).

**Priorità.** S (salvataggio minimo), M (completo).

**CA.** Uccidere il processo in qualsiasi momento di una spedizione (test automatizzato 200 volte) non corrompe mai il salvataggio e fa perdere al massimo ≈3 minuti di progresso; round-trip salva/carica produce stato identico (hash).

---

### 5.23 SYS-23 — Difficoltà [C-33]

**Descrizione.** Difficoltà equilibrata predefinita e opzioni modificabili durante la partita.

**Comportamento** [P-18].
- Preset: **Narrativa** (pericoli minimi), **Equilibrata** (predefinita), **Severa**.
- Cursori indipendenti (modificabili in ogni momento dalle impostazioni) [C-33]:
  1. **Pericolosità creature** (Ridotta ×0,6 · Normale ×1 · Elevata ×1,4 [B-13]): salute, velocità, aggressività, raggio di percezione.
  2. **Quantità risorse** (×0,7 · ×1 · ×1,3): **resa per estrazione**, non generazione.
  3. **Danni** (×0,6 · ×1 · ×1,5).
  4. **Consumo energia** (×0,6 · ×1 · ×1,4).
  5. **Conseguenze ambientali** (Basse · Normali · Alte): intensità di crolli/allagamenti/gas e delle conseguenze alla morte; «Zaino sicuro» è l'estremo basso.
- **Regola tecnica**: la difficoltà agisce solo a *runtime* sul comportamento, mai sulla generazione deterministica (§`TECHNICAL_DESIGN.md` §6).

**Priorità.** M (cursori principali), F (completa).

**CA.** Cambiare un cursore ha effetto immediato e visibile; nessun cambio altera mondo generato o salvataggi; test automatico: cambiare difficoltà non cambia l'hash del mondo.

---

### 5.24 SYS-24 — Accessibilità [C-34]

Modulare. Dettaglio operativo:

| Area | Opzioni |
|---|---|
| **Controlli** | Layout joystick/azioni configurabile (posizione, dimensione, opacità); modalità mancini; joystick fisso/mobile; corsa e scavo in hold o toggle; sensibilità; riduzione dell'uso di gesti multitocco |
| **HUD** | Scala 80–150%; indicatori semplificati; peso/salute/Energia con forme+numeri |
| **Leggibilità** | Contrasto elevato con contorni su interagibili/pericoli; modalità daltonici (icone/forme in aggiunta al colore); font più grande per documenti; calibrazione luminosità iniziale ([P-39]) |
| **Luci ed effetti** | Riduzione tremolio/lampeggi (≤3 Hz garantiti), riduzione dello shake, dei **flash** e delle distorsioni percettive |
| **Vibrazioni** | Intensità/disattivazione |
| **Particelle** | Qualità: Alta/Ridotta/Minima |
| **Audio** | Volumi separati: **musica, effetti, ambiente** (+ master) [C-29]; **indicatori visivi** per i segnali sonori importanti (direzione, tipo, intensità) |
| **Contenuti** | Schermata iniziale con avviso fotosensibilità e contenuti maturi; scelta dell'intensità del body horror (Esplicito · Attenuato), default Esplicito dopo conferma, modificabile in seguito [P-27] |
| **Testi** | Lettura dei documenti con dimensione regolabile; (opz.) lettura vocale di sistema [O] |

**Priorità.** S (impostazioni basilari), M (set completo), F.

**CA.** Tutte le informazioni di gameplay critiche sono comunicate in ≥2 canali (vista+udito, o vista+forma+colore); nessun lampeggio >3 Hz con riduzione attiva; ≥1 revisione di accessibilità con giocatori con esigenze diverse prima del rilascio.

---

### 5.25 SYS-25 — Audio di gameplay [C-29]

**Descrizione.** Audio come atmosfera *e* informazione.

**Comportamento.**
- **Tema musicale centrale** con **variazioni regionali** (motivo riconoscibile con timbri/armonie diversi); la musica **non è continua**: cue brevi su scoperte, soglie e momenti di tensione, con lunghi silenzi (regola: ≥90 s di silenzio musicale tra cue, tranne set piece) [B-09].
- **Ambienti sonori** per regione e stanza: gocciolii, vento sotterraneo, acqua, scricchiolii, riverbero in funzione della geometria.
- **Firma sonora** per creatura e pericolo (mai due creature con firma simile).
- **Segnali visivi** per i suoni importanti [C-29][C-34].
- **Bus separati**: Master, Musica, Effetti, Ambiente (+ UI) [C-29].
- **Audio spaziale 2D** con attenuazione e filtro; i *suoni senza provenienza* usano posizioni ambigue.

**Priorità.** S (ambiente + 3–5 effetti + 1 cue), M, F.

**CA.** Con volume al 30% e senza musica il giocatore riconosce i pericoli principali dal suono; i bus sono regolabili individualmente e salvati.

---

### 5.26 SYS-26 — Interfaccia e HUD

**Layout (portrait)**:

```
┌──────────────────────────────┐
│ ♥ ■■■■■░░   ⚡ ■■■■■■░░  [≡]│  salute · energia · menu/mappa (alto)
│ Quota −48 m · Crosta   ⚖ 82%│  quota/regione · peso
│  [indicatori sonori ← ↗ ]    │  bordi: segnali sonori direzionali
│                              │
│                              │
│          (mondo di gioco)    │  personaggio ≈40% dall'alto
│                              │
│                         [R]  │  corsa
│   ◯ joystick     [Q][Q][Q]  │  barra rapida (arco, pollice destro)
│                  ( AZIONE )  │  pulsante contestuale grande
└──────────────────────────────┘
```

**Principi.** Target tattili ≥48 dp [P-01 UI nativa]; elementi in zone raggiungibili dai pollici; **safe area** e notch rispettati; HUD minimo (solo ciò che decide); testi di sistema brevi; documenti in una vista di lettura dedicata; schermata di pausa chiara (Impostazioni, Mappa, Inventario, Archivio da base, Salva se in base).

**Schermate**: HUD · Inventario · Mappa · Archivio (documenti, Piste, ipotesi) · Preparazione spedizione · Laboratorio · Banco/Fornace · Scambio · Impostazioni · Console salvataggio · Morte (breve).

**Priorità.** S (HUD minimo), M, F.

**CA.** ≥90% dei compiti principali eseguibili da giocatori nuovi senza tutorial testuale esteso; nessun elemento interattivo <48 dp (verificato su ≥3 densità schermo).

---

### 5.27 SYS-27 — Generazione del mondo (vista design)

Vedi §4.3–4.5 e `TECHNICAL_DESIGN.md` §6–8. Requisiti di design riassunti:

- **Deterministica da seed** [C-12]; **un seed tecnico per campagna**, scelto alla nuova partita (casuale; inserimento manuale opzionale, priorità O) e salvato. Il seed varia **solo la geografia**: documenti, beat e storia sono identici per ogni seed (Q-16, Q-20).
- **Plan globale validato e congelato** nel salvataggio; chunk generati on-demand dal plan [P-04].
- **Caricamento progressivo** per chunk/zone [C-12].
- Nessun ambiente vuoto/ripetitivo: **budget di interesse** per area (almeno un elemento di riconoscibilità ogni ≈2 chunk percorsi: un modulo, un punto di riferimento, un fenomeno, un suono).
- **Memorabilità**: ogni regione ha 5–8 aree memorabili autoriali e 20–40 moduli intercambiabili [P-38].
- **Non ogni camera premia** [C-12].

**Priorità.** S (generazione di 2 livelli + plan minimo), M (Regione 1+), F.

**CA.** Stesso seed → stesso mondo bit a bit (test su 100 seed); l'ordine di visita non cambia il mondo; ≥99% dei seed supera la validazione entro 10 tentativi (S10; limite tecnico N=20); tempo di generazione di un chunk ≤50 ms (worker o single-thread spalmato [P-05]) e ≤2 ms/frame di costi sul thread principale [T-04].

---

## 6. Interfaccia, audio e grafica (sintesi)

Dettagli: `ART_DIRECTION.md` (grafica, UI, VFX) e `TECHNICAL_DESIGN.md` §10, §17 (luci, audio).

- **Risoluzione**: mondo a risoluzione logica ridotta con scala intera (≈270×600 su 1080×2400), UI nativa separata [P-01].
- **Tile 16×16**, protagonista 24×32 [P-02].
- **Illuminazione** quantizzata con dithering ordinato per mantenere il look pixel art [P-09].
- **Palette semantica**: ambra = umano/lampada; ciano-turchese = cristalli/energia; verde = biologico; rosso-rosa = carne/danger; viola-bianco = anomalia (riservato) [P-39].

---

## 7. Bilanciamento

Tutti i valori sono **punti di partenza** [B-nn]; il registro completo è in `OPEN_QUESTIONS.md` §4. Principi di bilanciamento:

1. **Scarsità percepita, non reale**: le risorse sono finite ma sufficienti (budget ≥150%).
2. **Tensione prima del danno**: la paura nasce da consumo di luce e incertezza; il danno è raro e leggibile.
3. **Nessuna build dominante**: il piccone non diventa un'arma; le trappole non rendono banali le creature.
4. **Ritmo**: in media sulla regione ≈1 fonte di interesse (scoperta, presagio o sola inquietudine) ogni 5–8 minuti di esplorazione, ≈1 tensione maggiore ogni 8–12 minuti [B-09].
5. **Test**: il bilanciamento si decide con playtest (§`DEVELOPMENT_ROADMAP.md`), non a tavolino.

**Tabella parametri iniziali (estratto)**

| Parametro | Valore iniziale | ID |
|---|---|---|
| Capienza zaino base / max | 25 kg / 45 kg | B-01 |
| Sovraccarico: massimo / penalità velocità | 125% / ×0,65 | B-02 |
| Camminata / corsa | 3,0 / 5,0 celle/s | B-03 |
| Salute massima | 100 | B-04 |
| Capacità Energia / lampada | 600 / 0,4 u/s | B-05 |
| Tempo base scavo H1..H5 | 0,35 / 0,8 / 1,6 / 3,2 / 5,0 s | B-06 |
| Resa estrazione per colpo | 1–3 | B-07 |
| Rigenerazione salute | fino al 40% dopo 20 s senza pericolo | B-08 |
| Intervallo minimo tra eventi maggiori | 90 s | B-09 |
| Durata razzo / raggio lampada | 30 s / ≈8 celle | B-10 |
| Avviso crollo minimo | 2,5 s | B-12 |
| Moltiplicatori difficoltà | vedi §5.23 | B-13 |
| Creature attive simultanee | 8–12 | B-15 |
| Durata spedizione tipica | 15–30 min | B-19 |

Esempi di **pesi iniziali** [B-01]: pietra 0,5 kg · minerale di ferro 1,2 · rame 1,0 · carbone 0,6 · cristallo 0,4 · campione organico 0,8 · razzo 0,2 · cella energetica 0,8 · kit medico 0,5 · puntello 1,5.

---

## 8. Materiali e produzione (set iniziale)

Meno materiali, più significato. ≈14 materiali + categorie anomale.

| Regione | Materiali grezzi | Usi |
|---|---|---|
| Crosta | Pietra, **minerale di ferro**, **rame**, **carbone**, legno/puntelli | Strumenti base, fornace, puntelli |
| Cristalline | **Cristallo ciano**, **cristallo turchese**, quarzo | Celle energetiche, lampade, isolamento |
| Falda | Sali minerali, argilla, rottami recuperati | Filtri, sigillanti, pompe |
| Ecosistema profondo | **Campioni organici** (biomassa, resina, spore) | Quasi esclusivamente **analisi e narrativa**; consumabili speciali |
| Zona sconosciuta | **Materiali anomali** (natura non definita [N-05]) | Analisi e narrativa; nessun uso economico |

**Lavorati** (poche lavorazioni, [P-16]): lingotto di ferro (ferro+carbone) · rame laminato · acciaio · vetro/lente (quarzo) · cella energetica (cristallo+rame) · filtro (carbone+sali). Nessuna catena oltre 2 passaggi.

---

## 9. Accessibilità (sintesi)

Vedi SYS-24 (§5.24). **Principio**: ogni funzione importante ha un canale alternativo; nessuna informazione critica solo con colore o solo con suono.

---

## 10. Durata e contenuti [C-30]

Obiettivo **indicativo** 20–30 ore **da validare** con test (a partire dalla misura reale di una regione completa); non va raggiunto con riempitivi (regola 11 di lavoro: qualità narrativa > quantità).

| Regione | Durata [C-30] | Budget di contenuti narrativi [P-38, B-14] |
|---|---|---|
| 1. Crosta | 3–5 h | 20–25 documenti, 3–5 scene ambientali maggiori, 6–8 moduli memorabili, 2–3 tipi di creatura/fenomeno |
| 2. Cristalline | 4–6 h | 20–25 documenti, 4–6 scene, 6–8 moduli, 3 tipi |
| 3. Falda | 4–6 h | 20–25 documenti, 4–6 scene, 6–8 moduli, 3 tipi |
| 4. Ecosistema profondo | 4–6 h | 18–22 documenti, 5–7 scene (body horror), 6–8 moduli, 3–4 tipi |
| 5. Zona sconosciuta | 5–7 h | 25–30 documenti, 6–8 scene, 8 moduli, 3–4 tipi + presenze ambigue |
| Finale / Post-game | 1–2 h + opzionale | vedi `NARRATIVE_DESIGN.md` §11 |

**Totale stimato**: ≈105–130 documenti, ≈25–35 scene ambientali, 12–15 tipi di creatura/fenomeno, ≈30–40 aree memorabili autoriali. **È un volume significativo per un operatore singolo (R-01)**; i budget sono provvisori [P-38] e vanno ricalibrati sui costi misurati a G3: se le stime risultassero eccessive, il **piano di riduzione** (`DEVELOPMENT_ROADMAP.md` §13) prevede di accorciare le regioni, non di diluire la qualità.

---

## 11. Matrice delle interazioni principali

| Sistema ↓ influenza → | Luce/Energia | Rumore/Creature | Peso | Mappa | Narrativa | Mondo/Delta |
|---|---|---|---|---|---|---|
| **Scavo** | Trivella consuma Energia | Rumore | Detriti opz. | Nuove celle | Rivela moduli | Celle modificate |
| **Estrazione** | — | Rumore lieve | Materiali | — | Giacimenti riconoscibili | Depositi esauriti |
| **Corsa** | — | Rumore forte | Rallenta con peso | — | — | — |
| **Lampada** | Consumo | Attira/respinge | — | Celle viste | Rivela scene | — |
| **Morte** | — | Conseguenze | Zaino lasciato | Marcatore | Mai perde conoscenza | Zaino nel delta |
| **Analisi** | — | — | — | Piste | **Principale motore** | Flag |
| **Eventi anomali** | Luce/flicker | Suoni senza fonte | — | Differenze snapshot | Atmosfera/indizi | Stati alternativi |

---

## 12. Guardrail anti-gestionale e anti-scope-creep

Controllo da applicare a ogni nuova proposta:

1. *Richiede un timer, una coda, una manutenzione o un'ottimizzazione di rapporti?* → rifiutare.
2. *Aumenta il tempo in base più del tempo in miniera?* → rifiutare.
3. *Introduce una nuova valuta, XP, albero abilità, livello del personaggio?* → rifiutare [C-15].
4. *Aggiunge un quarto parametro di sopravvivenza (fame, sete, ossigeno, stamina, sanità)?* → rifiutare [C-16].
5. *Rende il combattimento ripetibile o necessario?* → rifiutare [C-19].
6. *Spiega ciò che l'anomalia è?* → rifiutare senza approvazione [C-08].
7. *Sposta il baricentro da «cosa scopro» a «cosa produco»?* → rifiutare [C-04].
