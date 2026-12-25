#!/usr/bin/env bash
set -euo pipefail
project_dir="$(cd -- "$(dirname -- "$0")/.." && pwd)"
test_dir="$(mktemp -d)"
trap 'rm -rf -- "$test_dir"' EXIT
mkdir -p "$test_dir/runtime" "$test_dir/qml" "$test_dir/scripts"
chmod 700 "$test_dir/runtime"
cp "$project_dir/qml/BackendProcess.qml" "$project_dir/qml/BackendSession.qml" "$test_dir/qml/"
cp "$project_dir/qml/qmldir" "$project_dir/qml/I18n.qml" "$test_dir/qml/"
cp -r "$project_dir/qml/locales" "$test_dir/qml/"
cp "$project_dir/tests/session-probe.py" "$test_dir/scripts/"
sed '/import "..\/qml"/d' "$project_dir/tests/session-smoke.qml" > "$test_dir/qml/shell.qml"
for mode in once always hang idle; do
  result=0
  env -u DISPLAY -u WAYLAND_DISPLAY SIDEBAR_SESSION_MODE="$mode" SIDEBAR_SESSION_MARKER="$test_dir/$mode" XDG_RUNTIME_DIR="$test_dir/runtime" XDG_CONFIG_HOME="$test_dir/config" QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME=generic QT_QUICK_CONTROLS_STYLE=Basic timeout 8s qs -p "$test_dir/qml" > "$test_dir/log" 2>&1 || result=$?
  cat "$test_dir/log"
  ((result == 0))
  case "$mode" in
    once) rg -q SESSION_RECOVERY_OK "$test_dir/log" ;;
    idle) rg -q SESSION_HIDDEN_ALIVE_OK "$test_dir/log" ;;
    *) rg -q SESSION_CIRCUIT_OK "$test_dir/log" ;;
  esac
  expected=1
  [[ "$mode" != once ]] || expected=2
  [[ "$mode" != always ]] || expected=4
  [[ "$(cat "$test_dir/$mode")" == "$expected" ]]
done
