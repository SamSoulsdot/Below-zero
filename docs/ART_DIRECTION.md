# BELOW ZERO — Art Direction

> Versione 0.2 — baseline (2026-12-13). Le decisioni sono tracciate in `OPEN_QUESTIONS.md`; il tag `[P-nn]` indica una scelta di progetto con stato di valutazione nel registro (non più «proposta non esaminata»).
> Legenda: **[C-nn]** confermato · **[P-nn]** proposta · **[T-nn]** da verificare · **[B-nn]** da bilanciare. Registro in `OPEN_QUESTIONS.md`.
> Le **dimensioni, i colori esadecimali e i numeri di frame** sono proposte di partenza da validare nella scena di prova «Asset Gym» (§12.3).

---

## 1. Linguaggio visivo

### 1.1 Visione

Pixel art indie **dettagliata, curata e coerente**, **scura e cinematografica** [C-03]. Il gioco è fatto di *luce che scava nel buio*: ciò che si vede è sempre il risultato di una scelta di illuminazione. Il dettaglio non è quantità di pixel ma **intenzione di ogni cluster**.

### 1.2 Cinque principi

1. **La luce è il disegno.** Le forme si leggono per contrasto di luce; i valori scuri sono *profondi ma mai fangosi*; il nero puro è raro.
2. **Leggibilità prima del realismo.** Una cella è sempre riconoscibile come *parete / pavimento / deposito / pericolo / interagibile* a colpo d'occhio, su schermo piccolo, anche in penombra.
3. **Colore semantico.** Ogni famiglia di colore ha un significato stabile (§3.3). Il viola-bianco è **riservato** alle anomalie.
4. **Orrore nel dettaglio e nella deformazione.** Il body horror vive in anatomie sbagliate, integrazione tra carne e struttura, riflessi umidi. Mai caos visivo: silhouette *prima*, dettaglio *dopo*.
5. **Coerenza materica.** Un solo «pennello»: stessa densità di pixel, stesso metodo di ombreggiatura, stessa filosofia di outline in tutti gli asset.

### 1.3 Riferimenti di tono (descrittivi, non da copiare)
Illustrazione cinematografica di cave e laboratori; fotografia di miniere e grotte con una sola fonte di luce; pixel art atmosferica indie con forte illuminazione; body horror *anatomico-industriale*. **Nessuna immagine generata da modelli di immagine** è usata nel gioco né versionata nel repository, nemmeno come moodboard (Q-15, chiusa); i riferimenti sono descrizioni testuali.

### 1.4 Prospettiva
**Top-down inclinata (3/4)** [C-03]: le pareti mostrano una faccia superiore e un fronte; le entità hanno profondità tramite y-sort; **nessuna rotazione di sprite** (il 3/4 non la sopporta). La luce proviene sempre «dall'osservatore» (lampada) con eventuali sorgenti secondarie coerenti.

---

## 2. Pixel density e risoluzione

### 2.1 Parametri base [P-01][P-02] — provvisori fino a G0 (verifica S9)

| Parametro | Valore proposto |
|---|---|
| **Tile logico** | 16×16 px |
| **Protagonista** | Frame 24×32 px (corpo ≈12×24 visibili; ancora ai piedi) |
| **Creature piccole / medie / grandi / set piece** | 16–24 px · 32×32 · 48×48–64×64 · 96×96 e oltre (a pezzi) |
| **Risoluzione logica del mondo** | **Derivata** dalla scala intera (`W_log = floor(W_fisica/k)`, 240–320 px; ≈270×600 su 1080×2400) — vedi `TECHNICAL_DESIGN.md` §3.6 |
| **Scala di presentazione** | Intera (3×, 4×, 5×…) calcolata sulla larghezza fisica |
| **Filtro texture** | NEAREST, nessun mipmap |
| **Rotazione/scala sprite** | Vietata; scalatura solo per effetti di UI a multipli interi |
| **Snap** | Posizioni e camera agganciate al pixel logico |

