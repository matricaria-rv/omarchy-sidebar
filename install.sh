#!/usr/bin/env bash
set -euo pipefail
if ((EUID == 0)); then echo 'Run as your desktop user, without sudo.' >&2; exit 1; fi
install_deps=false
suggest=false
installer_args=()
while (($#)); do
  case "$1" in
    --install-deps) install_deps=true; shift ;;
    --no-integrate) installer_args+=("$1"); shift ;;
    --toggle-key|--settings-key)
      if (($# < 2)); then echo "Missing value for $1" >&2; exit 2; fi
      installer_args+=("$1" "$2"); shift 2 ;;
    --suggest-shortcuts) suggest=true; shift ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done
project_dir="$(cd -- "$(dirname -- "$0")" && pwd)"
if "$suggest"; then exec python3 "$project_dir/scripts/backend.py" shortcuts; fi
missing=()
command -v qs >/dev/null || missing+=(quickshell)
command -v python3 >/dev/null || missing+=(python)
command -v gio >/dev/null || missing+=(glib2)
[[ -d /usr/lib/qt6/qml/QtQuick/Controls && -d /usr/lib/qt6/qml/QtQuick/Dialogs ]] || missing+=(qt6-declarative)
[[ -f /usr/lib/qt6/plugins/imageformats/libqsvg.so ]] || missing+=(qt6-svg)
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
# The Python transaction stages code and publishes the launcher only after success.
exec python3 "$project_dir/scripts/install.py" "${installer_args[@]}"
