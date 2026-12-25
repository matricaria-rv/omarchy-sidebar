#!/usr/bin/env bash
set -euo pipefail
project_dir="$(cd -- "$(dirname -- "$0")/.." && pwd)"
test_dir="$(mktemp -d)"
trap 'rm -rf -- "$test_dir"' EXIT
mkdir -p "$test_dir/runtime"
chmod 700 "$test_dir/runtime"
mkdir -p "$test_dir/Кирилиця #?% папка"
cp "$project_dir/tests/fixtures/icon.png" "$test_dir/local icon.png"
for layout in 'repository with spaces' '.local/share/omarchy-sidebar'; do
  shell_dir="$test_dir/$layout/qml"
  mkdir -p "$shell_dir" "$test_dir/$layout/scripts" "$test_dir/$layout/config"
  cp "$project_dir/scripts/backend.py" "$test_dir/$layout/scripts/backend.py"
  cp "$project_dir/scripts/launching.py" "$project_dir/scripts/backup_archive.py" "$project_dir/scripts/diagnostics.py" "$project_dir/scripts/decorations.py" "$project_dir/scripts/config_migration.py" "$project_dir/scripts/localization.py" "$test_dir/$layout/scripts/"
  cp -r "$project_dir/qml/locales" "$shell_dir/"
  cp "$project_dir/qml/BackendProcess.qml" "$shell_dir/"
  sed '/import "..\/qml"/d' "$project_dir/tests/backend-smoke.qml" > "$shell_dir/shell.qml"
  for initial_columns in 3 4; do
  result=0
  # An unrelated working directory must not affect Python's filesystem path.
  (cd /; env -u DISPLAY -u WAYLAND_DISPLAY SIDEBAR_SMOKE_FOLDER="$test_dir/Кирилиця #?% папка" SIDEBAR_SMOKE_ICON="$test_dir/local icon.png" SIDEBAR_SMOKE_INITIAL_COLUMNS="$initial_columns" XDG_CONFIG_HOME="$test_dir/$layout/config" XDG_RUNTIME_DIR="$test_dir/runtime" QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME=generic QT_QUICK_CONTROLS_STYLE=Basic timeout 10s qs -n -p "$shell_dir") > "$test_dir/log" 2>&1 || result=$?
  cat "$test_dir/log"
  ((result == 0))
  rg -q BACKEND_SMOKE_OK "$test_dir/log"
  done
done