**Perché 16 px e larghezza logica ≈270 px (caso di 1080 px fisici, k=4; il valore è derivato, non fisso [P-01])**: a 4× su un 1080×2400 il tile misura 64 px fisici (≈4–5 mm su telefoni da 6,5″): leggibile con la mano che regge il telefono; ≈17×37 celle visibili in verticale: abbastanza contesto per l'orientamento senza minimizzare i personaggi. **Da validare con test su dispositivo [T-06]**: se risultasse troppo grande/piccolo si valuta tile 12 o 20 *prima* della produzione di asset.

### 2.2 «Pixel density» e regole di coerenza
- **Un pixel = un pixel di gioco**: nessun mixel (pixel di dimensioni diverse), nessuna sub-pixel animation.
- **Dettaglio**: il personaggio (24×32) deve poter mostrare faccia/lampada/mani con ≥3 cluster di leggibilità; non oltre.
- **Anti-aliasing manuale** solo dove serve, mai applicato a forme non selezionate.
- **Outline**: *selettiva* (contorno scuro colorato, non nero puro) su personaggi e creature; ambienti con outline implicita da contrasto.
- **Dithering**: ammesso per transizioni di ombra/luce e per stati di trasparenza (**ordinato**, coerente con il Bayer del post-process).

---

## 3. Palette

### 3.1 Principi
Palette **globale limitata (≈64 colori)** + **rampe di regione** (≤16 colori ciascuna) per mantenere coerenza e consentire modifiche (es. tinte per stati di infezione). Rampe da **5–6 passi** con **spostamento di tinta** (ombre verso il freddo/viola, luci verso il caldo) per profondità cinematografica. Salvata come sorgente testuale e file `.gpl` in repo; ogni asset deve essere **indicizzato** a questa palette (script di verifica in pipeline).

### 3.2 Rampe proposte (esadecimali provvisori [I])

**Pietra fredda (neutri di sfondo, Crosta/Cristalline)**
`#07080C · #0D1018 · #151A24 · #1F2633 · #2B3445 · #3F4B61`

**Pietra calda / terra (Crosta)**
`#120D0A · #1F1611 · #33241A · #4E382A · #6F5340 · #94735A`

**Ambra — lampada, uomo, sicurezza**
`#2B1206 · #5A2A0A · #A24F10 · #E08A22 · #FFC15E · #FFE9B0`

**Ciano / turchese — cristalli, energia**
`#04222A · #0A4A5A · #138496 · #20C2C6 (turchese) · #5FE6EE (ciano) · #C8FCFF`

**Verde biologico — bioluminescenza, spore**
`#0F2418 · #1D4D2E · #2F8048 · #63C873 · #A8F08E · #E2FFC8`

**Carne / rosso-rosa — tessuto, danno, allarme**
`#1E0A0F · #4A1420 · #7E2434 · #B8445A · #E27E8E · #F8C4C8`

**Acqua — falda**
`#050F1A · #0B2540 · #144A73 · #2A7DA6 · #6CB9D6 · #BFE6F2`

**Metallo / macchinari**
`#14181C · #262E36 · #3C4650 · #6B7885 · #A7B3BE · #D9E0E6`
**Luci di segnalazione**: verde OK `#8CFF6A`, rosso `#FF3B30`, giallo `#FFD23A`.

**Anomalia — riservato (viola-bianco)**
`#150A2A · #3A1F6B · #6C45C8 · #A27EFF · #D9C6FF · #F7F0FF`

*(I valori sono punto di partenza; si verificano su display reali con luminosità ridotta e in modalità per daltonici.)*

### 3.3 Semantica del colore [P-39]

| Famiglia | Significato | Uso |
|---|---|---|
| **Ambra** | Umano, lampada, sicurezza, interazione | Lampada, luci di cantiere, evidenziazione interagibile |
| **Ciano/turchese** | Energia, cristallo, tecnologia | Cristalli, celle, scanner, HUD energia |
| **Verde** | Biologico (vivo, bioluminescente) | Creature, spore, tessuti |
| **Rosso-rosa** | Carne, danno, allarme | Salute, ferite, tessuti interni, pericolo |
| **Blu acqua** | Acqua, correnti | Falda |
| **Viola-bianco** | **Anomalia** (esclusivo) | Fenomeni, presenze, strutture anomale; non usato altrove |
| **Metallo grigio-blu** | Macchinari, strutture umane | Base, attrezzature |

