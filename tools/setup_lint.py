#!/usr/bin/env python3
"""Crea tools/.venv con gdtoolkit (gdlint, gdformat) alla versione bloccata.

Uso: python3 tools/setup_lint.py

gdtoolkit è uno strumento di sviluppo (non entra nel gioco né nell'export). Se non è
installato, tools/check_game.py segnala «lint non disponibile» invece di fallire.
Python 3 standard, nessuna dipendenza esterna per questo script.
"""
import subprocess
import sys
import venv
from pathlib import Path

GDTOOLKIT_VERSION = "4.8.0"
ROOT = Path(__file__).resolve().parent.parent
VENV = ROOT / "tools" / ".venv"


def venv_bin(name: str) -> Path:
    sub = "Scripts" if sys.platform == "win32" else "bin"
    exe = name + (".exe" if sys.platform == "win32" else "")
    return VENV / sub / exe


def main() -> int:
    if not VENV.exists():
        print(f"setup_lint: creo {VENV}")
        venv.create(VENV, with_pip=True)
    py = venv_bin("python")
    subprocess.run([str(py), "-m", "pip", "install", "-q", f"gdtoolkit=={GDTOOLKIT_VERSION}"], check=True)
    for tool in ("gdlint", "gdformat"):
        r = subprocess.run([str(venv_bin(tool)), "--version"], capture_output=True, text=True, check=True)
        print(f"setup_lint: {tool} {r.stdout.strip()}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
