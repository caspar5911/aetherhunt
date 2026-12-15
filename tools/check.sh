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

mkdir -p build/logs
# Godot can exit zero after a runtime script error. Keep each log and fail diagnostics too.
checked_godot() {
  local label="$1"
  shift
  local log="build/logs/${label}.log"
  if ! timeout 180 "$GODOT" "$@" >"$log" 2>&1; then
    cat "$log"
    return 1
  fi
  if grep -Eq 'SCRIPT ERROR|SHADER ERROR|Shader compilation failed|^ERROR:|^FAIL ' "$log"; then
    cat "$log"
    return 1
  fi
  tail -n 2 "$log"
}
echo "== import"
checked_godot import --headless --path game --import
for suite in bristleback_surface_scene staff_visual_target staff_garment_fit vanguard_visual_target hunter_head_craft gear_identity gear_appearance run_tests smoke p1_regressions content_contracts network_authority playable_content progression_loop progression_navigation open_world art_contracts player_settings_scene bristleback_craft landmark_art forest_craft terrain_surfaces forest_navigation hunter_motion_assets hunter_motion_scene hunter_equipment monster_attachments monster_material_identity emberwing_surface_scene moss_golem_surface_scene ground_footprint ground_indicators perspective_fit combat_framing combat_camera_motion camera_ground_coverage hunt_debrief hunt_debrief_layout home_layout hunt_preparation combat_interface hunt_safe_area safe_area_camera safe_modal_layout town_scene forest_roaming hunt_chain_stability field_adventure ridge_adventure patrol_adventure capture_patrol dungeon_adventure party_client_scene field_kit_reach party_client_poll party_transport_selection; do
  echo "== ${suite}"
  checked_godot "$suite" --headless --fixed-fps 60 --path game -s "res://tests/${suite}.gd"
done
echo "== quadruped trajectory and IK geometry"
checked_godot ability_cleanup --headless --fixed-fps 60 --path game --script res://tests/ability_cleanup.gd
python3 -m unittest discover -s tools/art -p "test_*.py"
echo "== bot playtest (careless must lose, skilled must win)"
checked_godot bot_hunt --headless --fixed-fps 60 --path game -s res://tests/bot_hunt.gd -- "seeds=${BOT_SEEDS:-7}"
echo "== bot playtest in the open forest (careless must lose, skilled must win within 6 min)"
checked_godot bot_hunt_forest --headless --fixed-fps 60 --path game -s res://tests/bot_hunt.gd -- "seeds=${FOREST_BOT_SEEDS:-7}" world=emerald_forest
echo "== bot playtest vs the Alpha Bristleback (careless must lose, skilled must win)"
checked_godot bot_hunt_alpha --headless --fixed-fps 60 --path game -s res://tests/bot_hunt.gd -- "seeds=7" tier=alpha
echo "== a saved hunt in the forest keeps its win and materials"
checked_godot forest_rewards --headless --fixed-fps 60 --path game -s res://tests/forest_rewards.gd -- world=emerald_forest
echo "== separate two/four-client authority checks"
python3 tools/test_network.py --godot "$GODOT"
echo "== trusted progression storage and real authority integration"
python3 -m unittest discover -s services/progression -v
python3 tools/test_progression.py --godot "$GODOT"
echo "== trusted party readiness, reservation, lost reward ACK and same-actor rejoin"
python3 tools/test_party_session.py --godot "$GODOT"
echo "== live half-open transport, trusted rejoin, stale socket and expiry"
python3 tools/test_party_liveness.py --godot "$GODOT"
echo "== actual native party controls, four kits and trusted reconnect"
python3 tools/test_party_client.py --godot "$GODOT"
python3 tools/test_party_session.py --godot "$GODOT" --native-client --output build/verification/party-session-native.json
echo "== certificate-checked native WSS controls and wrong-hostname refusal"
GODOT_BIN="$GODOT" python3 tools/test_party_transport.py --local-smoke --duration-ms 6000
GODOT_BIN="$GODOT" python3 tools/test_party_transport.py --identity-only --duration-ms 1000
echo "== verified DTLS link, ordered input journal and IO worker under a stalled renderer"
GODOT="$GODOT" bash tools/check_protected_link.sh
python3 tools/test_party_worker.py --godot "$GODOT"
echo "== actual native party, trusted rewards and blackhole lifecycle over verified DTLS"
python3 tools/test_party_enet.py --godot "$GODOT"
GODOT_BIN="$GODOT" python3 tools/test_party_transport.py --dtls --local-smoke --duration-ms 6000
echo "== trusted party saves with a slow store (30% of replies 150 ms late; RPG-10)"
AETHERHUNT_TEST_SLOW_STORE=0.3:150 python3 tools/test_party_session.py --godot "$GODOT"
echo "== party Thornveil Barrow through the verified DTLS authority, rewards saved in the real trusted store"
(cd tools && python3 test_party_barrow.py --godot "$GODOT" --trusted)
echo "== Ember Ridge through the authority: level gate at join, trusted 30 XP defeats"
(cd tools && python3 test_party_barrow.py --godot "$GODOT" --ridge)
echo "== online preparation: leave closes the visit, trusted craft/equip/socket, refusals, the Online Forge screen"
(cd tools && python3 test_online_prepare.py --godot "$GODOT")
echo "== field patrol through original-HP native DTLS combat, trusted parts and exact reward retry"
python3 tools/test_field_patrol.py --godot "$GODOT"

if [[ "${1:-}" == "--export" ]]; then
  mkdir -p build/web build/android build/logs
  # Preserve diagnostics when an exporter fails; suppressed logs previously made failures opaque.
  export_build() {
    local preset="$1" output="$2" log="$3"
    if ! timeout 180 "$GODOT" --headless --path game --export-debug "$preset" "$output" >"$log" 2>&1; then
      cat "$log"
      return 1
    fi
    if grep -Eq 'SCRIPT ERROR|^ERROR:' "$log"; then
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
