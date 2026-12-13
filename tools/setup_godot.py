#!/usr/bin/env python3
"""Individua o scarica Godot 4.8-stable (versione bloccata) e ne verifica il checksum.

Uso:
    python3 tools/setup_godot.py            # installa se manca, verifica, stampa il percorso
    python3 tools/setup_godot.py --check    # non scarica: verifica solo l'installazione presente
    python3 tools/setup_godot.py --print-path

Ordine di ricerca del binario:
    1. variabile d'ambiente GODOT_BIN (percorso a un eseguibile Godot 4.8 già presente);
    2. installazione locale in tools/.bin/godot-4.8-stable/ (ignorata da Git);
    3. download da github.com/godotengine/godot-builds, con verifica SHA-512.

Python 3 standard, nessuna dipendenza esterna. Il checksum è quello pubblicato nel
file SHA512-SUMS.txt della release ufficiale 4.8-stable e fissato qui sotto: un
download con hash diverso viene rifiutato e cancellato.
"""
import argparse
import hashlib
import os
import platform
import stat
import subprocess
import sys
import urllib.request
import zipfile
from pathlib import Path

VERSION = "4.8-stable"
VERSION_STRING_PREFIX = "4.8.stable"  # prefisso atteso da `godot --version`
BASE_URL = f"https://github.com/godotengine/godot-builds/releases/download/{VERSION}/"
ROOT = Path(__file__).resolve().parent.parent
INSTALL_DIR = ROOT / "tools" / ".bin" / f"godot-{VERSION}"

# piattaforma -> (archivio, SHA-512 ufficiale, eseguibile da usare dentro l'archivio)
PLATFORMS = {
    "linux-x86_64": (
        "Godot_v4.8-stable_linux.x86_64.zip",
        "3b56f9fe8f0ea24c9af9ed820d6f7897664aef4aa0fba5fa8cfc2ed6022782bb"
        "a1a7a1ca69b940e680b0e942b3e154c651db1609c9eb9c96f31f2fad8352193b",
        "Godot_v4.8-stable_linux.x86_64",
    ),
    "windows-x86_64": (
        "Godot_v4.8-stable_win64.exe.zip",
        "77434f7784af1cdec189904028a8ba1fe491c101d95eed480f9fe09d960eb33c"
        "06bd1115b03f5ad70a644315973b869296eb1cc9b8be45940b0acce4a0dd9b7a",
        "Godot_v4.8-stable_win64_console.exe",
    ),
}


def detect_platform() -> str:
    machine = platform.machine().lower()
    if sys.platform.startswith("linux") and machine in ("x86_64", "amd64"):
        return "linux-x86_64"
    if sys.platform in ("win32", "cygwin") and machine in ("amd64", "x86_64"):
        return "windows-x86_64"
    sys.exit(f"setup_godot: piattaforma non supportata ({sys.platform}/{machine}); "
             "imposta GODOT_BIN con un eseguibile Godot 4.8-stable")


def sha512_of(path: Path) -> str:
    h = hashlib.sha512()
    with path.open("rb") as f:
        for block in iter(lambda: f.read(1 << 20), b""):
            h.update(block)
    return h.hexdigest()


def godot_version(binary: Path) -> str:
    """Restituisce l'output di `--version` o stringa vuota se non eseguibile."""
    try:
        r = subprocess.run([str(binary), "--version"], capture_output=True, text=True, timeout=60)
    except (OSError, subprocess.SubprocessError):
        return ""
    return r.stdout.strip().splitlines()[-1] if r.stdout.strip() else ""


def installed_binary(plat: str) -> Path:
    return INSTALL_DIR / PLATFORMS[plat][2]


def download_and_install(plat: str) -> None:
    archive, expected, _ = PLATFORMS[plat]
    INSTALL_DIR.mkdir(parents=True, exist_ok=True)
    target = INSTALL_DIR / archive
    print(f"setup_godot: scarico {BASE_URL}{archive}")
    with urllib.request.urlopen(BASE_URL + archive, timeout=300) as r, target.open("wb") as out:
        while True:
            block = r.read(1 << 20)
            if not block:
                break
            out.write(block)
    got = sha512_of(target)
    if got != expected:
        target.unlink()
        sys.exit(f"setup_godot: CHECKSUM NON VALIDO per {archive}\n  atteso {expected}\n  ottenuto {got}")
    print(f"setup_godot: SHA-512 verificato ({got[:16]}…)")
    with zipfile.ZipFile(target) as z:
        z.extractall(INSTALL_DIR)
    binary = installed_binary(plat)
    binary.chmod(binary.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)
    target.unlink()


def resolve(download: bool) -> Path:
    plat = detect_platform()
    env = os.environ.get("GODOT_BIN")
    if env:
        binary = Path(env)
        if not binary.is_file():
            sys.exit(f"setup_godot: GODOT_BIN non è un file: {env}")
    else:
        binary = installed_binary(plat)
        if not binary.is_file():
            if not download:
                sys.exit("setup_godot: Godot 4.8-stable non installato (esegui tools/setup_godot.py)")
            download_and_install(plat)
    version = godot_version(binary)
    if not version.startswith(VERSION_STRING_PREFIX):
        sys.exit(f"setup_godot: versione inattesa «{version}» (attesa {VERSION_STRING_PREFIX}*): {binary}")
    return binary


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--check", action="store_true", help="non scaricare: verifica solo")
    ap.add_argument("--print-path", action="store_true", help="stampa solo il percorso del binario")
    args = ap.parse_args()
    binary = resolve(download=not args.check)
    if args.print_path:
        print(binary)
    else:
        print(f"setup_godot: OK {binary}")
        print(f"setup_godot: versione {godot_version(binary)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
