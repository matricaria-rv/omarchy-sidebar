#!/usr/bin/env bash
set -euo pipefail
if ((EUID == 0)); then echo 'Run as your desktop user, without sudo.' >&2; exit 1; fi
install_deps=false
integrate=true
for argument in "$@"; do
  case "$argument" in
    --install-deps) install_deps=true ;;
    --no-integrate) integrate=false ;;
    *) echo "Unknown option: $argument" >&2; exit 2 ;;
  esac
done
project_dir="$(cd -- "$(dirname -- "$0")" && pwd)"
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy-sidebar"
app_dir="$HOME/.local/share/omarchy-sidebar"
launcher="$HOME/.local/bin/omarchy-sidebar"
missing=()
command -v qs >/dev/null || missing+=(quickshell)
command -v python3 >/dev/null || missing+=(python)
command -v gio >/dev/null || missing+=(glib2)
[[ -d /usr/lib/qt6/qml/QtQuick/Controls ]] || missing+=(qt6-declarative)
if ((${#missing[@]})); then
  if "$install_deps"; then sudo pacman -S --needed "${missing[@]}"; else
    echo "Missing packages: ${missing[*]}. Run ./install.sh --install-deps" >&2; exit 1
  fi
fi
python3 -c 'import sys; assert sys.version_info >= (3, 11), "Python 3.11+ is required"'
version="$(qs --version)"
if [[ ! "$version" =~ Quickshell\ 0\.3\. ]]; then
  echo "Unsupported Quickshell version: $version (requires 0.3.x)" >&2; exit 1
fi
if [[ -e "$launcher" || -L "$launcher" ]]; then
  if [[ "$(readlink "$launcher" || true)" != "$app_dir/scripts/omarchy-sidebar" ]]; then
    echo 'Existing launcher is not owned by this installer; refusing to replace it.' >&2; exit 1
  fi
fi
for target in "$app_dir" "$app_dir/qml" "$app_dir/scripts"; do
  if [[ -L "$target" ]]; then echo "Refusing to install through symlink: $target" >&2; exit 1; fi
done
# Preflight before copying code or creating the launcher.
python3 "$project_dir/scripts/backend.py" init
if "$integrate"; then
  python3 "$project_dir/scripts/backend.py" preflight
fi
mkdir -p "$app_dir" "$HOME/.local/bin" "$config_dir"
if [[ "$project_dir" != "$app_dir" ]]; then
  # Keep the previous installed version reviewable if this is an upgrade.
  for component in qml scripts; do
    if [[ -d "$app_dir/$component" ]]; then
      cp -a "$app_dir/$component" "$app_dir/$component.bak.$(date +%s%N)"
    fi
    cp -r "$project_dir/$component" "$app_dir/"
  done
fi
ln -sfn "$app_dir/scripts/omarchy-sidebar" "$launcher"
if "$integrate"; then
  python3 "$app_dir/scripts/backend.py" integrate
  echo 'Installed. Run ~/.local/bin/omarchy-sidebar start'
else
  echo 'Installed without changing Hyprland integration. Run ~/.local/bin/omarchy-sidebar start'
fi
