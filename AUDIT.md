# Аудит перед першим тестуванням в Omarchy

> Історичний документ v0.1. Актуальні команди й приймання v0.2.0 — README.md та V0_2_TESTING.md.


Дата: 2026-11-26. Перевірено весь відстежуваний код і вимоги PROJECT_SPEC.md.
«Реалізовано» нижче означає наявність коду; «автоматично перевірено» не означає
підтвердження поведінки у справжньому Wayland-композиторі.

## Виправлено

1. Таймер приховування іншого монітора міг закрити поточну панель. Таймер тепер
   перевіряє власника, а наведення не змінює клавіатурний режим на мишачий.
2. Початкова зміна ширини могла анімувати приховану панель. Анімація тепер керує
   часткою відкриття, а прихована геометрія залишається за правою межею.
3. Перед завантаженням JSON, після завершення backend та при fullscreen панель
   більше не відкривається. Видалення активного монітора очищує режим.
4. Оброблено завершення Python, його stderr і обмежено чергу періодичних load-запитів.
5. Кожне збереження спричиняло reload Hyprland. Тепер інтеграція оновлюється лише
   при зміні комбінацій чи автозапуску. Ідентичні файли не створюють зайвих backup.
6. Помилка запису JSON могла залишити нові прив’язки зі старим JSON. Тепер JSON,
   згенеровані файли та installed marker входять до однієї операції з відновленням
   файлів при помилці. Резервні копії залишаються для ручного відновлення.
7. Прив’язки «SUPER + SHIFT» і «SHIFT + SUPER» вважалися різними. Модифікатори
   нормалізуються, повторення й еквівалентні комбінації відхиляються.
8. Перевірка конфліктів помилково визнавала своїм будь-який arg із omarchy-sidebar.
   Виняток тепер лише для точного запускника, dispatcher=exec і відомих команд.
9. Некоректні вкладені типи JSON могли пройти перевірку/дати неясний traceback.
   Додано перевірки структури сторінки, items, іконок, назв, версії та кольорів теми.
10. Інсталятор міг замінити чужий зламаний symlink. Додано захист symlink запускника
    та каталогів, preflight перед копіюванням, сумісні прапорці, перевірку версій.
11. Відновлення файлів змінювало права й могло зачепити незмінений symlink після
    відмови. Відновлюються лише змінені файли з початковими правами; symlink не замінюється.
12. Додано відмову при пошкоджених маркерах інтеграції та чужому файлі за шляхом
    generated config. Видалення не потребує читання потенційно зламаного JSON.
13. У налаштуваннях повторне відкриття більше не відкидає чернетку; вихід за межі
    сітки відхиляється, вибір коригується після зміни її розмірів, стан drag очищується.
    Повторний виклик налаштувань також викликає close панелі, зберігаючи чернетку.
14. Навігація починає з верхньої лівої зайнятої клітинки; застарілий або прихований
    індекс не використовується як початкова позиція.
15. Незмінний JSON при періодичному load більше не перебудовує делегати іконок
    кожні дві секунди. Hotplug обробляється за screensChanged із перевіркою null screen.
16. Додано горизонтальне прокручування широкої сітки й обмеження початкового вікна
    налаштувань розміром екрана. Реальна зручність малого екрана потребує ручного тесту.

## Матриця відповідності PROJECT_SPEC.md

| Вимога | Реалізація / автоматичні докази | Залишилося вручну |
|---|---|---|
| Quickshell/QML, Layer Shell, Hyprland | Імпорти й API звірені з локальними qmltypes та офіційною документацією 0.3 | Повний запуск на Wayland |
| Правий край, вся висота, Overlay, відсутність reserved space | Sidebar anchors + Overlay + ExclusionMode.Ignore | Геометрія звичайних вікон і накладання |
| Прихований стан, смуга 2 px, весь край | Reveal=0 + clickthrough mask, початкові edgeStart=0/edgeEnd=100 | Hover на верхньому/центральному/нижньому сегментах, pass-through |
| Затримки 150/300, анімація 180 | Типові значення, діапазони валідатора, QML timers/Behavior | Фактичні відчуття й плавність |
| Mouse без фокусу; keyboard тримає фокус | None/Exclusive, fullscreen guard, захист таймерів моніторів | Передача/повернення фокусу, hotkeys |
| 3×12, 48 px, 12 px, порожні позиції | JSON defaults, координати, round trip і тести hidden cells | Відповідність видимого розміру та scale |
| Видалення без ущільнення, одна сторінка | Sparse items, validate main, smoke put/move/swap/remove | Видимі позиції після перезапуску |
| Стрілки, Enter, Esc | 12 перевірок next; обробники клавіш у QML | Справжні події та прокручування |
| Список .desktop, пошук, системні іконки | DesktopEntries, назви/пошук, iconPath; offscreen список створюється | Назви, іконки активної теми, Terminal/Flatpak/D-Bus |
| Drag/Drop і власні команди | Drag/Drop handlers; smoke операцій із клітинками; реальний GIO probe | Фізичне перетягування, запуск потрібних програм/скриптів |
| Три вкладки, ручне збереження/чернетка | Settings smoke, JSON Lines subprocess, QML↔Python smoke | Поля форм, зручність малого екрана, повідомлення «Збережено» |
| Розміри, alpha, radius, ручні кольори | Поля, валідація та відображення у QML | Вигляд і fractional scale |
| Автоматична тема Omarchy | TOML bridge, 2-секундний refresh, тест fallback кольорів | Зміна реальної теми |
| Поведінка: комбінації/зона/затримки/автозапуск/fullscreen | Усі поля; нормалізація, conflict tests, generated config | Keycode-прив’язки, fullscreen, наступний login |
| JSON в ~/.config/omarchy-sidebar | XDG fallback, валідація, atomic save, backup, transaction tests | Persistence після завершення справжнього процесу |
| Незалежність, install/uninstall, backups, idempotence | Ізольовані тести обох форматів і повного shell-циклу з fake hyprctl | Перезавантаження реального Hyprland й configerrors |
| Робота без root, мінімальні залежності | Root guard в install/uninstall, Python stdlib + GIO; перевірка версій | Залежності на іншій системі, sudo pacman за потреби |
| Приватний GitHub, main, документація | Origin налаштований; публікація й доступ підтверджені користувачем; усі потрібні файли є | Push нових комітів, якщо мережа агента недоступна |
| Чесна перевірка й передавання контексту | VALIDATION, FIRST_RUN, цей аудит, AGENTS | Заповнити ручний звіт після тесту |

