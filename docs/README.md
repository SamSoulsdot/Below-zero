# BELOW ZERO — Documentazione di pre-produzione

Versione 0.1. **Nessun codice e nessun progetto Godot in questa fase** [C-35].

## Documenti

| File | Contenuto |
|---|---|
| [`GDD.md`](GDD.md) | Visione, pilastri, loop, 27 sistemi (descrizione · comportamento · interazioni · priorità · criteri di accettazione), bilanciamento, accessibilità, contenuti |
| [`NARRATIVE_DESIGN.md`](NARRATIVE_DESIGN.md) | Struttura del mistero **senza verità definita**, atti e beat, rivelazioni, documenti, creature, body horror, horror psicologico, ritmo, finale e post-game |
| [`TECHNICAL_DESIGN.md`](TECHNICAL_DESIGN.md) | Architettura Godot 4/GDScript: scene, generazione deterministica (World Plan + chunk), persistenza a delta, scavo, luce, IA, eventi, mappa, input, salvataggi, Android |
| [`ART_DIRECTION.md`](ART_DIRECTION.md) | Linguaggio visivo, palette semantica, pixel density, asset modulari, luce, animazioni, creature, HUD, pipeline originale |
| [`DEVELOPMENT_ROADMAP.md`](DEVELOPMENT_ROADMAP.md) | Spike M0, **vertical slice**, MVP, milestone, dipendenze, rischi, gate, test di qualità, Piano B |
| [`OPEN_QUESTIONS.md`](OPEN_QUESTIONS.md) | **Registro di tutti gli ID**: confermati, proposte, ipotesi, parametri, slot narrativi, verifiche tecniche, rischi, domande al committente, contraddizioni |

## Convenzione dei tag (valida in tutti i documenti)

`[C-nn]` confermato · `[P-nn]` proposta da approvare · `[I-nn]` ipotesi di lavoro · `[N-nn]` slot narrativo non definito · `[B-nn]` da bilanciare · `[T-nn]` da verificare · `[R-nn]` rischio · `[Q-nn]` domanda aperta.
Una decisione vive **solo** nel registro; gli altri documenti citano l'ID.

## Controllo qualità finale (esito)

| Verifica | Esito |
|---|---|
| Tutti gli ID citati nei documenti sono definiti nel registro | Verificato con script (0 ID orfani) |
| Contraddizioni del concept individuate e trattate | 24 (`OPEN_QUESTIONS.md` §9) |
| La verità sull'anomalia/segnale/evento iniziale è lasciata aperta | Sì: 15 slot N, nessuno assegnato; esempi marcati «non canone» |
| Gameplay loop centrato su narrazione/esplorazione | Sì: il loop è guidato dalla domanda (Archivio → Piste → spedizione); il costo della morte è il recupero, non la perdita di progressione |
| Generazione che non rompe il ritmo narrativo | Sì, per progetto: beat ancorati a moduli autoriali nel World Plan, validati con simulazione di progressione |
| Contenuti principali raggiungibili | Garantito da validatore (regola dell'antecedente, dei permanenti, del ritorno) — **da dimostrare in M0/M1** |
| Sistemi eccessivamente complessi | Tagliati: niente fisica sul terreno, niente fluidi, niente behavior tree/ECS; commercio e Bacheca ipotesi a priorità F |
| Fattibilità Android | Plausibile ma **non provata**: 9 spike in M0 prima di qualsiasi sviluppo |
| Vertical slice rappresentativa | Sì: copre i 3 rischi maggiori (tecnico, di design, di identità) |

## Rischi principali

1. **R-01 Volume dei contenuti** (20–30 h, 5 regioni) rispetto al team: da ricalibrare dopo la slice e l'MVP.
2. **R-04/R-05 Prestazioni Android** di luce e generazione in GDScript.
3. **R-02/R-03 Coerenza narrativa** senza verità approvata + generazione procedurale.
4. **R-17 Orientamento** senza navigatore.
5. **R-18/R-11 Determinismo e compatibilità dei salvataggi** tra versioni.

## Prossimo passo consigliato

1. Rispondere alle domande **Q-01, Q-05, Q-13** (team, lingue, dispositivo di riferimento) e approvare o respingere le proposte critiche **P-01, P-03, P-04, P-11, P-12, P-13**.
2. Avviare **M0** (spike S1–S9 su dispositivo reale) e la **Writer's Bible v0** (gate G-N1).
3. Procedere alla **vertical slice** solo dopo il Gate G0.
