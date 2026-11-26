#!/usr/bin/env bash
set -euo pipefail
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy-sidebar"
app_dir="$HOME/.local/share/omarchy-sidebar"
if [[ -f "$config_dir/installed" ]]; then
  args=(remove)
  [[ "${1:-}" != --offline ]] || args+=(--offline)
  python3 "$app_dir/scripts/backend.py" "${args[@]}"
fi
if command -v qs >/dev/null; then qs kill -p "$app_dir/qml" 2>/dev/null || true; fi
if [[ "$(readlink "$HOME/.local/bin/omarchy-sidebar" || true)" == "$app_dir/scripts/omarchy-sidebar" ]]; then
  rm "$HOME/.local/bin/omarchy-sidebar"
fi
rm -f "$config_dir/installed"
rm -rf -- "$app_dir/qml" "$app_dir/scripts"
rmdir "$app_dir" 2>/dev/null || true
echo "Removed. Configuration and backups retained at $config_dir"
