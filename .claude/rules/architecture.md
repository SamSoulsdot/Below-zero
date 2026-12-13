---
paths:
  - "game/**"
  - "docs/TECHNICAL_DESIGN.md"
---

# Regole di architettura (fonte: `docs/TECHNICAL_DESIGN.md`)

- La root del progetto Godot è `game/` (creata in M0, 2026-12-13): Godot **4.8-stable** bloccato da `tools/setup_godot.py` (checksum SHA-512), renderer **Compatibility**. Cambiare versione richiede test di regressione sulla generazione [T-03]. M1 (2026-12-13) ha prodotto il primo prototipo (chunk, generazione, scavo, luce, salvataggio, touch) con test automatici; è verificato **solo nel container**.
- Livelli: Presentazione → Mondo visto → Sistemi → Dati/Dominio → Servizi. I livelli alti conoscono quelli bassi; i sistemi comunicano via segnali dell'`EventBus`, mai con riferimenti incrociati.
- Al massimo 6 autoload: `Game`, `EventBus`, `Content`, `SaveSystem`, `Settings`, `AudioDirector` (in M0 esistono solo `Game` e `EventBus`). Lo stato di gioco (`GameState`) non è un autoload.
- Il mondo è **dato + vista**: `ChunkData` (RefCounted, senza nodi) separato dalle viste; generazione, salvataggio e test non dipendono dai nodi.
- Generazione: RNG e rumore **a interi**, funzioni pure di `(seed, plan, coordinate, gen_version)`, indipendente dall'ordine di visita; nessun float nelle decisioni strutturali; la difficoltà **non** entra nella generazione.
- Collisioni del terreno su griglia custom; niente fisica per il terreno, niente simulazione fluida, niente ECS/behavior tree/GDExtension finché una misura non li giustifica.
- Contenuti come `Resource` e dati; le condizioni dei beat sono dati, non script.
- Tempo di spedizione: solo tramite `GameClock`.
- Ogni scelta con stato «Rinviato a verifica tecnica» (P-02, P-08, P-09) resta una baseline di prototipo finché lo spike corrispondente non ha un report.
