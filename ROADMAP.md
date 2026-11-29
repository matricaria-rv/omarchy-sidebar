# Подальший розвиток після v0.4.0

## Обов’язкове ручне приймання

- Виконати V0_4_TESTING.md: чотири краї, system bar exclusive zones, compact lengths,
  блоки/неповний блок, редагування, запуск поза сервісом, помилки та нова палітра.
  Реальна сесія Hyprland для v0.4.0 ще не перевірена.

- Виконати V0_3_1_TESTING.md: Icon Picker, SplitView, placement/move/context delete,
  autoColor, live scale/scroll. Qt offscreen input перевірено автоматично.

- Виконати V0_3_TESTING.md: native/fallback dialogs, folder click/Enter, реальний
  файловий менеджер, локальні іконки після перенесення оригіналу, редактор перегородок.
- Виконати V0_2_TESTING.md у живій Omarchy-сесії: systemd mode, закриття термінала,
  idle hidden 10–15 хвилин, restart, duplicate start і наступний login.
- Перевірити Normal/zone=0, верхній край/hover, multi-monitor, scale і зміну bar height.
- Перевірити вигляд після зміни теми, повернення manual opacity/radius та legacy bindings.
- Якщо зупинка повториться, зіставити runtime.log, systemd journal і core; не вгадувати причину.

## Наступні версії

- Додаткові сторінки з явною міграцією JSON.
- Drag preview, undo/redo, доступність і зручність дуже великих сіток/малих екранів.
- File watch замість двосекундного theme/config poll.
- Краща підтримка складного GTK CSS за потреби реальних тем.
- Міжпроцесний lock для зовнішніх редакторів config, політика очищення backup.
- CI із headless Wayland compositor для справжніх geometry/focus/input tests.
- PKGBUILD після графічного приймання.

## Виконано

- v0.4.0: async launch/reaping, компактна черга помилок, native палітра, чотири краї,
  блокова проєкція/inverse, орієнтований редактор, авто-перегородки й режими довжини.
  Автоматичні/offscreen перевірки виконані; compositor-приймання відкрите.

- v0.3.1: Icon Picker, ліві властивості, placement/move preview, ID, видалення та autoColor.

- v0.3.0: folder, локальні/системні overrides іконок із копіями у конфігурації,
  незалежні separators та редактор властивостей. Автоматично перевірено; нові
  графічні сценарії очікують ручного приймання. Схема лишається version:1.
- Базову v0.1 користувач реально запустив, перевірив keys/settings/apps.
- v0.2.0: незалежний runtime, bounded backend recovery, permanent logs, native reserved
  areas, актуальні bar themes, legacy binding recognition, збереження конфігурації.
