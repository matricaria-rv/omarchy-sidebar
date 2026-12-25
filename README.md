# Omarchy Sidebar 1.0.0

[Українською](README.uk.md) · [MIT](LICENSE) · [Validation](VALIDATION.md)

A lightweight, configurable application launcher for Omarchy, built with
Quickshell/QML and a Python backend. The stable `main` branch uses a free grid;
carousel development is preserved on [`experimental`](https://github.com/matricaria-rv/omarchy-sidebar/tree/experimental).

## Features

- Any screen edge, smooth reveal, fullscreen protection and three panel length modes.
- Sparse grid, pages, groups, line/text separators and independent block spacing.
- Applications, folders, custom commands, system icon picker and imported icons.
- Open-window highlighting and activation; optional command for opening another window.
- Live Omarchy colors, borders, appearance presets and global/per-shortcut PNG/SVG decorations.
- Mouse, both wheel axes, WASD, arrows, Enter and Space work together.
- English/Ukrainian UI, system locale detection and live language switching.
- Portable ZIP backups, diagnostics, persistent logs and background service with duplicate protection.

![Settings and grid editor](docs/images/settings-en.png)

Actual Wayland captures of an isolated sample configuration, not a user's desktop:
[panel](docs/images/panel.png) · [Ukrainian settings](docs/images/settings-uk.png).

## Requirements

Omarchy / Arch Linux, Hyprland on Wayland, Quickshell **0.3.x**, Python **3.11+**,
GLib/GIO, Qt Quick Controls/Dialogs and Qt SVG. A user systemd session is recommended;
no root privileges are needed to run Sidebar. Node.js and QtTest are for development only.

## Install and update

```bash
git clone https://github.com/matricaria-rv/omarchy-sidebar.git
cd omarchy-sidebar
./install.sh --install-deps
~/.local/bin/omarchy-sidebar start
```

The installer adds managed user Hyprland bindings/autostart, backs up changed files,
and rejects conflicting shortcuts. It preserves existing configuration and icons.
For a trial without Hyprland integration, use `./install.sh --no-integrate`.

```bash
cd ~/omarchy-sidebar
omarchy-sidebar stop
git pull --ff-only origin main
./install.sh
omarchy-sidebar start
```

Experimental configurations migrate automatically to the grid. Programs, coordinates,
pages, presets, decorations and saved shortcuts remain; retired carousel settings are
removed after backing up the JSON. Keep the backup if returning to `experimental`.
Configuration: `~/.config/omarchy-sidebar/` (or `$XDG_CONFIG_HOME/omarchy-sidebar/`).

```bash
./uninstall.sh
# Without a running compositor: ./uninstall.sh --offline
```

Uninstallation retains configuration, icons, logs and backups.

## Controls and settings

| Action | Default |
|---|---|
| Open / close | Super+Alt+Z; hover the activation edge |
| Settings | Super+Alt+F10; `omarchy-sidebar settings` |
| Select / launch | Arrows or WASD / Enter, Space or left click |
| Request another window | Shift+left click or Shift+Enter/Space |
| Change page | Page Up/Down, Shift+wheel or page indicators |
| Scroll / close | Either wheel axis / Esc |

Ordinary activation focuses an existing matching window by default. Shift bypasses
activation; set a shortcut's optional repeat command, e.g.
`google-chrome-stable --new-window`, when its launcher needs an explicit flag.
The application ultimately decides whether another window is supported.

Settings cover pages, drag-and-drop cells, groups/separators, appearance/presets,
controls, import/export and diagnostics. Language changes immediately; **Save** makes
it persistent. Cancelled edits do not change saved configuration.

```bash
omarchy-sidebar status
omarchy-sidebar doctor
omarchy-sidebar logs --follow
omarchy-sidebar restart
```

See [VALIDATION.md](VALIDATION.md) for tested scenarios and remaining acceptance checks.
The project may grow in the future; experimental features remain separate from stable releases.