## Межі першого тесту

Утиліта підготовлена для контрольованого ручного тестування; готовність до щоденного
використання ще не підтверджена. Найважливіші неперевірені частини — захоплення фокусу,
pointer input mask, справжній Drag/Drop, декілька моніторів, scale й fullscreen.
Keycode-based прив’язки не зіставляються з keysyms автоматично; їх потрібно перевірити
окремо. Symlink головного конфіга Hyprland не підтримується для автоматичної інтеграції:
використайте --no-integrate і власне підключення лише після ручного перегляду.

Офіційні джерела повторної перевірки:
[QsWindow.mask](https://quickshell.org/docs/v0.3.0/types/Quickshell/QsWindow/),
[WlrKeyboardFocus](https://quickshell.org/docs/v0.3.0/types/Quickshell.Wayland/WlrKeyboardFocus/),
[Process](https://quickshell.org/docs/v0.3.0/types/Quickshell.Io/Process/),
[Qt Drag](https://doc.qt.io/qt-6/qml-qtquick-drag.html),
[Hyprland Binds](https://wiki.hypr.land/configuring/core/binds/),
[GIO AppInfo](https://docs.gtk.org/gio/iface.AppInfo.html).
Lua o.bind/o.launch_on_start також звірені з /usr/share/omarchy/default/hypr/helpers.lua.

## Уточнення після реального запуску — 2026-11-27

Користувач виявив qrc:/qs-blackhole у production-шляху Python та конфлікт Super+Z.
Попередній тест backend не охоплював production-шлях поза QML root, отже не міг
підтвердити цю частину матриці. BackendProcess.qml і новий smoke усувають цю прогалину.
Транзакцію розширено на встановлений код і запускник, додано явний вибір комбінацій
без перепризначення чужих. Підсумок 39 Python-тестів і конкретні межі перевірки —
VALIDATION.md; команди та стан Qt AppId — RETEST.md. Функціонал і дизайн панелі не змінені.


## Фінальний аудит v0.5.0 — 2026-11-29

| Область | Реалізація / автоматичний доказ | Що лишається вручну |
| --- | --- | --- |
| blockSpacing | shared pixel/extent/gaps, 12 870 geometry cases, input scroll/drop | чотири краї/scale/lengths у compositor |
| Open windows | native reactive model, cached identities, exact/manual/ambiguity/MRU policy, fake-manager activation | справжні Wayland/XWayland, special workspace/focus/Shift |
| Text separators | той самий separator, independent color/opacity, bounds/elide/preview | читабельність/tooltip при реальних DPI/gaps |
| Pages | independent pages/stable IDs, CRUD/transfer, cell selection restore, real key/wheel input | runtime page buttons і focus на layer surfaces |
| Portable copies | bounds/paths/hashes/CRC/SVG/consent/stage/rollback, missing resources retained | native dialogs, друга машина, реальні key conflicts |
| Diagnostics | on-demand bounded sanitized report/log, actual test-error clicks | clipboard, live service versions, restart timer |
| Compatibility | schema1 additive backup, all pages/assets prepare, repeated temp-HOME install | реальне update/login з чинними Z/F10 |
| Runtime | async long launch, 150-request burst, child reaping, bounded recovery/hidden smoke | long idle та кілька днів використання |

Сторонні системні файли, встановлена копія й користувацькі pins не змінювалися.
Встановлювач/ownership/ключі не переписані; вузька зміна runtime — незалежне
планування підтвердженого restart. Нових runtime dependencies немає.
Виправлені в процесі regression tests: hover preview conflict, configChanged/old
page index, hidden Dialog wrap loop, довгий Settings error footer і false-positive
integration status. Точні фінальні результати — VALIDATION.md.

Обсяг v0.5 реалізований; це не гарантія багатоденної стабільності чи декларація
про проведене живе графічне приймання. V0_5_TESTING.md є сценарієм такого приймання.


## Patch v0.5.1 — 2026-12-01

Виконано вісім виправлень, наведені в CHANGELOG/PROJECT_SPEC. Причину F10 підтвердив
реальний журнал: невідповідність Lua/legacy dispatcher. Автоматичне й offscreen
приймання пройшло; synthetic PNG підтвердив видимість тексту, canonical JSON dry-run
не втратив даних. WM-close/physical F10/реальний trackpad/scale залишаються вручну.
