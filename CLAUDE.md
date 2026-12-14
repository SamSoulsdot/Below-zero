# BELOW ZERO — Istruzioni di progetto per Claude Code

Avventura narrativa horror-mystery per Android (portrait, single-player, offline), 2D top-down in pixel art, Godot 4 + GDScript. Stato: **baseline documentale v0.2.4 consolidata; M0 (ambiente) completata il 2026-12-13; M1 (primo prototipo giocabile) autorizzata dal proprietario e implementata il 2026-12-13; M2 (vertical slice) avviata dal proprietario il 2026-12-13 e implementata solo in parte: stato e limiti in `docs/DEVELOPMENT_ROADMAP.md` §5.5**. Il progetto Godot è in `game/` (Godot 4.8-stable, renderer Compatibility, runner di test interno): miniera procedurale deterministica a due livelli collegati da un pozzo (mini-piano), personaggio, camera, scavo persistente, luci dinamiche, controlli touch, salvataggio. **Verificato solo nel container** (headless e rendering software): nessuna misura su dispositivo; APK di debug costruito in CI e provato solo su emulatore (2026-12-14, vedi `game/README.md`); spike S1–S10 non eseguiti. Il giudizio sul kit artistico (D-05) spetta al proprietario in scena. Stato verificato e limiti: `docs/DEVELOPMENT_ROADMAP.md` §3.3–3.4, `docs/spikes/S0-ambiente.md` e `game/README.md`.

## Chi decide

- **Proprietario del progetto**: autorità sulle decisioni creative fondamentali, sulla direzione del gioco, sulle preferenze non deducibili e su **ogni operazione remota** (push, pull request, impostazioni del repository).
- **Claude Code (sessione principale, Opus/high)**: unico responsabile tecnico e operativo. Pianifica, decide l'architettura, integra, controlla la qualità, mantiene la documentazione. Non delega la direzione né le decisioni.
- **Subagent** (`.claude/agents/`): eseguono o verificano lavoro delimitato; **non** prendono decisioni di progetto.

## Fonte unica di verità

`docs/OPEN_QUESTIONS.md` è il registro di tutte le decisioni (C confermate, P scelte con stato, Q domande, N slot narrativi, B parametri, T verifiche, R rischi, D dipendenze, CX contraddizioni). Gli altri documenti (`docs/GDD.md`, `NARRATIVE_DESIGN.md`, `TECHNICAL_DESIGN.md`, `ART_DIRECTION.md`, `DEVELOPMENT_ROADMAP.md`, `README.md`) **citano gli ID** e non li ridefiniscono. In caso di conflitto prevale il registro. Prima di lavorare leggi il registro e il documento pertinente; non basarti su riepiloghi.

## Principi non negoziabili

- Gerarchia: (1) narrativa e mistero, (2) esplorazione e atmosfera horror, (3) scavo e sopravvivenza, (4) base/risorse/tecnologia. Lo scavo è un mezzo per esplorare; la base è un hub funzionale, **non** un gestionale.
- Horror: body horror estremo + horror psicologico, funzionale (mai decorativo).
- Tre parametri di sopravvivenza (Salute, Energia, Capienza zaino). Niente fame/sete/stamina/ossigeno.
- Generazione procedurale **deterministica** con controllo narrativo (World Plan); difficoltà solo a runtime.
- **Protezione narrativa (priorità assoluta)**: gli slot **N-01…N-15 sono NON DEFINITI**. Non assegnare risposte su anomalia, segnale, evento iniziale, destino della spedizione, origine delle strutture, rapporto biologia/anomalia, percezioni del protagonista, finale. Gli esempi nei documenti sono pattern non canonici. Ogni contenuto narrativo supera il test di compatibilità (`NARRATIVE_DESIGN.md` §2.3). Non imporre una scoperta significativa a ogni spedizione.
- Nessun asset prodotto da modelli di immagine (C-28). Q-21 (approvata) distingue: asset artistici originali, asset originali generati proceduralmente da codice del progetto, placeholder (mai arte definitiva). Il codice non garantisce qualità: si valuta in scena.

## Orchestrazione dei modelli

Usa **solo alias verificati**: `opus`, `sonnet`, `haiku` (i nomi/versioni non si inventano; se un modello non è disponibile usa il sostituto più adatto e annotalo nel registro).

| Attività | Modello / effort |
|---|---|
| Direzione, architettura, decisioni, analisi delle dipendenze, revisione critica, integrazione, gate, documentazione | **opus / high** (sessione principale) |
| Implementazione di sistemi già specificati, refactoring circoscritti, UI, gameplay ordinario, test, bug con causa nota | **sonnet / medium** → agente `implementation` |
| Revisione indipendente di codice e test | **opus / high** per parti critiche (determinismo, salvataggi, generazione, narrativa); `sonnet` per le ordinarie → agente `qa-reviewer` (può essere sovrascritto per invocazione) |
| Controlli meccanici, log, ricerca di riferimenti, coerenza documentale semplice | **haiku / low** → agente `documentation-auditor`, oltre a script |
| Controlli deterministici | Strumenti automatici (`tools/check_docs.py`, `tools/check_game.py`, lint, test) prima di qualsiasi agente |

Regole:
1. Non usare Opus/high per attività banali; non sacrificare la qualità per risparmiare token.
2. Un agente solo se dà un vantaggio concreto; mai deleghe per attività banali.
3. **Mai più agenti sugli stessi file.** Le attività parallele devono avere ambiti di modifica disgiunti e dichiarati.
4. Gli agenti di revisione **non modificano** il codice che verificano; riportano i difetti.
5. Il responsabile (Opus) rilegge e verifica ogni modifica integrata e risponde del risultato.
6. Se la sessione parte con un modello diverso da Opus, la configurazione di progetto (`.claude/settings.json`) lo seleziona; `--model`/`/model` lo sovrascrivono per la sessione.

## Repository

- Lavora **solo sul branch corrente**. Non creare branch.
- Commit locali ammessi dopo aver controllato diff, coerenza e assenza di modifiche accidentali.
- **Nessun push, PR o modifica remota senza approvazione esplicita del proprietario.** Nessuna eliminazione di file/cronologia senza necessità documentata.
- Non sovrascrivere configurazioni esistenti senza analizzarle.

## Qualità

- Regole dettagliate: `.claude/rules/architecture.md`, `coding-standards.md`, `quality-gates.md`.
- **Nessun test tecnico è dichiarato superato senza esecuzione reale e registrata.** Le misure su dispositivo (spike S0–S10) restano «non eseguite» finché non esiste un report in `docs/spikes/`.
- Dopo ogni modifica ai documenti esegui `python3 tools/check_docs.py` e correggi tutte le segnalazioni; dopo ogni modifica a `game/` esegui `python3 tools/check_game.py` (0 controlli falliti). Ambiente: `game/README.md`.
- Ogni modifica a una decisione aggiorna prima il registro, poi i documenti coinvolti, nella stessa sessione.

## Mappa dei documenti

`docs/README.md` (indice) · `docs/OPEN_QUESTIONS.md` (decisioni) · `docs/GDD.md` · `docs/NARRATIVE_DESIGN.md` · `docs/TECHNICAL_DESIGN.md` · `docs/ART_DIRECTION.md` · `docs/DEVELOPMENT_ROADMAP.md`.