**Regola**: nessun elemento di gameplay è identificato **solo** dal colore: forma, icona, animazione o suono lo accompagnano (daltonismo, [C-34]).

### 3.4 Valori e contrasto
- Gli elementi interagibili e pericolosi devono avere un **contrasto di luminanza ≥ 3:1** rispetto allo sfondo entro 3 celle dalla lampada.
- Il contrasto di UI per testo: ≥4,5:1.
- La palette è verificata in **tre condizioni**: luminosità schermo 100%, 50%, 30% (ambiente luminoso).

---

## 4. Dimensioni e modularità degli asset

### 4.1 Tileset ambientali

| Elemento | Specifica |
|---|---|
| **Tile base** | 16×16 px; atlanti 256×256 o 512×512 per set |
| **Autotile** | Blob a 47 varianti (o 16 + giunzioni) per ogni materiale di parete e pavimento |
| **Pareti 3/4** | Cella solida = faccia superiore + **fronte** (visibile quando la cella a sud è aperta, ≈6–8 px di altezza visiva); varianti per angoli e bordi; **da definire nell'Asset Gym** (due opzioni da confrontare) |
| **Materiali di parete per regione** | Crosta: 3 (terra, roccia, roccia dura) · Cristalline: 3 · Falda: 3 · Ecosistema: 3 + tessuto · Zona sconosciuta: 2 + strutture |
| **Pavimenti** | 3–4 varianti per regione + transizioni (+ fango, acqua bassa, macerie) |
| **Decal** | Crepe (3 stadi), sangue/fluidi, muffe, crescita (3 stadi), graffiti |
| **Props** | 16–48 px, 40–60 per regione |
| **Strutture (set piece)** | Composte da blocchi modulari; fino a 96×96 e oltre, spezzati in tile + sprite |

### 4.2 Modularità
- **Kit per regione**: set di tile + props + decal + luci + suoni + 5–8 set piece unici.
- **Varianti procedurali**: a livello di *scelta* del tile e del decal (per cella via hash), mai di trasformazione dello sprite.
- **Transizioni**: tile e props ibridi per le fasce di transizione (es. «roccia con cristalli incipienti»).
- **Moduli ambientali** (`.tscn`) usano **solo** tile e prop del kit; si evitano sprite unici fuori kit salvo i set piece.

### 4.3 Specifiche di export
- PNG indicizzati o RGBA con palette verificata; trasparenza 1-bit per sprite (niente alpha parziale tranne per effetti).
- Atlanti per regione: ≤2048×2048; ≈4–6 atlanti totali (UI separata).
- Nomi: `region_category_name_variant_frame.png` (es. `crosta_wall_rock_a_03.png`).

---

## 5. Illuminazione (direzione artistica)

### 5.1 Fonti e ruoli [C-27]

| Fonte | Colore | Ruolo |
|---|---|---|
| **Lampada del minatore** | Ambra (`#FFC15E` → `#FFE9B0` al centro) | Fonte principale; cono/alone con *bande* e leggera pulsazione; forma leggibile |
| **Cristalli** | Ciano/turchese | Luce fredda, abbagliante a tratti; riflessi; ombre colorate |
| **Bioluminescenza** | Verde pallido | Pulsazione lenta (≈0,3 Hz); alone morbido, mai a lampeggio rapido |
| **Macchinari** | Led verdi/rossi/gialli, bianco freddo | Indicano stati; mai decorativi gratuiti |
| **Anomalie** | Viola-bianco | Incoerenza luminosa: direzione sbagliata, ombre assenti, bande inverse |
| **Razzi luminosi** | Rosso-arancio intenso | Luce temporanea, scintille |

