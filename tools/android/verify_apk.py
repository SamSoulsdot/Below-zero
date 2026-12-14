#!/usr/bin/env python3
"""Verifica strutturale di un APK Android di BELOW ZERO (usato dal workflow CI).

Uso:
    python3 tools/android/verify_apk.py APK --sdk DIR [--build-tools V] [--package ID]
                                       [--abis a,b] [--json REPORT.json]

Controlli (ognuno con esito reale; codice di uscita 0 solo se tutti passano):
  file non vuoto e archivio ZIP integro; voci obbligatorie (manifest, classes.dex,
  libgodot_android.so per ogni ABI attesa e nessuna ABI in più); package ID; minSdk;
  OpenGL ES 3 (renderer Compatibility) sia nel manifest sia in project.binary;
  orientamento portrait; firma valida (apksigner verify) e schema v2 o superiore.
Richiede aapt2 e apksigner dal build-tools dell'SDK Android. Python 3 standard.
"""
import argparse
import hashlib
import json
import re
import subprocess
import sys
import zipfile
from pathlib import Path

EXPECTED_PACKAGE = "com.belowzero.game.debug"
EXPECTED_ABIS = ["arm64-v8a"]
MIN_SIZE = 5 * 1024 * 1024  # un APK Godot con motore e libreria nativa è ben oltre questa soglia


def parse_badging(text: str) -> dict:
    info: dict = {}
    m = re.search(r"package: name='([^']*)' versionCode='([^']*)' versionName='([^']*)'", text)
    if m:
        info["package"], info["version_code"], info["version_name"] = m.groups()
    m = re.search(r"^sdkVersion:'(\d+)'", text, re.M)
    if m:
        info["min_sdk"] = int(m.group(1))
    m = re.search(r"^targetSdkVersion:'(\d+)'", text, re.M)
    if m:
        info["target_sdk"] = int(m.group(1))
    m = re.search(r"uses-gl-es:'(0x[0-9a-fA-F]+)'", text)
    if m:
        info["gl_es"] = int(m.group(1), 16)
    m = re.search(r"^native-code: (.*)$", text, re.M)
    if m:
        info["native_code"] = re.findall(r"'([^']+)'", m.group(1))
    return info


def parse_orientation(xmltree: str) -> str | None:
    """Valore di android:screenOrientation nel manifest (stringa grezza) o None."""
    m = re.search(r"screenOrientation\S*?=(?:\(type 0x\w+\))?(\S+)", xmltree)
    return m.group(1).strip("\"'") if m else None


def parse_xml_int(xmltree: str, attr: str) -> int | None:
    """Valore intero (decimale o 0x…) di un attributo android:<attr> nel dump xmltree."""
    m = re.search(rf"{attr}\S*?=(?:\(type 0x\w+\))?(0x[0-9a-fA-F]+|\d+)", xmltree)
    return int(m.group(1), 0) if m else None


def is_portrait(value: str | None) -> bool:
    return value in ("1", "0x1", "portrait")


def find_tool(sdk: Path, name: str, build_tools: str | None) -> Path:
    """Strumento di build-tools: della versione richiesta, altrimenti dell'ultima presente."""
    pattern = f"{build_tools}/{name}" if build_tools else f"*/{name}"
    found = sorted((sdk / "build-tools").glob(pattern))
    if not found:
        raise SystemExit(f"{name} non trovato in {sdk}/build-tools ({build_tools or 'qualsiasi versione'})")
    return found[-1]


