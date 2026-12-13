---
paths:
  - "game/**/*.gd"
  - "game/**/*.tscn"
  - "game/**/*.tres"
  - "tools/**"
---

# Standard di codice

*Per gli script Python in `tools/`: Python 3 standard, nessuna dipendenza esterna, PEP 8; le regole GDScript sotto non si applicano.*

- **GDScript tipizzato staticamente** ovunque (variabili, parametri, ritorni); `class_name` per i tipi condivisi.
- Nomi: file `snake_case`, classi `PascalCase`, costanti `MAIUSCOLE`; segnali al passato (`cell_dug`).
- Un file = una responsabilità; funzioni pubbliche con docstring `##`.
- Niente `get_node("../..")`: riferimenti esportati o iniettati.
- Percorsi caldi: array tipizzati (`Packed*Array`), nessuna allocazione per frame, pool per entità temporanee.
- Mai accesso ai nodi dai thread; i worker lavorano solo su dati puri.
- Testi di gioco sempre tramite chiavi di localizzazione (P-34); mai stringhe in codice.
- Accessibilità: nessun lampeggio >3 Hz; ogni effetto ha versione ridotta e off; nessuna informazione critica solo a colore o solo a suono.
- Test insieme al codice (GdUnit4 o GUT, scelta in M0); i test di generazione includono hash *golden*.
- Lint e formattazione automatici (gdlint/gdformat) in CI.
- Nessuna dipendenza di rete, nessun permesso `INTERNET`.
