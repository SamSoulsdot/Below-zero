#!/usr/bin/env python3
"""Controlli deterministici della documentazione di BELOW ZERO.

Uso: python3 tools/check_docs.py   (dalla radice del repository)
Esito: 0 se nessun errore, 1 altrimenti. Gli avvisi non cambiano l'esito.
Il registro `docs/OPEN_QUESTIONS.md` è la fonte unica degli ID.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
REG = DOCS / "OPEN_QUESTIONS.md"
PREFIXES = ["CX", "C", "P", "I", "B", "N", "T", "R", "D", "Q"]
ID_RE = re.compile(r"(?<![A-Za-z0-9-])(CX|C|P|I|B|N|T|R|D|Q)-(\d{2})(?![0-9A-Za-z])")
STATI_P = {"Approvato", "Approvato con modifiche", "Respinto",
           "Rinviato a verifica tecnica", "Richiede decisione del proprietario"}
EXPECTED = {"P": 43, "Q": 23, "CX": 28, "N": 15}
EXPECTED_EXACT = {"C": 38, "I": 6, "B": 20, "T": 17, "R": 22, "D": 10}
STALE = [  # (regex, motivo)
    (r"\bN-xx\b|\bQ-…|\bQ-xx\b|\bP-xx\b", "segnaposto di ID non risolto"),
    (r"team ridotto|2–4 persone|2-4 persone", "modello di team superato (C-36: operatore singolo)"),
    (r"\bI-05\b(?!.*[Ss]uperat)", "I-05 è superata (vedi I-06)"),
    (r"difficulty_scale\?", "segnaposto tecnico"),
]
errors, warnings = [], []


def err(msg):
    errors.append(msg)


def warn(msg):
    warnings.append(msg)


def table_rows(text):
    """Righe di tabella markdown -> lista di celle."""
    for line in text.splitlines():
        if line.startswith("|") and not re.match(r"^\|[\s:|-]+\|?$", line):
            yield [c.strip() for c in line.strip().strip("|").split("|")]


def main():
    if not REG.exists():
        err(f"registro mancante: {REG}")
        return report()
    reg = REG.read_text(encoding="utf-8")
    files = sorted(DOCS.glob("*.md")) + [p for p in [ROOT / "README.md", ROOT / "CLAUDE.md"] if p.exists()] + sorted((ROOT / ".claude").rglob("*.md"))

    # 1. ID definiti nel registro (prima cella di riga: **X-nn**)
    defined = {}
    for cells in table_rows(reg[reg.find("## 1. "):]):  # il cruscotto §0 non definisce ID
        m = re.fullmatch(r"\*{0,2}(CX|C|P|I|B|N|T|R|D|Q)-(\d{2})\*{0,2}", cells[0])
        if m:
            defined.setdefault(f"{m.group(1)}-{m.group(2)}", cells)

    # 2. numerazioni complete
    for pre, n in EXPECTED.items():
        for i in range(1, n + 1):
            if f"{pre}-{i:02d}" not in defined:
                err(f"registro: {pre}-{i:02d} non definito")
    for pre in ("C", "T", "R", "D", "B", "I"):
        nums = sorted(int(k.split("-")[1]) for k in defined if re.fullmatch(pre + r"-\d\d", k))
        if nums and nums != list(range(1, nums[-1] + 1)):
            err(f"registro: numerazione {pre} con buchi: {nums}")
        if len(nums) != EXPECTED_EXACT[pre]:
            err(f"registro: {pre} ha {len(nums)} voci, attese {EXPECTED_EXACT[pre]} (aggiornare EXPECTED_EXACT se intenzionale)")

    # 3. stati delle proposte
    for i in range(1, EXPECTED["P"] + 1):
        row = defined.get(f"P-{i:02d}")
        if row and (len(row) < 7 or re.sub(r"\s*\*?\(.*?\)\*?\s*$", "", row[1].strip("* ")).strip("* ") not in STATI_P):
            err(f"P-{i:02d}: stato mancante o non valido ({row[1] if len(row) > 1 else '—'})")
        elif row and any(not c for c in row[1:6]):
            err(f"P-{i:02d}: colonne obbligatorie vuote")
    # 4. domande: stato e risposta
    for i in range(1, EXPECTED["Q"] + 1):
        row = defined.get(f"Q-{i:02d}")
        if row and (len(row) < 3 or not row[1] or not row[2]):
            err(f"Q-{i:02d}: stato o risposta mancante")
    # 5. contraddizioni: presenti in 9.1 o 9.2
    sec9 = reg[reg.find("## 9. Contraddizioni"):reg.find("## 10.")]
    for i in range(1, EXPECTED["CX"] + 1):
        n_rows = len(re.findall(rf"^\| \*\*CX-{i:02d}\*\*", sec9, re.M))
        if n_rows != 1:
            err(f"CX-{i:02d}: {n_rows} righe in §9 (attesa 1: o attiva in §9.1 o in archivio §9.2)")
    active = {int(x) for x in re.findall(r"^\| \*\*CX-(\d\d)\*\*", sec9[:sec9.find("### 9.2")], re.M)}
    # 6. slot narrativi: nessuno assegnato
    sec5 = reg[reg.find("## 5. Elementi narrativi"):reg.find("## 6.")]
    if "NON DEFINIT" not in sec5.upper() and "non definit" not in sec5:
        err("§5: manca la dichiarazione che gli slot N sono non definiti")
    for i in range(1, 16):
        row = defined.get(f"N-{i:02d}")
        if row and re.search(r"\b(definito come|è stato scelto|deciso:|canone:)", " ".join(row), re.I):
            err(f"N-{i:02d}: sembra assegnato un valore")

    for f in files:
        for ln, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
            if f.name != "OPEN_QUESTIONS.md" and re.match(r"\|\s*\**N-\d\d\**\s*\|", line) and "non definit" not in line.lower():
                err(f"{f.relative_to(ROOT)}:{ln}: riga di slot N senza «Non definito»")
    nar = (DOCS / "NARRATIVE_DESIGN.md").read_text(encoding="utf-8")
    if not re.search(r"Stato di tutti gli slot[^\n]*NON DEFINIT", nar + reg, re.I):
        err("manca la dichiarazione «Stato di tutti gli slot: NON DEFINITO»")

    # 7. riferimenti agli ID
    for f in files:
        txt = f.read_text(encoding="utf-8")
        for ln, line in enumerate(txt.splitlines(), 1):
            for m in ID_RE.finditer(line):
                key = f"{m.group(1)}-{m.group(2)}"
                if key not in defined:
                    err(f"{f.relative_to(ROOT)}:{ln}: ID orfano {key}")
            for pat, why in STALE:
                if re.search(pat, line) and f.name != "OPEN_QUESTIONS.md":
                    err(f"{f.relative_to(ROOT)}:{ln}: {why}")
            for pat, why in STALE[:1] + STALE[3:]:
                if re.search(pat, line) and f.name == "OPEN_QUESTIONS.md":
                    err(f"{f.relative_to(ROOT)}:{ln}: {why}")

    # 8. riferimenti a sezioni di altri documenti
    def sections(path):
        t = path.read_text(encoding="utf-8")
        return {m.group(1) for m in re.finditer(r"^#{2,3} (\d+(?:\.\d+)?)[. ]", t, re.M)}
    secmap = {p.name: sections(p) for p in DOCS.glob("*.md")}
    for f in files:
        txt = f.read_text(encoding="utf-8")
        for ln, line in enumerate(txt.splitlines(), 1):
            for m in re.finditer(r"`?([A-Z_]+\.md)`?\s*(?:,\s*)?§\s*(\d+(?:\.\d+)?)", line):
                name, sec = m.group(1), m.group(2)
                if name in secmap and sec not in secmap[name]:
                    err(f"{f.relative_to(ROOT)}:{ln}: {name} §{sec} non esiste")

    abbr = {"GDD": "GDD.md", "TECH": "TECHNICAL_DESIGN.md", "ART": "ART_DIRECTION.md",
            "NARR": "NARRATIVE_DESIGN.md", "ROADMAP": "DEVELOPMENT_ROADMAP.md"}
    for f in files:
        for ln, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
            for m in re.finditer(r"\b(GDD|TECH|ART|NARR|ROADMAP)\s*§\s*(\d+(?:\.\d+)?)", line):
                if m.group(2) not in secmap.get(abbr[m.group(1)], set()):
                    err(f"{f.relative_to(ROOT)}:{ln}: {m.group(1)} §{m.group(2)} non esiste")

    secmap["OPEN_QUESTIONS.md"] = secmap.get("OPEN_QUESTIONS.md", set()) | {str(i) for i in range(0, 11)}
    for f in files:
        for ln, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
            for m in re.finditer(r"§\s*(GDD|TECH|ART|NARR|ROADMAP)\s*(\d+(?:\.\d+)?)", line):
                if m.group(2) not in secmap.get(abbr[m.group(1)], set()):
                    err(f"{f.relative_to(ROOT)}:{ln}: §{m.group(1)} {m.group(2)} non esiste")
            for m in re.finditer(r"OPEN_QUESTIONS(?:\.md)?`?\s*§\s*(\d+(?:\.\d+)?)", line):
                if m.group(1) not in secmap["OPEN_QUESTIONS.md"]:
                    err(f"{f.relative_to(ROOT)}:{ln}: OPEN_QUESTIONS §{m.group(1)} non esiste")

    # 8b. coerenza dei conteggi dichiarati nel README con il registro
    counts = {}
    for i in range(1, EXPECTED["P"] + 1):
        row = defined.get(f"P-{i:02d}")
        if row:
            st = re.sub(r"\s*\*?\(.*?\)\*?\s*$", "", row[1].strip("* ")).strip("* ")
            st = st.split(" *(")[0]
            counts[st] = counts.get(st, 0) + 1
    rd = (DOCS / "README.md").read_text(encoding="utf-8")
    for st in sorted(STATI_P - {"Respinto"}):
        n = counts.get(st, 0)
        if f"{st} {n}" not in rd:
            err(f"docs/README.md: conteggio «{st} {n}» non coincide con il registro")
    ma = re.search(r"attive o con riserva: ([^;(]*)", rd)
    if ma and {int(x) for x in re.findall(r"\d\d", ma.group(1))} != active:
        err("docs/README.md: l'elenco delle CX attive non coincide con registro §9.1")
    hv = re.search(r"Versione (\d+(?:\.\d+)+)", reg)
    cl = [tuple(int(x) for x in v.split(".")) for v in re.findall(r"^- \*\*(\d+(?:\.\d+)+) —", reg, re.M)]
    if not hv or not cl or tuple(int(x) for x in hv.group(1).split(".")) != max(cl):
        err("registro: la versione dell'intestazione non coincide con l'ultima voce del registro modifiche")
    em = re.search(r"\*\*Esito\*\*: (.*?)(?: Sono stati|\n)", reg)
    if not em:
        err("registro §2: riga Esito mancante")
    else:
        for st in STATI_P - {"Respinto"}:
            m = re.search(re.escape(st) + r" (\d+)(?! \w)", em.group(1)) if st != "Approvato" else re.search(r"Approvato (\d+) ·", em.group(1))
            if not m or int(m.group(1)) != counts.get(st, 0):
                err(f"registro §2: Esito per «{st}» ({m.group(1) if m else 'assente'}) diverso dal conteggio reale ({counts.get(st, 0)})")
    # ratifica coerente con lo stato (forma canonica con data)
    canon = re.compile(r"\*\*Ratificata\*\* \(proprietario, \d{4}-\d\d-\d\d\)")
    pstate = {}
    for i in range(1, EXPECTED["P"] + 1):
        row = defined.get(f"P-{i:02d}")
        if row and len(row) >= 7:
            st = row[1].strip("* ")
            rat = row[6]
            is_rat = canon.fullmatch(rat) is not None
            if re.search(r"ratificat", rat + " " + st, re.I) and not (is_rat and "(ratificato dal proprietario" in st):
                err(f"P-{i:02d}: ratifica/stato «ratificato» non in forma canonica (stato «(ratificato dal proprietario, data)» e ratifica «**Ratificata** (proprietario, AAAA-MM-GG)»)")
            if is_rat and not st.startswith("Approvato"):
                err(f"P-{i:02d}: ratifica «Ratificata» ma stato «{st[:40]}»")
            if rat.startswith("**Richiesta") and not st.startswith("Richiede decisione"):
                err(f"P-{i:02d}: ratifica «Richiesta» ma stato «{st[:40]}»")
            if st.startswith("Richiede decisione") and not ("Richiesta" in rat or "Q-" in rat):
                err(f"P-{i:02d}: stato «Richiede decisione» senza ratifica «Richiesta»")
            pstate[f"{i:02d}"] = "ratificata" if is_rat else ("richiesta" if rat.startswith("**Richiesta") else ("consigliata" if rat.lower().startswith("consigliata") else None))
    # stesse ratifiche nei documenti (il dossier storico §0–4 è escluso)
    before = re.compile(r"(?:\[P-(\d\d)\](?:(?!P-\d\d)[^.|]){0,60}|\bP-(\d\d)(?:(?!P-\d\d)[^.|;]){0,60})ratifica(?!\w)(?:(?!P-\d\d)[^.|;]){0,40}?(consigliata|richiesta)(?!\s+per\s+P-)", re.I)
    after = re.compile(r"ratifica(?!\w)\s+(consigliata|richiesta)\s+per\s+((?:P-\d\d(?:\s*,\s*|\s+e\s+)?)+)", re.I)
    waiting = re.compile(r"\bP-(\d\d)(?:(?!P-\d\d)[^.|;]){0,60}(?:in attesa di (?:decisione|ratifica)|richiede decisione del proprietario)", re.I)
    npc_old = re.compile(r"NPC[^.|]{0,80}fino a G-N3|fino a G-N3[^.|]{0,80}NPC", re.I)

    def kind_ok(pid, kind):
        want = pstate.get(pid)
        return want == kind

    for f in files:
        lines = f.read_text(encoding="utf-8").splitlines()
        first = next((k for k, l in enumerate(lines) if l.startswith("## 5.")), 0) if f.name == "RATIFICHE_NARRATIVE.md" else 0
        for ln, line in enumerate(lines, 1):
            if ln - 1 < first or line.startswith("| **P-") or line.startswith("- **0.") or line.startswith("- **Nota"):  # righe P e registro modifiche: storico
                continue
            where = f"{f.relative_to(ROOT)}:{ln}"
            found = []
            for m in before.finditer(line):
                found.append((m.group(1) or m.group(2), m.group(3).lower()))
            for m in after.finditer(line):
                for pid in re.findall(r"P-(\d\d)", m.group(2)):
                    found.append((pid, m.group(1).lower()))
            for pid, kind in found:
                if pid in pstate and not kind_ok(pid, kind):
                    err(f"{where}: P-{pid} ha ratifica «{kind}» nel documento ma «{pstate[pid]}» nel registro")
            for m in waiting.finditer(line):
                if pstate.get(m.group(1)) == "ratificata":
                    err(f"{where}: P-{m.group(1)} risulta ancora in attesa di decisione ma è ratificata")
            if npc_old.search(line):
                err(f"{where}: vincolo NPC «fino a G-N3» superato dalla ratifica di P-26")
    # vocabolario stati Q (solo §8)
    sec8 = reg[reg.find("## 8. Domande"):reg.find("## 9.")]
    qok = ("Chiusa", "Approvata", "Parzialmente chiusa", "Aperta", "Assorbita", "Baseline", "Decisione provvisoria", "Rinviata")
    for cells in table_rows(sec8):
        mm = re.fullmatch(r"\*\*(Q-\d\d)\*\*", cells[0])
        if mm and not cells[1].replace("*", "").strip().startswith(qok):
            err(f"{mm.group(1)}: stato non nel vocabolario ({cells[1][:40]})")
    # elenco «chiuse» del README coerente con il registro
    mr = re.search(r"Chiuse/approvate (\d+) \(([^)]*)\)", rd)
    if mr:
        ids = set()
        for part in re.split(r",\s*", mr.group(2)):
            rg = re.fullmatch(r"Q-(\d\d)(?:…Q-(\d\d))?", part.strip())
            if rg:
                ids.update(range(int(rg.group(1)), int(rg.group(2) or rg.group(1)) + 1))
        if len(ids) != int(mr.group(1)):
            err("docs/README.md: numero di Q chiuse/approvate non coincide con l'elenco")
        for q in ids:
            for cells in table_rows(sec8):
                if cells[0] == f"**Q-{q:02d}**" and not cells[1].replace("*", "").strip().startswith(("Chiusa", "Approvata")):
                    err(f"docs/README.md: Q-{q:02d} elencata come chiusa ma nel registro è «{cells[1][:30]}»")

    # 9. tabelle: numero di colonne coerente nel blocco
    for f in sorted(DOCS.glob("*.md")):
        block = []
        for ln, line in enumerate(f.read_text(encoding="utf-8").splitlines() + [""], 1):
            if line.startswith("|"):
                block.append((ln, len(re.findall(r"(?<!\\)\|", line))))
            else:
                if block and len({n for _, n in block}) > 1:
                    warn(f"{f.name}:{block[0][0]}: tabella con numero di colonne non uniforme")
                block = []

    # 10. nessuno spike dichiarato superato senza il proprio report (docs/spikes/Sn-*.md)
    spikes = DOCS / "spikes"
    reported = set()
    if spikes.exists():
        for rp in spikes.glob("S*.md"):
            m = re.match(r"S(\d+)-", rp.name)
            if m:
                reported.add(int(m.group(1)))
    spike_ok = re.compile(r"\bS(?:10|\d)\b.*\b(superat[oa]|passat[oa]|verificat[oa]|completat[oa] con successo)\b", re.I)
    spike_neg = re.compile(r"\b(non (?:è |sono |ancora )?(?:stat[oa] |ancora )?(?:eseguit|superat|verificat)|nessuno spike|finché|prima che|quando|se |criteri|cosa significa)", re.I)
    for f in files:
        for ln, line in enumerate(f.read_text(encoding="utf-8").splitlines(), 1):
            if spike_ok.search(line) and not spike_neg.search(line):
                ids = {int(x) for x in re.findall(r"\bS(10|\d)\b", line)}
                missing = sorted(ids - reported)
                if missing:
                    err(f"{f.relative_to(ROOT)}:{ln}: spike dichiarato superato senza report in docs/spikes/ (S{missing[0]})")
    for i in range(1, 18):
        row = defined.get(f"T-{i:02d}")
        if row and re.search(r"\b(Superato|Verificato)\b", row[-1] if row else "") and "Da verificare" not in " ".join(row):
            err(f"T-{i:02d}: dichiarata verificata senza report")

    # 11. configurazione Claude Code
    for rel in ["CLAUDE.md", ".claude/settings.json", ".claude/agents/implementation.md",
                ".claude/agents/qa-reviewer.md", ".claude/agents/documentation-auditor.md",
                ".claude/rules/architecture.md", ".claude/rules/coding-standards.md",
                ".claude/rules/quality-gates.md"]:
        if not (ROOT / rel).exists():
            err(f"configurazione mancante: {rel}")
    for a in (ROOT / ".claude/agents").glob("*.md"):
        fm = re.match(r"---\n(.*?)\n---\n", a.read_text(encoding="utf-8"), re.S)
        if not fm:
            err(f"{a.name}: frontmatter assente"); continue
        keys = dict(l.split(":", 1) for l in fm.group(1).splitlines() if ":" in l)
        keys = {k.strip(): v.strip() for k, v in keys.items()}
        for req in ("name", "description", "model"):
            if req not in keys:
                err(f"{a.name}: manca '{req}'")
        if keys.get("model") not in {"opus", "sonnet", "haiku", "inherit"}:
            err(f"{a.name}: model non valido ({keys.get('model')})")
        if keys.get("effort") not in {"low", "medium", "high", "xhigh", "max"}:
            err(f"{a.name}: effort mancante o non valido")
        if a.stem in ("qa-reviewer", "documentation-auditor"):
            if "Write" not in keys.get("disallowedTools", "") or "Edit" not in keys.get("disallowedTools", ""):
                err(f"{a.name}: l'agente di revisione deve avere disallowedTools: Write, Edit")
            if re.search(r"\b(Write|Edit)\b", keys.get("tools", "")):
                err(f"{a.name}: l'agente di revisione non deve avere Write/Edit in tools")
        if keys.get("name") != a.stem:
            err(f"{a.name}: name diverso dal nome del file")
    import json
    try:
        st = json.loads((ROOT / ".claude/settings.json").read_text(encoding="utf-8"))
        if st.get("model") != "opus" or st.get("effortLevel") != "high":
            err("settings.json: il modello principale deve essere opus/high (C-37)")
        extra = set(st) - {"model", "effortLevel", "permissions"}
        if extra:
            err(f"settings.json: chiavi non previste dalla baseline (da approvare): {sorted(extra)}")
        perms = st.get("permissions", {})
        if set(perms) - {"deny"}:
            err(f"settings.json: solo permissions.deny è previsto dalla baseline, trovato {sorted(perms)}")
        norm = {re.sub(r":\*\)$", " *)", r) for r in perms.get("deny", [])}
        need = {"Bash(git push *)", "Bash(gh pr create *)"}
        for rule in sorted(need - norm):
            err(f"settings.json: manca la regola deny {rule} (C-38)")
        for rule in sorted(norm - need):
            err(f"settings.json: regola deny non prevista dalla baseline: {rule}")
    except Exception as e:
        err(f".claude/settings.json non valido: {e}")
    want = {"implementation": ("sonnet", "medium"), "qa-reviewer": ("opus", "high"), "documentation-auditor": ("haiku", "low")}
    for name, (mdl, eff) in want.items():
        t = (ROOT / ".claude/agents" / f"{name}.md").read_text(encoding="utf-8")
        if not re.search(rf"^model: {mdl}$", t, re.M) or not re.search(rf"^effort: {eff}$", t, re.M):
            err(f"{name}.md: mappatura attesa {mdl}/{eff} (C-37)")

    # 12. il progetto Godot esiste solo in game/ (M0 autorizzata il 2026-12-13)
    skip = {".git", ".godot", ".bin", ".venv"}
    for pat in ("project.godot", "*.gd"):
        found = [p for p in ROOT.rglob(pat)
                 if not skip & set(p.parts) and (not p.relative_to(ROOT).parts or p.relative_to(ROOT).parts[0] != "game")]
        if found:
            err(f"trovato {pat} fuori da game/: il progetto Godot vive solo in game/ ({found[0]})")

    return report(len(defined), len(files))


def report(n_ids=0, n_files=0):
    for w in warnings:
        print("AVVISO ", w)
    for e in errors:
        print("ERRORE ", e)
    print(f"\ncheck_docs: {n_ids} ID definiti, {n_files} file; {len(errors)} errori, {len(warnings)} avvisi")
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
