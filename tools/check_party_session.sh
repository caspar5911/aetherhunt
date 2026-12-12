#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-$HOME/.local/bin/godot}"
"$GODOT" --headless --path game --script res://tests/run_tests.gd
"$GODOT" --headless --path game --script res://tests/content_contracts.gd
"$GODOT" --headless --path game --script res://tests/progression_loop.gd
python3 tools/test_network.py --godot "$GODOT"
python3 tools/test_progression.py --godot "$GODOT"
python3 tools/test_party_session.py --godot "$GODOT"
echo "Party session checks passed"
