# Omarchy Sidebar 1.0.0 — architecture

```text
scripts/omarchy-sidebar → runtime.py → user service / detached supervisor
  → qs -n -p qml → shell.qml → Sidebar / Settings
    → BackendSession → BackendProcess → backend.py
```

- `runtime.py`: one user-wide flock, targeted process ownership, session environment,
  IPC, exact settings-client focus, logs and restart. No unlimited crash loop.
- `shell.qml`, `PanelSession.qml`, `PageState.qml`: shared controller and one hidden/open
  lifecycle. All input devices work together. Hiding never ends a process.
- `Sidebar.qml`: one Layer Shell surface per output, restricted input region, no
  reserved space. Grid navigation, wheel scrolling, page/error indicators.
- `GridLayout.js`: canonical/projected coordinates, inverse mapping, pixel geometry,
  block gaps and separators. `Navigation.js`, `KeyMap.js`, `WheelInput.js` are tested
  independently. Cell size differs from icon artwork size.
- `Settings.qml`, `GridEditor.qml`, `ItemEditor.qml`: detached editable draft,
  stable separator IDs, placement preview, explicit save. `IconPicker.qml` requests
  a cached catalog; active delegates load asynchronously.
- `RunningIndicator.qml`, `DecorativeImage.qml`, `Decoration.js`: state priority,
  optional custom decoration, alpha-preserving Canvas tint and bounded animations.
  `ThemeSurface.qml` gives controls readable theme colors, including placeholders.
- `I18n.qml`, `qml/locales/{en,uk}.json`, `localization.py`: shared extensible catalogs.
  Source errors stay raw; formatting at display time preserves live switching and
  opaque paths/user names. Native titles in both languages are accepted only for
  the verified shell PID during settings activation.
- `backend.py`: schema validation, atomic JSON writes, theme bridge, desktop entries,
  managed Hyprland integration. `config_migration.py` removes only retired fields;
  validation succeeds before backup/write. Migration is idempotent.
- `launching.py`: detached asynchronous launch, spool diagnostics, thread reaping.
  `WindowTracker.qml`/`WindowMatch.js`: conservative identity matching and native focus.
- `backup_archive.py`, `decorations.py`: portable assets, strict archive validation and
  rollback. Presets contain only appearance; page/shortcut data stays independent.
- `diagnostics.py`: bounded allowlisted reports; no arbitrary commands, environment
  or stderr in shared diagnostic exports. Raw local logs may contain command details.

Config/assets: XDG config `omarchy-sidebar/`. Logs: XDG state `omarchy-sidebar/`.
Runtime metadata/lock: XDG runtime `omarchy-sidebar/`. Installer only manages its own
marked includes, generated bindings and launcher. Carousel code lives on `experimental`.

API reference checked against installed Quickshell 0.3.2 and official
[FileView](https://quickshell.org/docs/v0.3.2/types/Quickshell.Io/FileView/) and
[PanelWindow](https://quickshell.org/docs/v0.3.1/types/Quickshell/PanelWindow/) documentation.
