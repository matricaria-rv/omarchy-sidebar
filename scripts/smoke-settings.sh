#!/usr/bin/env bash
set -euo pipefail
project_dir="$(cd -- "$(dirname -- "$0")/.." && pwd)"
test_dir="$(mktemp -d)"
trap 'rm -rf -- "$test_dir"' EXIT
mkdir -p "$test_dir/runtime" "$test_dir/config"
chmod 700 "$test_dir/runtime"
cp "$project_dir/qml/Settings.qml" "$project_dir/qml/ItemEditor.qml" "$project_dir/qml/AppIcon.qml" "$project_dir/qml/SeparatorLine.qml" "$project_dir/qml/ErrorStore.qml" "$project_dir/qml/ErrorIndicator.qml" "$project_dir/qml/GridLayout.js" "$project_dir/qml/MiniGridPreview.qml" "$project_dir/qml/GridWheelHandler.qml" "$project_dir/qml/GridEditor.qml" "$project_dir/qml/IconPicker.qml" "$test_dir/"
cp "$project_dir/tests/fixtures/icon.png" "$test_dir/Іконка #?%.png"
cp "$project_dir/tests/icon-catalog-probe.py" "$test_dir/"
sed '/import "..\/qml"/d' "$project_dir/tests/${1:-settings-smoke}.qml" > "$test_dir/shell.qml"
result=0
env -u DISPLAY -u WAYLAND_DISPLAY SIDEBAR_SMOKE_SVG="$project_dir/tests/fixtures/icon.svg" SIDEBAR_SMOKE_PNG="$test_dir/Іконка #?%.png" SIDEBAR_SMOKE_JPG="$project_dir/tests/fixtures/icon.jpg" XDG_CONFIG_HOME="$test_dir/config" XDG_RUNTIME_DIR="$test_dir/runtime" QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME=generic QT_QUICK_CONTROLS_STYLE=Basic timeout 10s qs -p "$test_dir" > "$test_dir/log" 2>&1 || result=$?
cat "$test_dir/log"
((result == 0))
rg -q "SETTINGS_SMOKE_OK|EDITOR_INPUT_SMOKE_OK|ICON_PICKER_SMOKE_OK|ERRORS_SMOKE_OK" "$test_dir/log"