### 5.2 Regole
1. **Ambiente**: ogni regione ha un colore ambiente molto scuro (`CanvasModulate`) con tinta caratteristica; ombra ≠ nero (valore minimo ≈ `#07080C`).
2. **Bande di luce**: la luce è quantizzata in 5–6 livelli con **dither ordinato** (Bayer 4×4) per coerenza pixel art; evitare gradienti lisci.
3. **Ombre profonde** attorno alla lampada oltre il raggio; le **sagome** restano percepibili a 2–3 celle (leggibilità).
4. **Una sola fonte con ombre** (lampada) per budget [T-02]; le altre fonti sono *alone*, senza ombra proiettata.
5. **Bagliori di interazione**: elementi interagibili lievemente più luminosi (pulsazione lenta, contorno ambra) quando entro raggio.
6. **Riflessi**: acqua e metallo hanno riflessi puntuali con pixel di brillantezza (specular cluster); mai riflessi reali.
7. **Flicker**: ampiezza e frequenza limitate (≤3 Hz, ampiezza ≤20%); disattivabile; evitare l'effetto strobo [C-34].
8. **Anomalie luminose** *non* sono lampeggi: sono *contraddizioni* (ombra sbagliata, luce assente, luce da nessun luogo).

### 5.3 Test di leggibilità
Ogni regione viene verificata con: luminosità schermo 30/50/100%, lampada al 100% e al 10%, 3 dispositivi; esito: pareti/passaggi/pericoli distinguibili entro 3 celle.

---

## 6. Animazioni

### 6.1 Protagonista [C-24]

**Otto direzioni**, ottimizzate con **5 direzioni uniche + specchio** (S, SE/SW, E/W, NE/NW, N) se la simmetria lo consente; lampada e strumenti come **layer** separati per evitare duplicazioni.

| Animazione | Frame | fps | Note |
|---|---|---|---|
| Idle (respiro, sguardo) | 4 | 6 | Lampada oscilla leggermente |
| Camminata | 6 | 10 | Loop; passi sincronizzati con audio |
| Corsa | 6 | 12 | Postura inclinata; lampada sobbalza |
| Scavo (picconata) | 6 | 12 | *Frame d'impatto* al 4°; emette particelle/audio |
| Estrazione | 6 | 10 | Più attenta, movimenti brevi |
| Raccolta | 4 | 10 | — |
| Uso dispositivo/interazione | 4 | 10 | — |
| Lancio razzo | 5 | 12 | — |
| Ferita | 3 | 12 | Rinculo |
| Morte | 8 | 10 | Direzione libera, non esplicita; transizione |
| Sovraccarico | (variante) | — | Postura, passo più lento |
| Nuoto/immersione | 6 | 8 | Con attrezzatura subacquea |

**Stima**: 11 animazioni con frame propri (58 frame) × 5 direzioni ≈ **290 frame** a 24×32 (più la variante di sovraccarico) (+ layer strumenti 4 tier ≈ +120). Gestibile.

### 6.2 Creature
Contratto minimo per creatura [GDD §5.11]: **idle, movimento, telegraph (anticipazione), attacco/azione, reazione (ferita/luce), scomparsa/morte**; 4 direzioni + specchio dove possibile; i set piece usano animazioni scenografiche per parti (testa, arti, tessuti) invece di frame completi.

**Linee guida**:
- *Anticipazione leggibile*: il telegraph è una **posa distinta** + **suono** (≥0,5 s).
- *Peso e umidità*: movimenti con ritardi secondari (tessuti, gocce).
- Per body horror: **asimmetria**, ritmi irregolari, microscatti (limitati e riducibili).
- **Anomalie**: animazioni a *frame saltati* o contratte, **solo** se non lampeggiano oltre soglia.

### 6.3 Ambiente animato
Tile animati (acqua, cristalli, tessuti pulsanti, luci di macchinari) con ≤4–6 frame; fps basso (3–6); sincronizzati per cluster (evitare moire). Ogni animazione ambientale ha una versione *statica* per accessibilità/prestazioni.

### 6.4 Verifica delle animazioni
Ogni animazione è **verificata in scena reale** (Asset Gym e livello di prova) a **velocità reale su dispositivo**, in lampada ambra e in penombra. Checklist: anticipazione, impatto, ritorno, loop pulito, **pivot coerente**, nessun «pop», nessun frame ambiguo, silhouette leggibile a 1×.

---

## 7. Creature (direzione visiva)

