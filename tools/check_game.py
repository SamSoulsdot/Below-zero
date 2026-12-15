#!/usr/bin/env python3
"""Verifica riproducibile del progetto Godot in game/ (M0–M1).

Uso:
    python3 tools/check_game.py                 # lint + import + test + runner + avvio + editor
    python3 tools/check_game.py --visual [PNG]  # in più: screenshot e scenario di gioco automatico (cartella <PNG>_scenario)
    python3 tools/check_game.py --skip-editor   # salta l'apertura dell'editor
    python3 tools/check_game.py --require-lint  # fallisce se gdlint/gdformat mancano
    python3 tools/check_game.py --render-check  # in più: il mondo illuminato è disegnato (1080x2400)

Passi (tutti con esecuzione reale; l'esito riporta solo ciò che è stato eseguito):
    1. lint: gdformat --check e gdlint su game/ (se tools/.venv esiste, vedi setup_lint.py);
    2. importazione del progetto con Godot 4.8 (--headless --import);
    3. test unitari con il runner interno (game/tests/run_tests.gd);
    4. controllo del runner: sulle fixture che falliscono deve uscire con codice 1;
    5. avvio della scena principale (marcatore di boot, nessun errore di script);
    6. apertura del progetto nell'editor (--headless --editor --quit);
    7. (opzionale) screenshot: su Linux senza display usa xvfb-run (rendering software
       Mesa: utile per la resa, NON per le prestazioni); su Windows/desktop usa la GPU;
    8. (opzionale, con --visual) scenario di gioco automatico: cammina, scava, salva con F5 e
       scatta 7 screenshot; fallisce su errori di script o controlli non superati.

Python 3 standard, nessuna dipendenza esterna. Codice di uscita 0 solo se tutto passa.
"""
import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

TOOLS = Path(__file__).resolve().parent
ROOT = TOOLS.parent
GAME = ROOT / "game"
sys.path.insert(0, str(TOOLS))
import setup_godot  # noqa: E402

ANSI = re.compile(r"\x1b\[[0-9;]*[A-Za-z]")
ERROR_LINE = re.compile(r"^(SCRIPT ERROR|ERROR|USER ERROR|Parse Error|Compile Error)\b")
BOOT_MARKER = "BOOT_OK main_scene_ready"
failures: list[str] = []


def step(name: str) -> None:
    print(f"\n== {name}")


def ok(msg: str) -> None:
    print(f"  OK   {msg}")


def bad(msg: str) -> None:
    print(f"  FAIL {msg}")
    failures.append(msg)


def run(cmd: list, timeout: int = 300, env: dict | None = None) -> tuple[int, str]:
    r = subprocess.run([str(c) for c in cmd], cwd=GAME, capture_output=True, text=True,
                       timeout=timeout, env=env)
    return r.returncode, ANSI.sub("", r.stdout + r.stderr)


def error_lines(output: str) -> list[str]:
    return [ln.strip() for ln in output.splitlines() if ERROR_LINE.match(ln.strip())]


def gd_files() -> list[str]:
    return sorted(str(p) for p in GAME.rglob("*.gd") if ".godot" not in p.parts)


def venv_tool(name: str) -> Path | None:
    sub, ext = ("Scripts", ".exe") if sys.platform == "win32" else ("bin", "")
    p = TOOLS / ".venv" / sub / (name + ext)
    return p if p.is_file() else None


def check_lint(require: bool) -> None:
    step("1. lint (gdformat --check, gdlint)")
    fmt, lint = venv_tool("gdformat"), venv_tool("gdlint")
    if not fmt or not lint:
        msg = "gdlint/gdformat non disponibili (esegui tools/setup_lint.py): lint NON eseguito"
        bad(msg) if require else print(f"  SKIP {msg}")
        return
    files = gd_files()
    for tool, args in ((fmt, ["--check"]), (lint, [])):
        code, out = run([tool, *args, *files])
        (ok if code == 0 else bad)(f"{tool.name} su {len(files)} file" + ("" if code == 0 else f"\n{out.strip()}"))


def check_import(godot: Path) -> None:
    step("2. importazione del progetto")
    code, out = run([godot, "--headless", "--path", GAME, "--import"])
    errs = error_lines(out)
    if code == 0 and not errs:
        ok("progetto importato da Godot 4.8 senza errori")
    else:
        bad(f"importazione: codice {code}, errori: {errs[:5]}")


