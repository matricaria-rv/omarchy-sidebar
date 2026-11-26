#!/usr/bin/env bash
set -euo pipefail
project_dir="$(cd -- "$(dirname -- "$0")/.." && pwd)"
test_dir="$(mktemp -d)"
trap 'rm -rf -- "$test_dir"' EXIT
mkdir -p "$test_dir/runtime" "$test_dir/config"
chmod 700 "$test_dir/runtime"
cp "$project_dir/qml/Settings.qml" "$test_dir/"
sed '/import "..\/qml"/d' "$project_dir/tests/settings-smoke.qml" > "$test_dir/shell.qml"
result=0
env -u DISPLAY -u WAYLAND_DISPLAY XDG_CONFIG_HOME="$test_dir/config" XDG_RUNTIME_DIR="$test_dir/runtime" QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME=generic QT_QUICK_CONTROLS_STYLE=Basic timeout 10s qs -p "$test_dir" > "$test_dir/log" 2>&1 || result=$?
cat "$test_dir/log"
((result == 0))
rg -q SETTINGS_SMOKE_OK "$test_dir/log"
