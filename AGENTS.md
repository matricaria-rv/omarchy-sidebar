# Working on Omarchy Sidebar 1.0.0

Read README.md, PROJECT_SPEC.md, ARCHITECTURE.md and VALIDATION.md. Stable `main`
is grid-only; carousel work belongs on `experimental`. Do not rewrite established
components or edit user/system configuration as part of ordinary tests.

## Invariants

- Keep Quickshell/QML, native Hyprland models, Python standard library and schema 1.
- Preserve every page, pin, folder, command, asset, coordinate, preset and saved key.
  Canonical coordinates remain vertical. GridLayout owns projection/inverse/pixels.
  No compaction or deletion when shrinking the visible grid.
- Migration validates before backup/write; unknown fields still fail. Never change
  shortcuts silently. Current defaults: Super+Alt+Z and Super+Alt+F10.
- Integration owns only marked includes and exact commands. Lua callback IDs or
  descriptions alone are not ownership evidence. Never execute opaque callbacks.
  Preserve Lua/legacy conflict, ID-renumbering and reinstall regression fixtures.
- Layer Shell Normal, exclusive zone 0, bounded input mask; hiding never exits.
  One managed runtime/flock, finite recovery, no replay of launch/save requests.
- Shift always bypasses activation; optional repeatCommand is a transient payload,
  not a mutation of the pinned entry. New instances depend on application support.
- Separators live outside cells, selected by stable IDs. Preview is UI-only; runtime
  lines stay passive. Text/blocks reserve visual space without altering coordinates.
- Theme roles: background, foreground, accent. Manual values remain intact. Images
  preserve aspect/alpha; disabled/hidden decoration spin must stop.
- Add new exported QML components to qml/qmldir; smoke fixtures copy it and locales.
- All interface text belongs in qml/locales/en.json and uk.json. Translate errors at
  display time and never translate user names/paths. Keep localized focus tests.
  New languages need a catalog, validated selector option and locale tests.
- ZIP imports validate paths/types/sizes/hashes/schema before writes; never extractall
  or execute commands. Keep rollback/command-consent/asset traversal tests.
- No secrets, user configuration, logs, caches or machine-specific screenshots in Git.
  Documentation screenshots use clearly labeled isolated sample configurations.

## Verification

Run scripts/check.sh, scripts/smoke-backend.sh, scripts/smoke-session.sh and all
settings probes listed in VALIDATION.md. Tests use temporary HOME/XDG directories.
Check installed API metadata and current official docs before changing integrations.
For live tests, scripts/smoke-wayland.py is opt-in and must not install, replace
bindings, change themes or touch the user's running Sidebar service.

Static/offscreen tests do not prove Wayland masks, focus or physical shortcuts.
Record actual results and limits in VALIDATION.md. After authorized real Hyprland
config edits, reload and inspect configerrors; ordinary project tests must not edit
those files. Verify each push; release publication follows its pre-publication report.
