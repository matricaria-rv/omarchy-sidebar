# Omarchy Sidebar 1.0.0 — stable scope

Independent Quickshell/QML launcher for Omarchy, Hyprland and Wayland, with a
Python standard-library backend. Stable presentation is a sparse grid;
`experimental` preserves carousel research. No taskbar replacement or unrelated widgets.

- Four edges; Layer Shell Overlay, Normal exclusion and zero exclusive zone.
  Respect compositor-reserved panels, scaling and monitor changes. Full/grid/custom
  length, alignment, edge activation, animation and fullscreen protection.
- Canonical vertical row/column coordinates; horizontal edges project square blocks
  without rotating icons, compacting holes or altering saved coordinates. Icon/cell
  sizes, cell spacing and block spacing are independent. Scroll overflow.
- Applications, folders and commands; system/custom icons; optional repeat command
  and exact window-class override. Launch asynchronously, reap children, report real
  failures and do not replay launches. Native window models drive running states.
- Simultaneous mouse, two wheel axes, arrows/WASD, Enter/Space and Shift launch.
  Page Up/Down and Shift+wheel change pages; Esc closes. Defaults remain
  Super+Alt+Z and Super+Alt+F10; existing saved bindings take precedence.
- Pages have stable IDs, independent pins and separators. Last page cannot be deleted.
  Groups use decorative line/text separators; previews do not mutate JSON.
  Derived block boundaries never occupy cells or intercept clicks/focus.
- Effective background/foreground/accent palette; live theme refresh, manual colors,
  optional border, named appearance-only presets and per-shortcut SVG/PNG decoration.
  Images retain alpha/aspect, support tint/transforms/spin; hidden animation stops.
- Settings: general, applications/cells, groups/separators, appearance, controls,
  import/export, diagnostics. English/Ukrainian catalogs, automatic locale selection,
  immediate switching, persistence on Save. User-authored names are never translated.
- JSON schema stays version 1. Legacy experimental keys are retired only after a
  backup; preserve all canonical data, assets, pages, presets and working shortcuts.
- ZIP validation precedes writes; safe limits/paths/types/hash/schema, no execution,
  command consent, transactional rollback and current keys on shortcut conflicts.
- User service/detached fallback, single managed instance, finite backend recovery,
  persistent logs, restart/status/doctor and bounded sanitized diagnostics.
- Installation is staged, repeatable and reversible, without replacing foreign
  bindings or files. Runtime requires no root. Uninstall preserves user data.

Acceptance evidence and remaining manual checks: [VALIDATION.md](VALIDATION.md).
Historical specifications remain in Git and on `experimental`.