### 7.1 Principi
1. **Silhouette unica** per creatura (riconoscibile in controluce e in ombra).
2. **Un elemento di colore semantico** (verde = biologico; rosso = carne; viola-bianco = anomalo) che comunica *categoria*.
3. **Anatomia inquietante, non gratuita**: deformazioni logiche (come se fossero evolute/adattate/danneggiate), integrazione con strutture; *nessun mostro generico*.
4. **Progressione**: dalle creature «quasi normali» (Crosta) a forme più alterate; l'ambiguità cresce verso la Zona sconosciuta (presenze con lacune visive e dithering).
5. **Riconoscibilità sonora e visiva** sempre abbinate (§GDD 5.11).

### 7.2 Classi di dimensione e budget

| Classe | Esempi (non canone) | Frame |
|---|---|---|
| **S** (16–24 px) | Roditore, colonia, sciame | 4–6 per animazione |
| **M** (32×32) | Strisciante, Risonante, Pallido, Fototropo | 6–8 |
| **L** (48–64 px) | Tessuto vivo, Figura deformata | 8 + parti |
| **XL** (set piece) | Grande Presenza | Composizione modulare scriptata |

**Totale previsto**: ≈15 creature/fenomeni (§`NARRATIVE_DESIGN.md` §6.4): ≈1000–1500 frame in tutto il gioco → richiede **riutilizzo** (palette swap, parti condivise) e *rigore* di priorità.

### 7.3 Presenze ambigue (non attaccabili)
Rese con **trasparenza dithering**, sfarfallio *non* oltre soglia, silhouette incompleta, assenza di ombra, bordi viola-bianco; **mai** nitide al centro della luce.

### 7.4 Body horror: regole visive
- **Integrazione**: tessuti che *attraversano* i tile (vene sulle pareti, membrane su macchinari): livelli (decal) in 3 stadi di crescita.
- **Riflessi umidi**: cluster speculari in due pixel, non gradienti.
- **Scene viscerali** (L4/L5): composizioni *pensate come tableau* con luce drammatica; **filtro di intensità** (Esplicito/Attenuato): per ogni asset L4/L5 esiste una versione attenuata (silhouette, riduzione dei dettagli) [P-27].
- Mai esporre **per effetto gratuito** (gratuità = failure narrativo, `NARRATIVE_DESIGN.md` §7.3).

---

## 8. Ambienti

### 8.1 Identità per regione [C-11]

| Regione | Forme | Materiali | Luce | Dettagli distintivi | Set piece di esempio (non canone) |
|---|---|---|---|---|---|
| **1. Crosta** | Gallerie lunghe, camere irregolari, puntellamenti, rotaie | Terra, roccia, legno, ferro arrugginito | Ambra, lampade di cantiere | Tracce umane, cavi, carrelli, scritte, gocciolii | Accampamento, deposito, ascensore principale |
| **2. Cristalline** | Geodi, pilastri, pareti sfaccettate | Roccia chiara, cristalli ciano/turchese | Ciano/turchese, riflessi | Cristalli come luce e pericolo, vapori | Cavità-camera cristallina, galleria risonante |
| **3. Falda** | Laghi, canali, rive, sifoni | Roccia umida, limo, metalli corrosi | Riflessi, luce dispersa | Acqua animata, relitti, passerelle | Lago ipogeo, sala sommersa |
| **4. Ecosistema** | Cavità curve, volte basse, tane | Tessuto, resina, ossa/chitina, roccia bagnata | Verde-spettrale pulsante | Membrane, escrescenze, tessuto su macchinari | Sala del tessuto, nido |
| **5. Zona sconosciuta** | Corridoi regolari, vani geometrici, scale anomale | Materiale anomalo, metallo liscio, strutture | Bianco freddo, viola-bianco | Proporzioni sbagliate, assenza di polvere, simmetrie | Atrio, sala centrale |

### 8.2 Punti di riferimento (landmark)
Ogni regione ha **5–8 landmark** *immediatamente riconoscibili* (sagoma unica, luce distintiva, suono): servono all'orientamento senza navigatore [C-25].

### 8.3 Mutazione visiva del mondo
Le **stanze mutevoli** e le **mutazioni** (§Narrative 6.5) hanno **varianti di tile e decal** coerenti, non modelli distinti: *crescita* (3 stadi), *alterazione* (colori, simmetrie), *assenza* (rimozione di elementi).

