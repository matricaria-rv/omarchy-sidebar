#!/usr/bin/env bash
set -euo pipefail
project_dir="$(cd -- "$(dirname -- "$0")/.." && pwd)"
test_dir="$(mktemp -d)"
trap 'rm -rf -- "$test_dir"' EXIT
mkdir -p "$test_dir/runtime" "$test_dir/config"
chmod 700 "$test_dir/runtime"
cp "$project_dir"/qml/*.qml "$project_dir"/qml/*.js "$test_dir/"
cp "$project_dir/qml/qmldir" "$project_dir/qml/I18n.qml" "$test_dir/"
cp -r "$project_dir/qml/locales" "$test_dir/"
cp "$project_dir/tests/fixtures/icon.png" "$test_dir/Іконка #?%.png"
cp "$project_dir/tests/icon-catalog-probe.py" "$test_dir/"
sed -e '/import "..\/qml"/d' -e 's@"../qml/@"@g' "$project_dir/tests/${1:-settings-smoke}.qml" > "$test_dir/shell.qml"
result=0
env -u DISPLAY -u WAYLAND_DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE -u DBUS_SESSION_BUS_ADDRESS SIDEBAR_SMOKE_WIDE="$project_dir/tests/fixtures/wide-decoration.svg" SIDEBAR_SMOKE_SVG="$project_dir/tests/fixtures/icon.svg" SIDEBAR_SMOKE_PNG="$test_dir/Іконка #?%.png" SIDEBAR_SMOKE_JPG="$project_dir/tests/fixtures/icon.jpg" XDG_CONFIG_HOME="$test_dir/config" XDG_RUNTIME_DIR="$test_dir/runtime" QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME=generic QT_QUICK_CONTROLS_STYLE=Basic timeout 10s qs -p "$test_dir" > "$test_dir/log" 2>&1 || result=$?
cat "$test_dir/log"
((result == 0))
rg -q "SETTINGS_SMOKE_OK|EDITOR_INPUT_SMOKE_OK|ICON_PICKER_SMOKE_OK|ERRORS_SMOKE_OK|V05_SMOKE_OK|V051_SMOKE_OK|SHIFT_LAUNCH_SMOKE_OK|CAROUSEL_SMOKE_OK|DECORATION_SMOKE_OK|APPEARANCE_SMOKE_OK|BLOCKS_SMOKE_OK" "$test_dir/log"

if rg -n "TypeError|ReferenceError|SyntaxError|Binding loop|Cannot assign|Unable to assign|is not a type" "$test_dir/log"; then exit 1; fi
