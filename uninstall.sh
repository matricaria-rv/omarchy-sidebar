#!/usr/bin/env bash
set -euo pipefail
if ((EUID == 0)); then echo 'Run as your desktop user, without sudo.' >&2; exit 1; fi
if (($# > 1)) || [[ "${1:-}" != "" && "${1:-}" != --offline ]]; then
  echo 'Usage: ./uninstall.sh [--offline]' >&2; exit 2
fi
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy-sidebar"
app_dir="$HOME/.local/share/omarchy-sidebar"
for target in "$app_dir" "$app_dir/qml" "$app_dir/scripts"; do
  if [[ -L "$target" ]]; then echo "Refusing to uninstall through symlink: $target" >&2; exit 1; fi
done
if [[ -f "$app_dir/scripts/runtime.py" ]]; then
  python3 "$app_dir/scripts/runtime.py" stop
fi
if [[ -f "$app_dir/scripts/backend.py" ]]; then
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