### 8.4 Base
La base ha un carattere **proprio**: calda, ambra, funzionale, *fragile*; stanze progressivamente più curate (è il luogo di sicurezza *e* di comprensione); piccoli segni che può «ascoltare» il resto della miniera (a livello narrativo, mai pericolo).

---

## 9. HUD e UI

### 9.1 Principi
- **Minimo e diegetico dove possibile**: valori essenziali sempre visibili (Salute, Energia, Peso); il resto contestuale.
- **Linguaggio visivo**: pixel art essenziale, cornici sobrie, colori semantici (§3.3), glifi chiari.
- **Risoluzione nativa** (non scalata dal mondo): testi nitidi, icone in pixel art a multipli interi [P-01].
- **Target tattili ≥48 dp**; separazione ≥8 dp; zone raggiungibili dal pollice (fascia inferiore).
- **Safe area** e notch rispettati.

### 9.2 Elementi

| Elemento | Specifica |
|---|---|
| **Salute** | Barra a segmenti + numero (accessibile); colore rosso-rosa; ferita = flash *limitato* e direzionale |
| **Energia** | Barra + icona lampada; ciano; stati a 25%/10% con *avvisi non solo di colore* |
| **Peso** | Indicatore compatto (icona zaino + %), colori a 3 stati + forma |
| **Joystick** | Cerchio con anello e perno; opacità regolabile; fisso/flottante |
| **Pulsante azione** | Grande (≥72 dp), icona dinamica, anello di progresso (hold); contorno ambra |
| **Barra rapida** | 4–6 slot ad arco, icone chiare, contatore |
| **Indicatori sonori** | Pulsazioni/frecce direzionali ai bordi con icona (creatura, pericolo, anomalia) |
| **Quota/regione** | Etichetta discreta (cambia in transizione) |
| **Mappa** | Pixel art: pareti sottili, aperti scuri, legenda minima, livelli sovrapposti; icone chiare |
| **Inventario** | Lista a righe con icona, nome, quantità, peso; sezione reperti con *sigillo* |
| **Archivio** | Interfaccia da «fascicolo»: carta/terminale; testo leggibile; modalità lettura |
| **Documenti** | Tipografia leggibile (§9.3); layout diverso per tipo (terminale, appunto) |

### 9.3 Tipografia
- **Pixel font** per elementi di gioco e UI breve (dimensione che al nativo supera 14 sp equivalenti).
- **Font di lettura** più leggibile (sans/mono semplice, anche pixel ad alta definizione) per i documenti lunghi: **≥16 sp**, regolabile fino a 150%.
- Licenze: solo font con licenza chiara (OFL o originali) [Q-06].
- Localizzazione: supporto di caratteri accentati e lingue latine (Q-05).

### 9.4 Feedback
- **Interazione**: contorno ambra del bersaglio + animazione dell'icona.
- **Danno**: vignetta rosso-rosa breve (accessibile), vibrazione opzionale.
- **Energia bassa**: lampada si attenua (diegetico) + indicatore.
- **Peso**: il personaggio mostra postura (diegetico) + indicatore.

---

## 10. Effetti visivi

### 10.1 Elenco e budget

| Effetto | Specifica | Costo / limite |
|---|---|---|
| **Polvere e detriti (scavo)** | 6–12 particelle per colpo, colore del materiale | `CPUParticles2D`, ≤40 simultanee |
| **Scintille** | Strumenti su roccia dura | ≤20 |
| **Crepe** | Decal in 3 stadi su cella | Sprite statico |
| **Gocciolii e vapore** | Particelle lente | ≤30 per scena |
| **Gas** | Foschia con shader semplice + particelle | 1 shader leggero |
| **Acqua** | Tile animato + riflessi puntuali + tinta | No fluido |
| **Spore** | Particelle lente verdi | ≤40 |
| **Lampada/razzi** | Luce a bande + scintille | §5 |
| **Crolli** | Polvere + frammenti + shake lieve | Shake riducibile |
| **Post-process** | Quantizzazione luce + dither + vignette | Shader a bassa risoluzione |
| **Distorsioni percettive** | Offset cromatico, ondulazione, tremolio | Solo eventi, riducibili, ≤3 Hz |
| **Hit/ferita** | Flash rosso ridotto, direzionale | Non strobo |