def run(cmd: list) -> tuple[int, str]:
    r = subprocess.run([str(c) for c in cmd], capture_output=True, text=True)
    return r.returncode, r.stdout + r.stderr


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("apk", type=Path)
    ap.add_argument("--sdk", type=Path, required=True)
    ap.add_argument("--build-tools", help="versione esatta di build-tools (es. 36.1.0)")
    ap.add_argument("--package", default=EXPECTED_PACKAGE)
    ap.add_argument("--abis", default=",".join(EXPECTED_ABIS))
    ap.add_argument("--json", type=Path)
    a = ap.parse_args()
    abis = sorted(x for x in a.abis.split(",") if x)
    results: list[tuple[str, bool, str]] = []

    def check(name: str, passed: bool, detail: str = "") -> None:
        results.append((name, passed, detail))
        print(f"  {'OK  ' if passed else 'FAIL'} {name}" + (f": {detail}" if detail else ""))

    size = a.apk.stat().st_size if a.apk.is_file() else 0
    sha = hashlib.sha256(a.apk.read_bytes()).hexdigest() if size else ""
    check("file presente e non vuoto", size >= MIN_SIZE, f"{size} byte, sha256 {sha[:16]}…")
    if size == 0:
        return 1
    try:
        z = zipfile.ZipFile(a.apk)
    except zipfile.BadZipFile as exc:
        check("archivio ZIP valido", False, str(exc))
        return 1
    bad = z.testzip()
    check("integrità ZIP (CRC di ogni voce)", bad is None, "" if bad is None else f"voce corrotta: {bad}")
    names = z.namelist()
    for need in ("AndroidManifest.xml", "classes.dex"):
        check(f"voce {need}", need in names)
    libs = sorted({n.split("/")[1] for n in names if n.startswith("lib/") and n.endswith("libgodot_android.so")})
    check("ABI native incluse", libs == abis, f"trovate {libs}, attese {abis}")
    # project.binary (impostazioni del progetto) contiene il renderer scelto
    pb = next((n for n in names if n.endswith("project.binary")), None)
    check("project.binary presente", pb is not None)
    if pb:
        blob = z.read(pb)
        check("renderer gl_compatibility nel progetto esportato", b"gl_compatibility" in blob)

    aapt2 = find_tool(a.sdk, "aapt2", a.build_tools)
    code, out = run([aapt2, "dump", "badging", a.apk])
    info = parse_badging(out) if code == 0 else {}
    check("aapt2 dump badging", code == 0 and bool(info), "" if info else out[-300:])
    check("package ID", info.get("package") == a.package, f"{info.get('package')} (atteso {a.package})")
    code, tree = run([aapt2, "dump", "xmltree", "--file", "AndroidManifest.xml", a.apk])
    min_sdk = info.get("min_sdk") or (parse_xml_int(tree, "minSdkVersion") if code == 0 else None)
    gl_es = info.get("gl_es") or (parse_xml_int(tree, "glEsVersion") if code == 0 else None)
    if min_sdk is None or gl_es is None:
        print("  --- badging (prime righe) ---\n" + "\n".join(out.splitlines()[:12]))
        print("  --- xmltree (righe con sdk/gl) ---\n" + "\n".join(
            ln for ln in tree.splitlines() if re.search(r"[sS]dk|glEs", ln)))
    check("minSdk >= 24", (min_sdk or 0) >= 24, f"{min_sdk}")
    check("OpenGL ES 3.0 richiesto (Compatibility)", (gl_es or 0) >= 0x30000, f"{gl_es and hex(gl_es)}")
    orient = parse_orientation(tree) if code == 0 else None
    check("orientamento portrait", is_portrait(orient), f"screenOrientation={orient}")

    apksigner = find_tool(a.sdk, "apksigner", a.build_tools)
    code, sig = run([apksigner, "verify", "--verbose", "--print-certs", a.apk])
    check("firma valida (apksigner verify)", code == 0, "" if code == 0 else sig[-300:])
    v2 = re.search(r"scheme \(APK Signature Scheme v[234]\): true", sig) is not None
    check("schema di firma v2 o superiore", v2)
    cert = re.search(r"certificate DN: (.*)", sig)
    print(f"  info firmatario: {cert.group(1) if cert else 'n/d'}")

    failed = [n for n, p, _ in results if not p]
    report = {"apk": a.apk.name, "size": size, "sha256": sha, "info": info, "checks": [
        {"name": n, "passed": p, "detail": d} for n, p, d in results], "failed": failed}
    if a.json:
        a.json.write_text(json.dumps(report, indent=2, ensure_ascii=False))
    print(f"\n{len(results) - len(failed)}/{len(results)} controlli superati")
    return 0 if not failed else 1


if __name__ == "__main__":
    sys.exit(main())
