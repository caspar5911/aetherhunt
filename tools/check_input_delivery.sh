#!/usr/bin/env bash
# Focused protected-transport input semantics; no public endpoints or exports.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
"$GODOT" --version | grep -q '^4\.7\.2\.stable' || { echo 'Expected pinned Godot4.7.2'; exit 2; }
mkdir -p build/logs
for suite in run_tests input_delivery_combat network_authority party_client_poll; do
  log="build/logs/input-delivery-${suite}.log"
  if ! timeout 180 "$GODOT" --headless --fixed-fps 60 --path game --script "res://tests/${suite}.gd" >"$log" 2>&1; then
    cat "$log"
    exit 1
  fi
  if grep -Eq 'SCRIPT ERROR|SHADER ERROR|^ERROR:|^FAIL ' "$log"; then
    cat "$log"
    exit 1
  fi
  tail -n 2 "$log"
done
echo 'Input delivery checks passed'
