# S0 — Ambiente (esito: **Parziale**)

Registro: T-16 · Roadmap §3.2 · Dipendenza: D-09.

| Voce | Valore |
|---|---|
| Data | 2026-12-13 |
| Ambiente | Container cloud Ubuntu 24.04, 4 CPU, 15 GB RAM, nessuna GPU, nessun KVM, nessun dispositivo Android |
| Motore | Godot **4.8-stable** (`4.8.stable.official.6b1d9928d`), renderer Compatibility |
| Strumenti | Python 3.13, JDK 21, gdtoolkit 4.8.0 (gdlint/gdformat) |

## Metodo

Copia dell'albero di lavoro **senza** `.git`, `tools/.bin`, `tools/.venv` e `game/.godot` in una cartella
nuova; poi, nell'ordine: `python3 tools/setup_godot.py`, `python3 tools/setup_lint.py`,
`python3 tools/check_game.py --visual <png> --require-lint`. Singola esecuzione (nessuna media né p95).

## Misure

| Misura | Risultato |
|---|---|
| Tempo totale dell'intera sequenza da zero (rete inclusa) | **16,3 s** |
| Checksum SHA-512 dell'archivio Godot Linux x86_64 | uguale al valore ufficiale (`SHA512-SUMS.txt`); un hash errato viene rifiutato (prova eseguita) |
| Lint (gdformat + gdlint) | 14 file, 0 problemi |
| Importazione del progetto | 0 errori |
| Test unitari (runner interno) | 25/25 superati, 65 asserzioni |
| Il runner segnala i fallimenti (fixture) | codice di uscita 1 su 2 fallimenti; uscita 1 anche senza test trovati |
| Avvio della scena principale | marcatore di boot presente, 0 errori di script |
| Apertura nell'editor (headless) | codice 0, 0 errori |
| Screenshot (Xvfb + Mesa llvmpipe, 540×1200) | salvato; rendering **software** |
| Prove di rottura volontaria (asserzione errata, scena inesistente, variabile senza tipo) | tutte segnalate da `check_game.py` |

## Criteri di S0 (Roadmap §3.2)

| Criterio | Esito |
|---|---|
| Pipeline riproducibile da zero in ≤30 min | **Soddisfatto** per Godot headless, lint e test (16,3 s) |
| ≥1 test eseguito in CI | **Non soddisfatto**: nessuna CI (richiede un push approvato, C-38/Q-23); i test girano localmente |
| Report di build di test installabile (export Android) | **Non soddisfatto**: SDK/NDK/build-tools/`adb` assenti, `dl.google.com` non raggiungibile dal proxy, nessuna modifica di rete autorizzata |

**Esito: Parziale.** L'export Android **non** è superato né eseguito.

## Decisione

- M0 prosegue sul solo ambiente headless del container (test, lint, avvio, editor, screenshot software).
- Restano da sbloccare, ciascuno con una decisione del proprietario: accesso a `dl.google.com` e
  installazione dell'SDK Android; CI (richiede push); dispositivo di riferimento (Q-22) e keystore (Q-23).
- Il runner di test è interno (decisione del proprietario, 2026-12-13): GUT e gdUnit4 non erano raggiungibili.

## Limiti della misura

- Singola esecuzione, nessuna statistica; il tempo include la rete del container.
- Rendering software (llvmpipe): valido per la resa, **non** per frame time, memoria o termica.
- Windows e GPU reale **non verificati** (nessun PC raggiungibile da questa sessione); gli script
  contengono il supporto Windows ma non è stato eseguito.
- Nessuna misura su dispositivo Android: S1–S10 restano «Non eseguiti».
