#!/usr/bin/env bash
# Task gate for real client controls, presentation and trusted party progression.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$HOME/.local/bin/godot}"
mkdir -p build/logs build/verification
for suite in run_tests party_client_scene field_kit_reach party_client_poll; do
  log="build/logs/party-client-${suite}.log"
  if ! timeout 180 "$GODOT" --headless --fixed-fps 60 --path game --script "res://tests/${suite}.gd" >"$log" 2>&1; then
    cat "$log"
    exit 1
  fi
  if grep -Eq 'SCRIPT ERROR|SHADER ERROR|Shader compilation failed|^ERROR:|^FAIL ' "$log"; then
    cat "$log"
    exit 1
  fi
  tail -n 2 "$log"
done
python3 tools/test_party_client.py --godot "$GODOT"
python3 tools/test_party_session.py --godot "$GODOT" --native-client --output build/verification/party-session-native.json
echo "Party client checks passed"