### 10.2 Regole
- **Nessun effetto a schermo intero** che oscuri il gameplay >1 s senza avviso.
- **Nessun lampeggio >3 Hz** o con contrasto elevato (soglie epilettiche) [C-34].
- Ogni effetto ha **versione ridotta** (accessibilità) e **versione off**.
- Effetti pre-baked quando possibile (spritesheet) invece di shader complessi.
- Su dispositivi bassi: particelle ridotte automaticamente (§`TECHNICAL_DESIGN.md` §18.5).

---

## 11. Leggibilità su schermi Android

### 11.1 Requisiti

| # | Requisito | Verifica |
|---|---|---|
| 1 | Pareti, aperture e pericoli distinguibili a 3 celle di distanza in penombra | Test su 3 dispositivi e 3 luminosità |
| 2 | Interagibili riconoscibili in ≤0,5 s | Test utente |
| 3 | Nessuna informazione critica solo per colore | Checklist di design + simulazione daltonismo |
| 4 | Testo UI ≥14 sp; documenti ≥16 sp | Misura |
| 5 | Target tattili ≥48 dp | Ispezione layout su 3 densità |
| 6 | Il personaggio non è coperto dai pollici | Test con mani diverse |
| 7 | Leggibile in esterni (luminosità alta) con calibrazione della luminosità iniziale | Test in luce diurna |
| 8 | Notch, barre di sistema, rapporti 19,5:9–21:9 | Matrice di dispositivi |
| 9 | Nessun elemento essenziale a meno di ≈2 mm dal bordo fisico | Ispezione |
| 10 | Pixel art nitida (scala intera) senza sfarfallio durante movimento | Test su device |

### 11.2 Calibrazione della luminosità [P-39]
Schermata all'avvio con **pattern di test** (simbolo appena visibile in ombra) per regolare un parametro di «gamma/lift» salvato; l'intero gioco dipende da un buon nero.

### 11.3 Modalità di leggibilità (accessibilità) [C-34]
**Alto contrasto**: contorni su interagibili e pericoli; **forma + colore**: ogni famiglia semantica ha anche un glifo; **riduzione dell'effetto**: nessuna distorsione percettiva visiva; **modalità daltonici** con palette alternative per i soli *segnali* (non per l'arte).

---

## 12. Pipeline degli asset originali [C-28]