def check_tests(godot: Path) -> None:
    step("3. test unitari (runner interno)")
    with tempfile.TemporaryDirectory() as tmp:
        report = Path(tmp) / "report.json"
        code, out = run([godot, "--headless", "--path", GAME, "--script", "res://tests/run_tests.gd",
                         "--", f"--json={report}"], timeout=1200)
        print("  " + "\n  ".join(ln for ln in out.splitlines() if ln.startswith(("[", "  ", "RESULT", "ERRORE"))
                                 and not ln.startswith("[PASS]")))
        m = re.search(r"RESULT: (\d+) test, (\d+) superati, (\d+) falliti", out)
        errs = error_lines(out)
        if code == 0 and m and int(m[1]) > 0 and int(m[3]) == 0 and not errs and report.is_file():
            ok(f"{m[2]}/{m[1]} test superati, report JSON scritto")
        else:
            bad(f"test unitari: codice {code}, riepilogo {m[0] if m else 'assente'}, errori di script: {errs[:5]}")


def check_runner_detects_failures(godot: Path) -> None:
    step("4. il runner segnala i fallimenti (fixture)")
    code, out = run([godot, "--headless", "--path", GAME, "--script", "res://tests/run_tests.gd",
                     "--", "--dir=res://tests/fixtures"])
    fails = out.count("[FAIL]")
    if code == 1 and fails == 2 and "[PASS]" not in out:
        ok("codice di uscita 1 e 2 fallimenti riconosciuti sulle fixture")
    else:
        bad(f"il runner non segnala correttamente le fixture: codice {code}, [FAIL]={fails}")
    code, out = run([godot, "--headless", "--path", GAME, "--script", "res://tests/run_tests.gd",
                     "--", "--filter=nessun_test_con_questo_nome"])
    (ok if code == 1 else bad)(f"nessun test trovato -> codice di uscita 1 (ottenuto {code})")


def check_boot(godot: Path) -> None:
    step("5. avvio della scena principale")
    code, out = run([godot, "--headless", "--path", GAME, "--quit-after", "10"])
    errs = error_lines(out)
    if code == 0 and BOOT_MARKER in out and not errs:
        ok("scena principale caricata (marcatore di boot presente, nessun errore)")
    else:
        bad(f"avvio: codice {code}, marcatore {'presente' if BOOT_MARKER in out else 'ASSENTE'}, errori: {errs[:5]}")


def check_editor(godot: Path) -> None:
    step("6. apertura del progetto nell'editor (headless)")
    code, out = run([godot, "--headless", "--editor", "--path", GAME, "--quit"], timeout=600)
    errs = error_lines(out)
    if code == 0 and not errs:
        ok("l'editor apre il progetto e termina senza errori")
    else:
        bad(f"editor: codice {code}, errori: {errs[:5]}")


def check_visual(godot: Path, png: Path) -> None:
    step("7. screenshot della scena principale")
    png.parent.mkdir(parents=True, exist_ok=True)
    cmd = [godot, "--path", GAME, "--rendering-driver", "opengl3",
           "--script", "res://tests/integration/capture_main.gd", "--", "--ephemeral", f"--out={png}"]
    if sys.platform.startswith("linux") and not os.environ.get("DISPLAY"):
        xvfb = shutil.which("xvfb-run")
        if not xvfb:
            print("  SKIP nessun display e nessun xvfb-run: screenshot NON eseguito")
            return
        cmd = [xvfb, "-a", "-s", "-screen 0 540x1200x24", *cmd]
    code, out = run(cmd, timeout=300)
    adapter = re.search(r"CAPTURE adapter=(.*) size=", out)
    if code == 0 and "CAPTURE_OK" in out and png.is_file():
        ok(f"screenshot salvato in {png} (GPU/driver: {adapter[1] if adapter else '?'})")
    else:
        bad(f"screenshot: codice {code}\n{out[-600:]}")


