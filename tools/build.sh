#!/usr/bin/env bash
# Rebuild everything. Usage: tools/build.sh [web|linux|android|all]   (default all)
set -euo pipefail
cd "$(dirname "$0")/.."
export XDG_CONFIG_HOME=~/apps/godot/config
G=~/apps/godot/godot
what="${1:-all}"
# R1 gates: never export an unregistered, broken or over-budget asset.
python3 tools/licence_gate.py
python3 tools/asset_audit.py --md development/ASSET_AUDIT_REPORT.md --json /tmp/opencode/asset_audit.json
python3 tools/sync_web_head.py
$G --headless --path . --import >/dev/null 2>&1 || true
if [[ $what == all || $what == linux ]]; then $G --headless --path . --export-release "Linux" build/last-attendance.x86_64 2>&1 | grep -E "ERROR|error" || true; fi
if [[ $what == all || $what == web ]]; then mkdir -p build/web && $G --headless --path . --export-release "Web" build/web/index.html 2>&1 | grep -E "ERROR|error" || true; fi
if [[ $what == all || $what == android ]]; then $G --headless --path . --export-debug "Android" build/last-attendance.apk 2>&1 | grep -E "ERROR|error" | grep -v 5037 || true; fi
# a failed signing still leaves an .apk behind, so check it (seen 2026-12-15: /tmp quota)
if [[ $what == all || $what == android ]]; then
	JAVA_HOME=$HOME/apps/android/jdk "$(ls -d $HOME/apps/android/sdk/build-tools/* | tail -1)/apksigner" verify build/last-attendance.apk >/dev/null \
		&& echo "apk signature: PASS" || { echo "apk signature: FAIL"; exit 1; }
fi
ls -la build/ build/web | grep -E "x86_64|apk|index\.(pck|wasm|html)"
