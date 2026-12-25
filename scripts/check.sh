#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "$0")/.."
python3 -m unittest discover -s tests -v
if command -v node >/dev/null; then node tests/navigation.cjs; node tests/layout.cjs; node tests/v05.cjs; node tests/v051.cjs; node tests/decorations.cjs; node tests/appearance.cjs; else echo 'SKIP: navigation/layout tests require Node.js (development only)'; fi
bash -n install.sh uninstall.sh scripts/omarchy-sidebar scripts/*.sh
python3 -m py_compile scripts/*.py tests/*.py
lint_bin="$(command -v qmllint || true)"
[[ -n "$lint_bin" ]] || lint_bin=/usr/lib/qt6/bin/qmllint
# Quickshell selects the PanelWindow backend dynamically; retain its diagnostic as info.
# All other warnings fail the check, including the smoke-test QML files.
# I18n is type-checked through its importers; Qt linting its singleton file
# directly produces a false "not declared as singleton" diagnostic.
qml_files=()
for qml_file in qml/*.qml; do
  [[ "$qml_file" == qml/I18n.qml ]] || qml_files+=("$qml_file")
done
"$lint_bin" --uncreatable-type info -W 0 "${qml_files[@]}" tests/*.qml
