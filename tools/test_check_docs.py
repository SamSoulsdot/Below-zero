#!/usr/bin/env python3
"""Prove di regressione di tools/check_docs.py.

Uso: python3 tools/test_check_docs.py   (nessuna dipendenza esterna)

Ogni prova copia i file documentali in una cartella temporanea FUORI dal repository,
applica una mutazione e verifica che il checker la segnali (o, per i «casi leciti»,
che non produca falsi positivi). Il repository non viene mai modificato.
"""
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


class Tree:
    """Copia di lavoro temporanea del repository con helper di mutazione."""

    def __init__(self):
        self.dir = Path(tempfile.mkdtemp(prefix="bz_check_"))
        shutil.copytree(ROOT / "docs", self.dir / "docs")
        shutil.copytree(ROOT / ".claude", self.dir / ".claude")
        (self.dir / "tools").mkdir()
        shutil.copy(ROOT / "tools" / "check_docs.py", self.dir / "tools" / "check_docs.py")
        for name in ("CLAUDE.md", "README.md"):
            shutil.copy(ROOT / name, self.dir / name)

    def close(self):
        shutil.rmtree(self.dir, ignore_errors=True)

    def read(self, rel):
        return (self.dir / rel).read_text(encoding="utf-8")

    def write(self, rel, text):
        (self.dir / rel).write_text(text, encoding="utf-8")

    def replace(self, rel, old, new):
        text = self.read(rel)
        assert text.count(old) == 1, f"{rel}: «{old[:50]}» presente {text.count(old)} volte"
        self.write(rel, text.replace(old, new))

    def replace_in_row(self, rel, row_prefix, old, new):
        lines = self.read(rel).split("\n")
        idx = [i for i, l in enumerate(lines) if l.startswith(row_prefix)]
        assert len(idx) == 1, f"{row_prefix}: {len(idx)} righe"
        assert old in lines[idx[0]], f"«{old}» assente da {row_prefix}"
        lines[idx[0]] = lines[idx[0]].replace(old, new, 1)
        self.write(rel, "\n".join(lines))

    def append(self, rel, text):
        self.write(rel, self.read(rel) + "\n" + text + "\n")

    def run(self):
        r = subprocess.run([sys.executable, "-I", "tools/check_docs.py"], cwd=self.dir,
                           capture_output=True, text=True)
        return r.returncode, r.stdout


OQ = "docs/OPEN_QUESTIONS.md"
RAT = "**Ratificata** (proprietario, 2026-12-13)"


