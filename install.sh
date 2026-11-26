#!/usr/bin/env bash
set -euo pipefail
project_dir="$(cd -- "$(dirname -- "$0")" && pwd)"
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy-sidebar"
app_dir="$HOME/.local/share/omarchy-sidebar"
missing=()
command -v qs >/dev/null || missing+=(quickshell)
command -v python3 >/dev/null || missing+=(python)
command -v gio >/dev/null || missing+=(glib2)
[[ -d /usr/lib/qt6/qml/QtQuick/Controls ]] || missing+=(qt6-declarative)
if ((${#missing[@]})); then
  if [[ "${1:-}" == --install-deps ]]; then sudo pacman -S --needed "${missing[@]}"; else
    echo "Missing packages: ${missing[*]}. Run ./install.sh --install-deps" >&2; exit 1
  fi
fi
if [[ "$project_dir" != "$app_dir" ]]; then
  mkdir -p "$app_dir"
  cp -r "$project_dir/qml" "$project_dir/scripts" "$app_dir/"
fi
mkdir -p "$HOME/.local/bin" "$config_dir"
if [[ -e "$HOME/.local/bin/omarchy-sidebar" && "$(readlink "$HOME/.local/bin/omarchy-sidebar" || true)" != "$app_dir/scripts/omarchy-sidebar" ]]; then
  echo 'Existing launcher is not owned by this installer; refusing to replace it.' >&2; exit 1
fi
python3 "$app_dir/scripts/backend.py" init
ln -sfn "$app_dir/scripts/omarchy-sidebar" "$HOME/.local/bin/omarchy-sidebar"
if [[ "${1:-}" == --no-integrate ]]; then
  echo 'Installed without Hyprland integration. Start with ~/.local/bin/omarchy-sidebar start'
else
  python3 "$app_dir/scripts/backend.py" integrate
  touch "$config_dir/installed"
  echo 'Installed. Run ~/.local/bin/omarchy-sidebar start'
fi