def check_render(godot: Path) -> None:
    """Regressione del «mondo grigio» (Android): il mondo illuminato deve essere disegnato.

    Formato telefono (1080x2400) e, se disponibile, OpenGL ES (come su Android); su un
    display virtuale è rendering software Mesa: dimostra la resa, non le prestazioni.
    """
    step("9. controllo di rendering (RenderProbe e immagine del mondo, 1080x2400)")
    png = Path(tempfile.gettempdir()) / "below_zero_render_check.png"
    for driver in ("opengl3_es", "opengl3"):
        cmd = [godot, "--path", GAME, "--rendering-driver", driver, "--resolution", "1080x2400",
               "--script", "res://tests/integration/capture_main.gd", "--", "--ephemeral", f"--out={png}"]
        if sys.platform.startswith("linux") and not os.environ.get("DISPLAY"):
            xvfb = shutil.which("xvfb-run")
            if not xvfb:
                bad("nessun display e nessun xvfb-run: controllo di rendering NON eseguito")
                return
            cmd = [xvfb, "-a", "-s", "-screen 0 1080x2400x24", *cmd]
        code, out = run(cmd, timeout=300)
        if driver == "opengl3_es" and "Could not initialize OpenGL ES" in out:
            print("  INFO OpenGL ES non disponibile qui: ripiego su OpenGL 3")
            continue
        probe = re.search(r"RENDER_CHECK ok=\S+.*", out)
        world = re.search(r"WORLD_CHECK ok=\S+.*", out)
        found = [m[0] for m in (probe, world) if m]
        if code == 0 and probe and world and all("ok=true" in m for m in found):
            ok(f"sonda e mondo disegnati con {driver}: {probe[0]} | {world[0]}")
        else:
            bad(f"rendering con {driver}: codice {code}, {found if found else out[-400:]}")
        return


def check_gameplay_scenario(godot: Path, outdir: Path) -> None:
    """Scenario automatico: cammina, scava, salva con F5 e scatta screenshot (rendering software)."""
    step("8. scenario di gioco automatico con screenshot")
    outdir.mkdir(parents=True, exist_ok=True)
    cmd = [godot, "--path", GAME, "--rendering-driver", "opengl3",
           "res://tests/integration/capture_gameplay.tscn", "--", "--ephemeral", f"--outdir={outdir}"]
    if sys.platform.startswith("linux") and not os.environ.get("DISPLAY"):
        xvfb = shutil.which("xvfb-run")
        if not xvfb:
            print("  SKIP nessun display e nessun xvfb-run: scenario NON eseguito")
            return
        cmd = [xvfb, "-a", "-s", "-screen 0 540x1200x24", *cmd]
    code, out = run(cmd, timeout=600)
    # Nel container non c'è una scheda audio: l'errore ALSA è rumore dell'ambiente, non del gioco.
    errs = [e for e in error_lines(out) if "status < 0" not in e]
    shots = sorted(p.name for p in outdir.glob("*.png"))
    if code == 0 and "SCENARIO OK" in out and not errs and len(shots) >= 7:
        ok(f"scenario superato, {len(shots)} screenshot in {outdir}")
    else:
        fails = [l for l in out.splitlines() if "CHECK_FAIL" in l]
        bad(f"scenario: codice {code}, errori: {errs[:5]}, controlli: {fails[:5]}")


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--visual", nargs="?", const=str(Path(tempfile.gettempdir()) / "below_zero_main.png"),
                    help="esegue anche lo screenshot (percorso PNG opzionale)")
    ap.add_argument("--skip-editor", action="store_true")
    ap.add_argument("--render-check", action="store_true",
                    help="controllo di rendering del mondo a 1080x2400 (richiede display o xvfb-run)")
    ap.add_argument("--require-lint", action="store_true")
    args = ap.parse_args()

    godot = setup_godot.resolve(download=True)
    print(f"Godot: {godot}\nVersione: {setup_godot.godot_version(godot)}")
    check_lint(args.require_lint)
    check_import(godot)
    check_tests(godot)
    check_runner_detects_failures(godot)
    check_boot(godot)
    if not args.skip_editor:
        check_editor(godot)
    if args.render_check or args.visual:
        check_render(godot)
    if args.visual:
        check_visual(godot, Path(args.visual))
        check_gameplay_scenario(godot, Path(args.visual).parent / (Path(args.visual).stem + "_scenario"))
    print()
    if failures:
        print(f"check_game: {len(failures)} controlli FALLITI")
        return 1
    print("check_game: tutti i controlli eseguiti sono superati")
    return 0


if __name__ == "__main__":
    sys.exit(main())
