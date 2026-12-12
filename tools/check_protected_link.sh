#!/usr/bin/env bash
# Link/ordering evidence only; actual party/action impairment remains a separate gate.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
GODOT="$GODOT" bash tools/check_input_delivery.sh
python3 tools/test_dtls_link.py --godot "$GODOT"
echo 'Protected link checks passed'
