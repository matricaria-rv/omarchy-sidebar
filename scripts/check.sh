#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
python3 -m unittest discover -s tests -v
if command -v node >/dev/null; then node tests/navigation.cjs; else echo 'SKIP: navigation test requires Node.js (development only)'; fi
bash -n install.sh uninstall.sh scripts/omarchy-sidebar
lint_bin="$(command -v qmllint || true)"
[[ -n "$lint_bin" ]] || lint_bin=/usr/lib/qt6/bin/qmllint
"$lint_bin" qml/*.qml
