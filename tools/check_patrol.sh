#!/usr/bin/env bash
# Focused gameplay checks; a Godot script diagnostic is a failure even if its process exits zero.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/home/casparlzk/.local/bin/godot}"
mkdir -p build/logs
for suite in run_tests patrol_adventure field_adventure ridge_adventure dungeon_adventure party_client_scene capture_patrol; do
  log="build/logs/patrol-${suite}.log"
  if ! timeout 180 "$GODOT" --headless --fixed-fps 60 --path game -s "res://tests/${suite}.gd" >"$log" 2>&1; then
    cat "$log";exit 1
  fi
  if grep -Eq 'SCRIPT ERROR|SHADER ERROR|^ERROR:|^FAIL ' "$log"; then cat "$log";exit 1;fi
  tail -n 2 "$log"
done
echo 'Patrol checks passed'
