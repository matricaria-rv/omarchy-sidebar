# 1.0.0 validation — 2026-12-25

## Automated checks

- `scripts/check.sh`: 160 Python tests; six Node suites; Bash syntax, Python compile,
  strict QML lint. PanelWindow's documented dynamic backend yields one informational
  lint diagnostic, not a warning.
- Python covers schema/migration backup and failure atomicity, preserved coordinates,
  pages/presets/assets, JSON/ZIP round trips, unsafe archives/rollback, Lua ownership
  and renumbered callbacks, repeated installation/uninstallation, IPC/focus, finite
  recovery, asynchronous launch beyond 10 seconds, real failure reporting and reaping.
- New release tests cover retired settings in presets, failed migrations, locale
  precedence, catalog/key/placeholder parity, unchanged user names and localized focus.
- Node covers reversible grid geometry, sparse/incomplete blocks, both orientations,
  block gaps, headers/boundaries, navigation, exact window matching/MRU, pages, presets,
  WASD and decorative inheritance/aspect. No carousel code runs in stable.
- Nine Qt offscreen probes: settings, editor input, icon picker, errors, pages/window
  states, numeric/wheel controls, Shift mouse/key input, decoration pixels/tint/alpha/
  spin and live localization/presets/reopening. No QML binding/type errors allowed.
- `scripts/smoke-backend.sh`: production QML/Python protocol in repository and installed
  paths containing spaces, two initial configurations each.
- `scripts/smoke-session.sh`: recovery, finite failure budget, watchdog and hidden idle.
  Offscreen transport/mask warnings are not claimed as compositor validation.

## Actual Wayland checks

`python3 scripts/smoke-wayland.py` ran against Hyprland **0.57.2**, Quickshell **0.3.2**.
It launches an isolated copy with a synthetic configuration and separate App ID;
no install, theme/binding edits, service restart or user configuration writes.

Confirmed on one 1920×1080 output at scale 1.6 (no rotation):

- Production Layer Shell surfaces on right, left, top and bottom stay within the
  compositor's available region; reserved screen space stays unchanged.
- Production WASD key scope selects and returns to the expected grid entry.
- Settings open, close and reopen in English/Ukrainian/English; the production focus
  helper confirms the exact test client's address in the compositor after dispatch.
- Property editor fits its scroll area after layout settles at the tested scale.
- Real sample screenshots in `docs/images/` are captured from the tested QML items;
  they contain no personal configuration or desktop windows.

This short test does **not** validate physical hotkey delivery, pointer pass-through,
all input devices, every application, mixed-scale hotplug or long-duration stability.

## Reproduce

```bash
scripts/check.sh
scripts/smoke-backend.sh
scripts/smoke-session.sh
for probe in settings-smoke editor-input-smoke icon-picker-smoke errors-smoke \
  v05-smoke v051-smoke launch-input-smoke decoration-smoke appearance-smoke; do
  scripts/smoke-settings.sh "$probe" || break
done
# Opt-in: opens temporary windows in the current Hyprland session.
python3 scripts/smoke-wayland.py
```

QtTest/Node.js are development dependencies. Installer tests use temporary HOME/XDG
roots. The live probe needs a working Hyprland connection and does not install anything.

## Remaining manual acceptance / known limits

1. Update an actual installation, verify unchanged pins/assets/keys and Super+Alt+Z /
   Super+Alt+F10 repeatedly, including settings on another workspace. Log out/in or
   reboot to confirm the existing autostart integration. No real installation was changed.
2. On every edge, test mouse activation/hide, transparent-area click-through, Esc,
   arrows/WASD/Space/Enter, Shift+click/Enter and both wheel axes/Shift page changes.
   Verify full/grid/custom lengths and very small/oversized grids.
3. Test multiple monitors, fractional/mixed scales, rotation, hotplug, changing system
   panel height and fullscreen protection. No system monitor/theme settings were changed.
4. Change the real Omarchy theme and verify palette/tint/manual-color behavior. Backend
   theme changes are tested with fixtures; real system theme switching remains manual.
5. Exercise native file dialogs, clipboard, drag/drop, icon picking, page management,
   separators/long headings, decoration/preset edits and ZIP export/import through GUI.
6. Test diagnostics' short/long errors, dedup/clear, hover popup bounds and restart with
   unsaved edits; run hidden for an hour and use daily for several days. Short recovery
   tests do not prove long uptime or CPU use on every system.

Application-specific new-window support and uncertain Desktop Entry/window identities
remain conservative. A repeat command may be necessary. Theme/config refresh still
polls every 2 seconds; native window tracking is event-driven. Backup/import rollback
covers handled failures, not a power loss during commit. Existing legacy central
background assets remain portable but are not exposed as stable grid settings.

The isolated live run emitted a Qt host-portal “connection already associated with an
application ID” warning. It did not prevent the tested panel/settings/focus paths;
native file-portal behavior still requires the manual dialog check above.

Publication hygiene: no generated/private files or personal home paths in current
tracked content; no credential-pattern hits in 444 historical blobs. This is a
pattern-based audit, not a guarantee that arbitrary custom text contains no secrets.