class CheckDocsRegression(unittest.TestCase):
    def setUp(self):
        self.t = Tree()
        self.addCleanup(self.t.close)

    def expect_error(self, fragment):
        code, out = self.t.run()
        self.assertEqual(code, 1, out)
        self.assertIn(fragment, out)

    def expect_clean(self):
        code, out = self.t.run()
        self.assertEqual(code, 0, out)

    # --- baseline
    def test_00_repository_pulito(self):
        self.expect_clean()

    # --- falsi negativi da rilevare
    def test_ratifica_senza_data(self):
        self.t.replace_in_row(OQ, "| **P-26** |", RAT, "**Ratificata** (proprietario)")
        self.expect_error("forma canonica")

    def test_ratifica_senza_grassetto(self):
        self.t.replace_in_row(OQ, "| **P-26** |", RAT, "Ratificata (proprietario, 2026-12-13)")
        self.expect_error("forma canonica")

    def test_ratifica_minuscola(self):
        self.t.replace_in_row(OQ, "| **P-26** |", RAT, "**ratificata** (proprietario, 2026-12-13)")
        self.expect_error("forma canonica")

    def test_colonna_consigliata_con_stato_ratificato(self):
        self.t.replace_in_row(OQ, "| **P-26** |", RAT, "Consigliata")
        self.expect_error("forma canonica")

    def test_ratifica_richiesta_con_id_dopo_la_parola(self):
        self.t.append("docs/DEVELOPMENT_ROADMAP.md", "Serve la ratifica richiesta per P-26.")
        self.expect_error("P-26 ha ratifica «richiesta»")

    def test_in_attesa_di_decisione(self):
        self.t.append("docs/GDD.md", "P-37 resta in attesa di decisione del proprietario.")
        self.expect_error("ancora in attesa")

    def test_vincolo_npc_fino_a_gn3_reintrodotto(self):
        self.t.append("docs/NARRATIVE_DESIGN.md", "Nessun NPC vivo in scena fino a G-N3.")
        self.expect_error("fino a G-N3")

    def test_frase_di_ratifica_in_riga_di_tabella_del_registro(self):
        self.t.replace_in_row(OQ, "| **Q-10** |", "P-37 ratificata il 2026-12-13", "P-37 con ratifica richiesta")
        self.expect_error("P-37 ha ratifica «richiesta»")

    def test_readme_conteggio_a_zero_obsoleto(self):
        self.t.replace("docs/README.md", "Richiede decisione del proprietario 0", "Richiede decisione del proprietario 3")
        self.expect_error("conteggio")

    def test_cx08_in_entrambe_le_sezioni(self):
        self.t.replace_in_row(OQ, "| **CX-07** |", "| **CX-07** |", "| **CX-08** | prova | prova | prova |\n| **CX-07** |")
        self.expect_error("CX-08: 2 righe")

    def test_readme_elenco_cx_attive_non_coincide(self):
        self.t.replace("docs/README.md", "CX-07, 18,", "CX-07, 08, 18,")
        self.expect_error("elenco delle CX attive")

    def test_intestazione_di_versione_obsoleta(self):
        current = re.search(r"Versione (\d+(?:\.\d+)+)", self.t.read(OQ)).group(1)
        self.t.replace(OQ, f"Versione {current} —", "Versione 0.0.1 —")
        self.expect_error("versione dell'intestazione")

    def test_regola_deny_estranea(self):
        self.t.replace(".claude/settings.json", '"Bash(gh pr create *)"', '"Bash(gh pr create *)", "Bash(rm *)"')
        self.expect_error("regola deny non prevista")

    def test_regola_deny_mancante(self):
        self.t.replace(".claude/settings.json", '"Bash(git push *)",', "")
        self.expect_error("manca la regola deny")

    def test_chiave_allow_in_settings(self):
        self.t.replace(".claude/settings.json", '"deny"', '"allow": ["Bash(ls *)"], "deny"')
        self.expect_error("solo permissions.deny")

    def test_dossier_sezione_5_non_esente(self):
        self.t.append("docs/RATIFICHE_NARRATIVE.md", "P-26: ratifica richiesta.")
        self.expect_error("P-26 ha ratifica")

    # --- controlli già presenti, da non perdere
    def test_esito_con_conteggi_sbagliati(self):
        self.t.replace(OQ, "Approvato con modifiche 26 ·", "Approvato con modifiche 25 ·")
        self.expect_error("Esito per")

    def test_spike_dichiarato_superato(self):
        self.t.append("docs/GDD.md", "S1 superato su device.")
        self.expect_error("spike dichiarato")

    def test_spike_senza_proprio_report_con_altro_report_presente(self):
        (self.t.dir / "docs" / "spikes").mkdir(exist_ok=True)
        (self.t.dir / "docs" / "spikes" / "S0-ambiente.md").write_text("# S0\nEsito: Parziale\n", encoding="utf-8")
        self.t.append("docs/GDD.md", "S1 superato su device.")
        self.expect_error("S1")

    def test_slot_n_definito(self):
        self.t.replace("docs/NARRATIVE_DESIGN.md", "| N-01 | Natura dell'anomalia | **Non definito**",
                       "| N-01 | Natura dell'anomalia | **Definito**")
        self.expect_error("slot N senza")

    def test_modello_agente_diverso(self):
        self.t.replace(".claude/agents/documentation-auditor.md", "model: haiku", "model: opus")
        self.expect_error("mappatura attesa")

    def test_id_orfano_e_sezione_inesistente(self):
        self.t.append("docs/ART_DIRECTION.md", "Vedi P-77 e §GDD 99.1.")
        code, out = self.t.run()
        self.assertEqual(code, 1, out)
        self.assertIn("ID orfano P-77", out)
        self.assertIn("non esiste", out)

    # --- il progetto Godot vive solo in game/
    def test_progetto_godot_fuori_da_game(self):
        (self.t.dir / "project.godot").write_text("config_version=5\n", encoding="utf-8")
        self.expect_error("fuori da game/")

    def test_script_gd_fuori_da_game(self):
        (self.t.dir / "tools" / "x.gd").write_text("extends Node\n", encoding="utf-8")
        self.expect_error("fuori da game/")

    # --- casi leciti: nessun falso positivo
    def test_lecito_report_dello_spike_dichiarato(self):
        (self.t.dir / "docs" / "spikes").mkdir(exist_ok=True)
        (self.t.dir / "docs" / "spikes" / "S1-chunk.md").write_text("# S1\n", encoding="utf-8")
        self.t.append("docs/GDD.md", "S1 superato su device.")
        self.expect_clean()

    def test_lecito_progetto_godot_in_game(self):
        (self.t.dir / "game").mkdir()
        (self.t.dir / "game" / "project.godot").write_text("config_version=5\n", encoding="utf-8")
        (self.t.dir / "game" / "main.gd").write_text("extends Node\n", encoding="utf-8")
        self.expect_clean()

    def test_lecito_virgola_al_posto_del_punto_e_virgola(self):
        self.t.replace("docs/README.md", "**; ratifica consigliata per P-13", "**, ratifica consigliata per P-13")
        self.expect_clean()

    def test_lecito_ratificate_seguito_da_richiesta(self):
        self.t.replace("docs/DEVELOPMENT_ROADMAP.md", "sono **ratificate (2026-12-13)**; resta consigliata",
                       "sono **ratificate (2026-12-13)**, come richiesta, e resta consigliata")
        self.expect_clean()

    def test_lecito_sintassi_legacy_della_regola_deny(self):
        self.t.replace(".claude/settings.json", "git push *", "git push:*")
        self.expect_clean()

    def test_lecito_riga_del_cruscotto_con_un_solo_id(self):
        self.t.replace(OQ, "## 0. Cruscotto (cosa è ancora aperto)\n", "## 0. Cruscotto (cosa è ancora aperto)\n\n| **P-26** | x | y |\n")
        self.expect_clean()

    def test_lecito_testo_storico_del_dossier_sezioni_0_4(self):
        self.t.replace("docs/RATIFICHE_NARRATIVE.md", "## 5. Esito della ratifica", "P-26: ratifica richiesta.\n\n## 5. Esito della ratifica")
        self.expect_clean()


if __name__ == "__main__":
    unittest.main(verbosity=2)
