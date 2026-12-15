#!/usr/bin/env bash
# Test di avvio su emulatore (eseguito dal workflow dentro android-emulator-runner).
# Uso: emulator_smoke.sh APK PACKAGE OUT_DIR
# Verifica: installazione, processo vivo dopo l'avvio, marcatore BOOT_OK nel logcat,
# shader collegati, mondo disegnato (RENDER_CHECK), nessun crash/ANR; salva logcat e screenshot in OUT_DIR. Esito != 0 se un controllo fallisce.
# NB: emulatore x86_64 con GPU software: dimostra l'avvio, NON le prestazioni.
set -u
APK="$1"; PKG="$2"; OUT="$3"
mkdir -p "$OUT"
exec > >(tee "$OUT/result.txt") 2>&1
fail=0
adb install -r "$APK" || { echo "FAIL installazione"; exit 1; }
echo "OK   installazione"
adb logcat -c
adb shell monkey -p "$PKG" -c android.intent.category.LAUNCHER 1 >"$OUT/monkey.txt" 2>&1
sleep 50
PID="$(adb shell pidof "$PKG" | tr -d '\r')"
adb logcat -d >"$OUT/logcat.txt"
adb exec-out screencap -p >"$OUT/screen.png" 2>/dev/null
if [ -n "$PID" ]; then echo "OK   processo vivo (pid $PID)"; else echo "FAIL processo non in esecuzione"; fail=1; fi
if grep -q "BOOT_OK main_scene_ready" "$OUT/logcat.txt"; then echo "OK   marcatore di avvio nel logcat"; else echo "FAIL marcatore di avvio assente"; fail=1; fi
# Regressione «mondo grigio»: shader non collegati dal driver e sonda di rendering 2D
# illuminato (RenderProbe, indipendente dallo stato di gioco).
SHADER_ERR="Program linking failed|shader failed to compile|shader compilation failed|GL_MAX_FRAGMENT_UNIFORM_VECTORS|GL_MAX_VERTEX_UNIFORM_VECTORS|active uniforms exceed"
if grep -qiE "$SHADER_ERR" "$OUT/logcat.txt"; then
  echo "FAIL shader non compilati/collegati dal driver"; grep -iE "$SHADER_ERR" "$OUT/logcat.txt" | head -4; fail=1
else echo "OK   nessun errore di compilazione/collegamento degli shader"; fi
if grep -q "RENDER_CHECK ok=true" "$OUT/logcat.txt"; then echo "OK   $(grep -o 'RENDER_CHECK ok=true.*' "$OUT/logcat.txt" | head -1)"
else echo "FAIL autocontrollo di rendering: $(grep -o 'RENDER_CHECK.*' "$OUT/logcat.txt" | head -1)"; fail=1; fi
if grep -qE "FATAL EXCEPTION|Fatal signal|ANR in|SCRIPT ERROR" "$OUT/logcat.txt"; then
  echo "FAIL crash/ANR/errori di script nel logcat"; grep -E "FATAL EXCEPTION|Fatal signal|ANR in|SCRIPT ERROR" "$OUT/logcat.txt" | head -5; fail=1
else echo "OK   nessun crash/ANR/errore di script"; fi
sleep 1
exit $fail
