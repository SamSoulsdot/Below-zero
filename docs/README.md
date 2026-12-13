# BELOW ZERO — Documentazione di pre-produzione

**Versione 0.2 — baseline (2026-12-13).** La fase di sola documentazione [C-35] si è conclusa con l'avvio di M0, autorizzato dal proprietario il 2026-12-13: il progetto Godot esiste in `game/` (M1: primo prototipo giocabile, verificato solo nel container). Spike: S0 **Parziale** (`spikes/S0-ambiente.md`), S1–S10 non eseguiti; ogni altra misura è «Da verificare» [T-01…T-17] (T-16 verificata in parte). Le operazioni remote richiedono l'approvazione del proprietario [C-38].

## Documenti

| File | Contenuto |
|---|---|
| [`OPEN_QUESTIONS.md`](OPEN_QUESTIONS.md) | **Fonte unica di verità.** Registro di tutti gli ID con stato, motivazione, impatto, dipendenze, verifica e data: C-01…C-38, P-01…P-43, I-01…I-06, B-01…B-20, N-01…N-15, T-01…T-17, R-01…R-22, D-01…D-10, Q-01…Q-23, CX-01…CX-29 |
| [`GDD.md`](GDD.md) | Visione, pilastri, loop, 27 sistemi (descrizione · comportamento · interazioni · priorità · criteri di accettazione), bilanciamento, accessibilità, contenuti |
| [`NARRATIVE_DESIGN.md`](NARRATIVE_DESIGN.md) | Struttura del mistero **senza verità definita**, atti e beat, rivelazioni, documenti, creature, body horror, horror psicologico, ritmo, finale e post-game |
| [`TECHNICAL_DESIGN.md`](TECHNICAL_DESIGN.md) | Architettura Godot 4/GDScript: scene, generazione deterministica (World Plan + chunk), persistenza a delta, scavo, luce, IA, eventi, mappa, input, salvataggi, Android; modello operativo e ambiente di verifica (§23) |
| [`ART_DIRECTION.md`](ART_DIRECTION.md) | Linguaggio visivo, palette semantica, risoluzione derivata, asset modulari, luce, animazioni, creature, HUD, pipeline «pixel art come codice» (Q-21 approvata: tre categorie di asset, qualità valutata in scena) |
| [`RATIFICHE_NARRATIVE.md`](RATIFICHE_NARRATIVE.md) | Dossier decisionale su P-26, P-33 e P-37 (sezioni 0–4 storiche) ed esito vincolante della ratifica del 2026-12-13 (§5); in caso di conflitto prevale il registro |
| [`spikes/S0-ambiente.md`](spikes/S0-ambiente.md) | Report dello spike S0 (ambiente): esito **Parziale**; misure, criteri e limiti (export Android e CI non eseguiti) |
| [`DEVELOPMENT_ROADMAP.md`](DEVELOPMENT_ROADMAP.md) | Modello operativo e stime in sessioni (I-06), Fase 0 e spike M0 con criteri misurabili, prototipi, **vertical slice**, MVP, milestone, gate G0–G9, rischi, Piano B |

Configurazione di lavoro (alla radice): `CLAUDE.md`, `.claude/agents/` (implementation, qa-reviewer, documentation-auditor), `.claude/rules/`, `.claude/settings.json`. Controlli automatici: `python3 tools/check_docs.py`.

## Convenzione dei tag

`[C-nn]` confermato · `[P-nn]` scelta di progetto con stato nel registro (§2) · `[I-nn]` ipotesi · `[N-nn]` slot narrativo **non definito** · `[B-nn]` da bilanciare · `[T-nn]` da verificare · `[R-nn]` rischio · `[D-nn]` dipendenza · `[Q-nn]` domanda · `[CX-nn]` contraddizione.
Una decisione vive **solo** nel registro; gli altri documenti citano l'ID. In caso di conflitto prevale il registro.

## Esito della baseline v0.2

| Voce | Esito |
|---|---|
| Proposte P-01…P-43 | 43 con stato: Approvato 14 · Approvato con modifiche 26 · Richiede decisione del proprietario 0 (P-26, P-33, P-37 ratificate il 2026-12-13) · Rinviato a verifica tecnica 3 (P-02, P-08, P-09) · Respinto 0 in blocco (respinti singoli elementi, vedi registro §2) |
| Approvazioni | Prese dal responsabile tecnico nell'ambito della delega [C-36]; **ratificate dal proprietario il 2026-12-13: P-26, P-33, P-37**; ratifica consigliata per P-13, P-17, P-27 |
| Domande Q-01…Q-23 | Chiuse/approvate 10 (Q-01, Q-11, Q-12, Q-15…Q-21); parzialmente chiuse Q-09, Q-10; assorbita Q-04 in N-02; baseline adottata o proposta Q-05, Q-06, Q-07, Q-13; **decisione provvisoria Q-22** (minimo 3 GB RAM, fascia media, test su hardware fisico reale, dispositivo non identificato); aperte non bloccanti Q-02, Q-03, Q-08; rinviata Q-14; Q-23 aperta e rinviata |
| Contraddizioni CX-01…CX-29 | Tutte rivalutate; attive o con riserva: CX-07, 18, 19, 20, 24, 25, 27, 29 (CX-08 risolta con la ratifica di P-26); le altre nell'archivio storico (registro §9) |
| Slot narrativi N-01…N-15 | **Tutti non definiti.** Gli esempi nei documenti sono pattern non canonici |
| Verifiche tecniche | **Nessuna eseguita.** Godot e adb risultano assenti nel container (osservazione preliminare, T-16); misure su dispositivo dipendono dal proprietario (T-17, D-09) |
| Stime | In sessioni di lavoro di un operatore AI singolo, ≈500–850 sessioni; da ricalibrare a G3 e dopo la slice |

## Decisioni del proprietario ancora aperte (non bloccanti il lavoro documentale)

1. **Q-21 è approvata** (tre categorie: originali artistici, originali procedurali, placeholder; qualità valutata in scena). Resta da approvare il kit di riferimento (D-05).
2. **Q-22** — identificare e confermare esplicitamente il dispositivo fisico primario (requisito provvisorio: 3 GB RAM, fascia media) e la cadenza di test. **Q-23** (account Play, keystore, distribuzione, visibilità del repository, Writer's Bible) resta aperta e rinviata.
3. **Q-02, Q-03, Q-08** e gli slot **N-01…N-15** ai rispettivi gate narrativi; conferme commerciali Q-05, Q-07.
4. **Approvazione per avviare M0** (creazione del progetto Godot) e per ogni push o PR [C-38].

## Rischi principali (tutti aperti)

R-01 volume dei contenuti · R-04/R-05 prestazioni Android di luce e generazione · R-02/R-03 coerenza narrativa senza verità approvata · R-19 collo di bottiglia del proprietario · R-20 qualità degli asset prodotti dall'operatore AI · R-22 impossibilità di eseguire Godot/Android nel container.

## Prossimo passo consigliato

1. Il proprietario conferma il dispositivo di **Q-22** e approva (o modifica) la baseline v0.2.
2. Avvio di **Fase 0 / M0**: installare l'ambiente di verifica (T-16), scrivere i report degli spike S0–S10 in `docs/spikes/` solo dopo esecuzione reale.
3. **Writer's Bible v0** (gate G-N1) in parallelo; vertical slice solo dopo il Gate G0.
