#!/usr/bin/env python3
"""Emette un'annotazione `::error::` con le ultime righe di un log (uso: ci_annotate.py LOG TITOLO CODICE)."""
import re
import sys

ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")


def escape(text: str) -> str:
    return text.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")


def main() -> int:
    log, title, code = sys.argv[1], sys.argv[2], sys.argv[3]
    lines = [ANSI.sub("", ln.rstrip()) for ln in open(log, encoding="utf-8", errors="replace")]
    tail = "\n".join(lines[-45:])[-3500:]
    print(f"::error title={escape(title)} (uscita {code})::{escape(tail)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
