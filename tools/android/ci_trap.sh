# Da includere con `source tools/android/ci_trap.sh "titolo del passo"` all'inizio di un passo CI.
# Salva l'output del passo e, se il passo termina con errore, ne pubblica le ultime righe come
# annotazione GitHub (leggibile via API check-runs anche dove i log completi non sono accessibili).
_ci_title="$1"
_ci_log="$(mktemp)"
exec > >(tee "$_ci_log") 2>&1
_ci_on_exit() {
  local code=$?
  if [ "$code" -ne 0 ]; then
    sleep 2
    python3 "$GITHUB_WORKSPACE/tools/android/ci_annotate.py" "$_ci_log" "$_ci_title" "$code" || true
  fi
}
trap _ci_on_exit EXIT
