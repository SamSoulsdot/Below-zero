#!/usr/bin/env python3
"""Prepara l'ambiente per l'export Android di Godot 4.8-stable (usato dal workflow CI).

Uso:
    python3 tools/android/setup_android.py templates [--cache DIR]
    python3 tools/android/setup_android.py env --sdk DIR --java-home DIR [--keystore FILE]

`templates`: scarica i template ufficiali di export 4.8-stable da godot-builds, ne verifica
lo SHA-512 (fissato qui sotto, da SHA512-SUMS.txt della release) ed estrae in
~/.local/share/godot/export_templates/4.8.stable/ solo i file Android.

`env`: usa la chiave di debug EFFIMERA del runner (se manca la crea con keytool; password
convenzionale di debug, non un segreto; su un runner pulito Godot l'ha già creata) e scrive in editor_settings-4.8.tres i percorsi di JDK, SDK e keystore.
Nessuna chiave o segreto entra nel repository. Python 3 standard.
"""
import argparse
import hashlib
import os
import re
import shutil
import subprocess
import sys
import urllib.request
import zipfile
from pathlib import Path

VERSION = "4.8-stable"
TEMPLATE_DIR_NAME = "4.8.stable"
ARCHIVE = "Godot_v4.8-stable_export_templates.tpz"
SHA512 = (
    "1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed49"
    "7fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307"
)
URL = f"https://github.com/godotengine/godot-builds/releases/download/{VERSION}/{ARCHIVE}"
KEY_ALIAS = "androiddebugkey"
KEY_PASS = "android"  # convenzione Android per le chiavi di debug: non è un segreto
SETTINGS_FILE = "editor_settings-4.8.tres"


def sha512_of(path: Path) -> str:
    h = hashlib.sha512()
    with path.open("rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def data_home() -> Path:
    return Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local" / "share"))


def config_home() -> Path:
    return Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))


def cmd_templates(cache: Path) -> int:
    dest = data_home() / "godot" / "export_templates" / TEMPLATE_DIR_NAME
    if (dest / "android_debug.apk").is_file() and (dest / "version.txt").is_file():
        print(f"template già presenti: {dest}")
        return 0
    cache.mkdir(parents=True, exist_ok=True)
    archive = cache / ARCHIVE
    if not archive.is_file() or sha512_of(archive) != SHA512:
        print(f"download {URL}")
        with urllib.request.urlopen(URL, timeout=600) as r, archive.open("wb") as out:
            shutil.copyfileobj(r, out, 1 << 20)
    got = sha512_of(archive)
    if got != SHA512:
        archive.unlink()
        print(f"SHA-512 diverso (atteso {SHA512[:16]}…, ottenuto {got[:16]}…): file rifiutato")
        return 1
    print(f"SHA-512 verificato ({got[:16]}…)")
    dest.mkdir(parents=True, exist_ok=True)
    wanted = 0
    with zipfile.ZipFile(archive) as z:
        for info in z.infolist():
            name = Path(info.filename).name
            if name == "version.txt" or name.startswith("android_"):
                (dest / name).write_bytes(z.read(info))
                wanted += 1
    version = (dest / "version.txt").read_text().strip()
    if version != TEMPLATE_DIR_NAME + ".official" and not version.startswith(TEMPLATE_DIR_NAME):
        print(f"version.txt inatteso: {version}")
        return 1
    for need in ("android_debug.apk", "android_release.apk", "android_source.zip"):
        if not (dest / need).is_file():
            print(f"manca {need} nei template")
            return 1
    print(f"estratti {wanted} file in {dest} (versione {version})")
    return 0


def settings_text(java_home: str, sdk: str, keystore: str) -> dict:
    return {
        "export/android/java_sdk_path": java_home,
        "export/android/android_sdk_path": sdk,
        "export/android/debug_keystore": keystore,
        "export/android/debug_keystore_user": KEY_ALIAS,
        "export/android/debug_keystore_pass": KEY_PASS,
    }


def merge_settings(text: str, values: dict) -> str:
    """Inserisce/sostituisce le chiavi nella sezione [resource] mantenendo il resto."""
    if "[resource]" not in text:
        text = '[gd_resource type="EditorSettings" format=3]\n\n[resource]\n'
    for key, val in values.items():
        line = f'{key} = "{val}"'
        pattern = re.compile(rf"^{re.escape(key)} = .*$", re.M)
        if pattern.search(text):
            text = pattern.sub(lambda _m: line, text)
        else:
            text = text.rstrip("\n") + "\n" + line + "\n"
    return text


def cmd_env(sdk: str, java_home: str, keystore: Path) -> int:
    if not keystore.is_file():
        keystore.parent.mkdir(parents=True, exist_ok=True)
        keytool = Path(java_home) / "bin" / "keytool"
        r = subprocess.run(
            [str(keytool), "-genkeypair", "-v", "-keystore", str(keystore), "-alias", KEY_ALIAS,
             "-storepass", KEY_PASS, "-keypass", KEY_PASS, "-keyalg", "RSA", "-keysize", "2048",
             "-validity", "10000", "-dname", "CN=Android Debug,O=Android,C=US"],
            capture_output=True, text=True)
        if r.returncode != 0:
            print(r.stdout + r.stderr)
            return 1
        print(f"chiave di debug effimera creata: {keystore}")
    cfg_dir = config_home() / "godot"
    cfg_dir.mkdir(parents=True, exist_ok=True)
    path = cfg_dir / SETTINGS_FILE
    text = path.read_text() if path.is_file() else ""
    path.write_text(merge_settings(text, settings_text(java_home, sdk, str(keystore))))
    print(f"impostazioni dell'editor scritte in {path}")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawTextHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    t = sub.add_parser("templates")
    t.add_argument("--cache", type=Path, default=Path.home() / ".cache" / "below-zero-godot")
    e = sub.add_parser("env")
    e.add_argument("--sdk", required=True)
    e.add_argument("--java-home", required=True)
    e.add_argument("--keystore", type=Path, default=data_home() / "godot" / "keystores" / "debug.keystore")
    a = ap.parse_args()
    if a.cmd == "templates":
        return cmd_templates(a.cache)
    return cmd_env(a.sdk, a.java_home, a.keystore)


if __name__ == "__main__":
    sys.exit(main())