### 12.1 Principi
- **Tutti gli asset sono originali e creati nel progetto**, pixel per pixel, con palette bloccata. **Nessuna immagine generata da modelli di immagine è usata come texture o sprite finale** [C-28]. Con **Q-21 (approvata)** gli asset sono di tre categorie: **(1) asset artistici originali** (pixel art disegnata o modificata manualmente), **(2) asset originali generati proceduralmente** (codice specifico del progetto, mantenibile e verificabile; sono quelli che l'operatore AI produce come pixel-map e script) e **(3) placeholder** (geometrie semplici, mai arte definitiva). Il codice non garantisce qualità artistica: la valutazione finale è fatta **in scena**, soprattutto per protagonista, creature, ambienti, animazioni e illuminazione. Ogni asset dichiara la categoria in `assets.csv`; i placeholder non escono dalla fase di prototipo come arte finale.
- Asset modulari, **palette e cluster coerenti**; **ogni asset è testato in scena reale** prima dell'approvazione.

### 12.2 Strumenti e pipeline [P-40, approvato con modifiche; Q-21 approvata]
- **Sorgenti**: file testuali versionabili (pixel-map con indici di palette, definizioni di animazione, parametri di atlas) + script generatori; palette in `.gpl`/testo.
- **Generazione**: script → PNG indicizzati e atlanti → import Godot; verifica automatica di palette (100% pixel in palette), dimensioni, pivot.
- **Aseprite** (o altro editor) solo se il proprietario fornisce o approva asset sorgente; i file binari grandi vanno in Git LFS **solo se necessario**.
- **Test visivo**: scena «Asset Gym» (§12.3) con rendering di riferimento; screenshot automatici solo con un renderer offscreen/display virtuale (il driver `--headless` non disegna). In M0 è stato dimostrato con Xvfb + Mesa llvmpipe (rendering software: valido per la resa, non per le prestazioni; `tools/check_game.py --visual`).
- Audio: fuori ambito di questo documento (Q-06).

### 12.3 Flusso di produzione

```
1. Brief (scheda asset: funzione, regione, dimensione, animazioni, palette)
2. Sketch / silhouette test (a 1×)
3. Pixel art come sorgente testuale (pixel-map + palette indicizzata bloccata [P-40]; Aseprite solo se il proprietario fornisce sorgenti)
4. Animazione (frame, timing, hitpoint, pivot)
5. Esportazione automatica (spritesheet + metadati)
6. IMPORT in Godot (atlante, TileSet / SpriteFrames, tag)
7. TEST nella scena «Asset Gym» (illuminazione reale, sfondo reale, 1×, su dispositivo)
8. Revisione (checklist §12.4)
9. Approvazione → merge (con versione e changelog)
```

**Asset Gym**: scena di prova con muri, pavimenti, lampada e luci della regione; mostra asset a scala reale su dispositivo; include i controlli: *luminosità 30/50/100%, lampada 100/10%, daltonismo, riduzione effetti*. Prima di produrre in massa un kit, si crea un **kit di riferimento ridotto** (1 regione, 1 materiale di parete, 1 pavimento, 3 props, protagonista idle/walk, 1 creatura, con luce della lampada) e lo si valuta nella Gym [T-06].

### 12.4 Checklist di approvazione

| Voce | Criterio |
|---|---|
| **Palette** | 100% pixel in palette; rampa corretta per la regione |
| **Silhouette** | Leggibile a 1× in controluce |
| **Densità** | Nessun mixel, nessun sub-pixel, outline coerente |
| **Modularità** | Si incastra con tile adiacenti, nessuna giunzione visibile |
| **Illuminazione** | Resa corretta con lampada/cristalli/penombra |
| **Animazione** | Anticipazione/impatto/ritorno chiari, loop pulito, pivot coerente |
| **Accessibilità** | Nessun lampeggio >3 Hz; non solo colore; versione ridotta presente |
| **Test in scena** | Verificato su dispositivo |
| **Naming/organizzazione** | Rispetta convenzioni |
| **Originalità** | Nessun asset di terze parti o AI come finale |

### 12.5 Gestione di volume e priorità
Ordine di produzione: **(1)** protagonista base + 1 kit di regione 1 + lampada + HUD minimo (Slice) → **(2)** kit Regione 1 completo + creature 1–3 → **(3)** Regioni 2–5 una alla volta → **(4)** set piece e polish. Il **riutilizzo** (palette swap, parti condivise, varianti procedurali) è raccomandato per rispettare R-15.

### 12.6 Versionamento
Sorgenti testuali (pixel-map, `.gpl`) in Git; Git LFS solo per eventuali binari grandi [P-40]; export in cartella generata (non modificare a mano); registro degli asset (`assets.csv`) con stato (bozza/approvato/finale).

---

### 12.7 Vincoli del modello operativo (operatore singolo)

- Il volume artistico è il principale rischio di produzione (R-15, R-20): ogni asset deve **riutilizzare** parti e palette (palette swap, parti condivise, varianti per hash), e il kit di riferimento va approvato prima di produrre in serie.
- Priorità degli animati: protagonista (5 direzioni + specchio) e creature con soli stati essenziali (idle, movimento, telegraph, azione, reazione).
- Ogni asset ha una **versione di prova** verificata in Asset Gym e, per la leggibilità, su dispositivo (D-09).
- Le decisioni su stile e qualità percepita richiedono l'approvazione del proprietario sul kit di riferimento, valutato in scena (Q-21 approvata; D-05, R-20).

---

## 13. Riepilogo dei vincoli artistici non negoziabili

1. Pixel art originale, coerente, **scura e cinematografica**, con **luce quantizzata e dither**.
2. **Scala intera**, NEAREST, nessuna rotazione di sprite.
3. **Colore semantico**, **viola-bianco riservato** all'anomalia.
4. **Leggibilità prima di tutto**, verificata su dispositivi reali.
5. **Nessun lampeggio >3 Hz**; ogni effetto ha versione ridotta.
6. **Nessuna immagine AI come asset finale.**
7. Ogni asset è **testato in scena reale** prima dell'approvazione.
