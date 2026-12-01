#!/usr/bin/env bash
# Aetherhunt: the full local check. Imports the project, runs the unit tests and the smoke test headless, and (with
# --export) builds the web and Android debug builds. Exit code 0 only if everything passed.
#   tools/check.sh            import + unit tests + smoke test
#   tools/check.sh --export   ... + web build (build/web) + Android debug APK (build/android)
# GODOT can point at a Godot 4.7.2-stable binary; default: `godot` on PATH.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
"$GODOT" --version | grep -q '^4\.7\.2\.stable' || { echo "Expected Godot 4.7.2-stable, got: $("$GODOT" --version)"; exit 2; }

echo "== import"
"$GODOT" --headless --path game --import >/dev/null 2>&1
echo "== unit tests"
"$GODOT" --headless --path game -s res://tests/run_tests.gd
echo "== smoke test"
"$GODOT" --headless --path game -s res://tests/smoke.gd
echo "== P1 mobile and ultimate regressions"
"$GODOT" --headless --fixed-fps 60 --path game -s res://tests/p1_regressions.gd
echo "== bot playtest (careless must lose, skilled must win)"
"$GODOT" --headless --fixed-fps 60 --path game -s res://tests/bot_hunt.gd -- "seeds=${BOT_SEEDS:-7}"

if [[ "${1:-}" == "--export" ]]; then
  mkdir -p build/web build/android build/logs
  # Preserve diagnostics when an exporter fails; suppressed logs previously made failures opaque.
  export_build() {
    local preset="$1" output="$2" log="$3"
    if ! "$GODOT" --headless --path game --export-debug "$preset" "$output" >"$log" 2>&1; then
      cat "$log"
      return 1
    fi
  }
  echo "== web build"
  export_build "Web" ../build/web/index.html build/logs/export-web.log
  test -s build/web/index.pck
  echo "== android debug apk"
  export_build "Android" ../build/android/aetherhunt-debug.apk build/logs/export-android.log
  test -s build/android/aetherhunt-debug.apk
  ls -la build/web/index.pck build/android/aetherhunt-debug.apk
fi
echo "== all checks passed"
