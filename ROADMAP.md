# Стан і подальший розвиток після v0.5.1

## Приймання релізу

Користувач підтвердив основну роботу v0.4.0: панель, чотири краї та блоки.
Новий механізм помилок потребує окремої реальної перевірки. v0.5.0 реалізує
поточний функціональний обсяг; її живе приймання ще не проведено агентом.

- Виконати V0_5_TESTING.md: blockSpacing, indicators/matching/focus/Shift, text
  separators, page state, ZIP/rollback/keys, diagnostics/test errors/restart.
- Перевірити all four edges, monitor scale/reserved areas/length modes й ті самі
  Z/F10, service/reinstall, native dialogs і Icon Picker. Зберегти v0.4 regression.
- Перевірити hidden idle щонайменше30–60 хвилин та повсякденну роботу кілька днів,
  без дублів/накопичення процесів; короткі smoke tests не є доказом довгого uptime.
- Помилки/краї/фокус у живому Hyprland фіксувати з версіями та очищеним звітом.

## Можливий подальший розвиток після приймання

Не входить до реалізованого v0.5.0:

- CI з headless Wayland compositor для справжніх masks/focus/geometry scenarios.
- File watch замість існуючого2s theme/config poll.
- Durable recovery для перерваної power failure import transaction та спільний
  lock для зовнішніх config editors; політика очищення старих backups/assets.
- За потреби підтверджених реальних випадків — складніший theme CSS/matching.
- Доступність, дуже великі сітки/малі екрани й пакування PKGBUILD після приймання.

Немає плану перетворювати Sidebar на taskbar replacement чи набір системних widgets.

## Реалізовано

- v0.5.0: незалежні міжблокові проміжки, native window indicators/focus modes,
  текстові separator, optional pages, portable ZIP, diagnostics/безпечні test errors.
  Кешування catalog/identity/folder status і regression tests. Потребує live приймання.
- v0.4.0: async launch, compact errors, native palette, four edges/block projection,
  auto separators і full/grid/custom lengths. Основне приймання користувачем підтверджено.
- v0.3.1: Icon Picker, ліві властивості, gap preview/stable IDs/delete/autoColor.
- v0.3.0: folders, managed icons, незалежні separator, schema1 additive migration.
- v0.2.0: systemd/fallback runtime, bounded recovery, logs, Normal/zone0 і Lua integration.
- v0.1: sparse grid, mouse/keyboard modes, installed apps, commands/settings.


## Patch v0.5.1

Виконано вісім запитаних виправлень. Автоматичне/offscreen приймання — VALIDATION.md;
живі колеса/trackpad, F10 на інших workspaces, typography/scale та рамка —
V0_5_1_TESTING.md. Основні напрями roadmap не розширені.
