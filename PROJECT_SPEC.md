# Специфікація Omarchy Sidebar v0.5.1

## Призначення і платформа

Незалежна системна утиліта швидкого запуску для Omarchy (Arch Linux, Hyprland,
Wayland). Інтерфейс — Quickshell + QML, виведення — Wayland Layer Shell,
нативний стан моніторів/робочих просторів — Quickshell.Hyprland.
Зберігання — JSON. Мінімальні залежності: Python 3.11+ зі стандартною бібліотекою,
GLib/GIO, Qt Quick Controls, Quickshell. Робота без root; привілеї потрібні лише
для встановлення відсутніх системних пакетів.
Перед зміною інтеграцій повторно перевіряти документацію та встановлені API.

## Панель

Панель на одному з чотирьох країв; типово праворуч на доступну висоту під зарезервованою системною панеллю. У звичайному стані її візуальна
частина повністю за межами вікна; для вводу залишається невидима смуга 2 px.
Наведення на будь-яку точку смуги за замовчуванням відкриває панель через 150 мс.
Відведення запускає приховування через 300 мс. Висування/приховування — 180 мс.
Панель розміщується в Overlay, не резервує місця й не змінює геометрію звичайних вікон.
Поза зоною панелі події мають проходити до вікон під нею.
Кольори адаптуються до активної теми Omarchy, іконки — оригінальні системні.

Окрема поверхня створюється для кожного монітора. Миша відкриває відповідний
монітор; комбінація клавіш — сфокусований монітор. Одночасно відкрито одну панель.
Робочі сценарії кількох моніторів потребують ручного підтвердження.

## Сітка

Початково 3 стовпчики, 12 рядків, іконки 48 px, відступ 12 px.
Кожна іконка зберігає `row` та `column`; координати починаються з нуля.
Порожні клітинки допустимі та невидимі поза редактором. Видалення не пересуває
сусідів. Показуються лише закріплені програми; початкова сторінка порожня.
Кількість рядків/стовпчиків, розмір іконок і відступ можна змінювати.
Зменшення меж лише приховує позамежні записи, не видаляє їх.
Для високої сітки є прокручування. Немає гарантії автоматичного масштабування
надмірно широкої сітки.
У v0.1 одна сторінка `main` у масиві `pages`; додаткові сторінки — майбутня міграція.

## Керування і фокус

| Дія | Початкова комбінація |
|---|---|
| Відкрити/закрити | Super+Alt+Z |
| Налаштування | Super+Alt+F10 |
| Вибір | Стрілки / WASD |
| Запуск | Enter / пробіл |
| Закрити | Esc |

Єдине відкриття: keyboardFocus=Exclusive незалежно від джерела. Мишка, обидві осі
wheel і клавіатура працюють одночасно; розділення input modes немає. Pointer exit
запускає hideDelay, handled key його скасовує. Launch/Esc/toggle закривають.
Порожні клітинки пропускаються.
Стрілки віддають перевагу тому самому рядку/стовпчику, далі найближчому в напрямку;
при відсутності кандидата вибір не змінюється. Циклічного переходу немає.
Перед інтеграцією потрібно перевірити фактичні прив’язки Hyprland. Конфлікти
відхиляються, чужі прив’язки не видаляються.

## Окреме графічне вікно налаштувань

### Програми

Автоматичний список із .desktop через DesktopEntries, пошук за назвою,
перетягування зі списку в довільну клітинку; подвійний клік як альтернативне додавання.
Перетягування між клітинками, обмін зайнятих позицій, видалення через ПКМ/кнопку.
Власні команди/скрипти з назвою та іконкою. Координати зберігаються.
Запуск .desktop делегований GIO для коректної семантики Desktop Entry.

### Зовнішній вигляд

Рядки 1–40, стовпчики 1–12, іконки 16–128 px, відступ 0–48 px,
непрозорість 0.1–1, заокруглення 0–64 px. Автоматична тема або ручні
кольори тла, тексту й акценту у форматі #rrggbb.

### Поведінка

Комбінації відкриття/налаштувань, ширина зони 1–24 px, початок і кінець зони
у відсотках довжини вибраного краю. Затримки відкриття/приховування 0–3000 мс,
анімація 0–2000 мс. Автозапуск і блокування при fullscreen на відповідному моніторі.
Збереження ручне; закриття вікна не застосовує незбережену чернетку.

## Встановлення та видалення

`install.sh` встановлює власні файли в користувацькі каталоги, створює запускник,
підключає окрему конфігурацію Hyprland. Підтримуються Omarchy Lua та старий .conf.
Не редагувати основні компоненти Omarchy або `/usr/share/omarchy`.
Користувацькі налаштування живуть у ~/.config/omarchy-sidebar або XDG_CONFIG_HOME.
Власний позначений блок не дублюється. Змінювані конфігурації резервуються.
При помилці reload/валідації інтеграція повертає попередні файли.
`uninstall.sh` видаляє тільки власні компоненти й блок, залишає конфігурацію/backup.
Повторні встановлення/видалення мають бути безпечними.

## Git і документація

Назва репозиторію `omarchy-sidebar`, приватність за замовчуванням private,
основна гілка main, .gitignore, початковий коміт. Секретів у Git не повинно бути.
Використати gh, якщо доступний; при відсутності авторизації/дозволів залишити
локальний репозиторій та точні команди публікації.
Обов’язкові українські README, PROJECT_SPEC, ARCHITECTURE, ROADMAP, CHANGELOG,
AGENTS. Ідентифікатори у коді та назви файлів англійською.

## Приймання

Перевірити синтаксис QML, запуск, JSON round trip, клавіатурну навігацію,
встановлення/видалення. Не вважати offscreen перевірку підтвердженням роботи
графічних сценаріїв у Hyprland. Точні результати — VALIDATION.md.
Передати користувачеві статус GitHub, структуру, функції, відомі проблеми,
команди та спосіб надання доступу ChatGPT у проєкті «прикольчики».

Матриця перевірки вимог без зміни цієї специфікації — [AUDIT.md](AUDIT.md).
Перший реальний запуск і ручне приймання — [FIRST_RUN.md](FIRST_RUN.md).

## Уточнення v0.2.0 (пріоритет над початковими вимогами v0.1)

- Фоновий start незалежний від термінала; systemd user service за доступного user bus,
  явний setsid fallback. Спільне блокування від дублів, stop/restart/logs/doctor/version.
- Постійні журнали з ротацією, кодами/сигналами виходу; Quickshell без нескінченних restart.
- Backend: три обмежені відновлення з backoff, тайм-аут відповіді, bounded queue,
  жодного автоматичного replay запусків або збережень. Hidden не зупиняє процеси.
- Враховувати Layer Shell reserved areas через Normal/zone=0, не стискати вікна
  і не задавати висоту верхньої панелі вручну. Перевірити multi-monitor/scale/динамічну висоту.
- Стиль верхньої панелі Omarchy/Waybar, живі кольори, alpha/border/radius, кольорові іконки.
  Нова followBarStyle зберігає старі ручні значення, а сітка/відступи/програми не скидаються.
- Повторне встановлення впізнає власні legacy/UWSM bindings, не зачіпає сторонні.
- Користувач підтвердив базовий запуск v0.1. Графічну готовність v0.2 не оголошувати
  до фактичного тесту. Причину старої самовільної зупинки не вважати встановленою.
- Реліз 0.2.0; формат користувацької конфігурації лишається JSON version:1.

## Уточнення після реального тесту клавіш (2026-11-27)

- Користувач обрав SUPER + ALT + Z для панелі та SUPER + ALT + F10 для налаштувань.
  Ця пара є типовою для нових встановлень. Перехід існуючої конфігурації — явними
  --toggle-key/--settings-key зі збереженням решти behavior/appearance/pages.
- Постійна Lua-реєстрація: hl.bind + hl.dsp.exec_cmd з description дії та dofile
  у користувацькому Hyprland. Старий формат o.bind підтримується для міграції.
- Старі власні декларації замінюються у керованому файлі. Чужі прив’язки не видаляються;
  тимчасова непрозора eval-прив’язка не визнається власною без доказів.
- Зміну розкладки через Alt+Shift зберегти: нова F10 не потребує зміни input.lua.

## v0.3.0: папки, власні іконки та декоративні перегородки

- Folder — клітинковий елемент із назвою/path/icon, графічним FolderDialog і ручним
  шляхом. Запуск мишкою/Enter через стандартний файловий менеджер; Unicode, пробіли
  та спеціальні символи не проходять через shell. Недоступна папка дає повідомлення.
- Для desktop/command/folder: системна іконка або локальний PNG/SVG/JPG/JPEG,
  графічний вибір, preview, reset до стандартної. При збереженні локальна копія
  переходить у конфігураційний icons/, переживає install/update/uninstall. Ліміт 10 MiB.
- Separator — незалежний декоративний запис у page.separators. Не займає ряд/клітинку,
  не пересуває іконки, не перехоплює кліки/фокус і не входить до навігації.
  Типові параметри: length=70%, thickness=1 px, opacity=0.4, колір активної палітри.
  Довжина, товщина, opacity, color, X offset та дробове положення між рядами редагуються.
  Підтримуються кілька ліній, окремий вибір, preview і видалення у налаштуваннях.
- Три вкладки лишаються; вкладка Програми отримує дві кнопки й контекстний редактор.
  Вільна sparse-сітка, drag/move/swap/remove, pinned apps та координати зберігаються.
- Адитивна міграція: JSON version:1; нові масиви/поля необов’язкові, старий файл
  не переписується при load. Keys Z/F10, theme/appearance/behavior та runtime/IPC
  recovery не змінюються через нові типи. Раніше виправлені binding/install тести лишаються.
- Релізна версія 0.3.0, автоматична перевірка й ручний сценарій обов’язкові.
  Не стверджувати про графічне приймання v0.3 без фактичного тесту в Hyprland.


## Уточнення v0.3.1

- Спільний Icon Picker: XDG/legacy roots, активна тема, Inherits/hicolor, категорії,
  пошук, дедуплікація, async/virtualized grid, preview, double click/Apply, файл/reset.
- Ліві Програми/Властивості у SplitView, права сітка на всю висоту, незалежний scroll.
- + Перегородка лише вмикає placement. Preview тільки між рядами, підтвердження ЛКМ,
  Esc/повторна кнопка скасовують без JSON. Властивості відкриваються після підтвердження.
- Стабільні ID, ширші edit hit zones, context menu/delete button, move з preview;
  стиль ліній і координати ярликів незмінні. Runtime лінії залишаються пасивними.
- autoColor окремо від color; ефективний accent теми спільний для всіх views,
  ручний колір переживає перемикання. Схема 1, старі дані зберігаються.
- Версія 0.3.1. Installer, Z/F10 та background runtime не змінюються заради редактора.
  Offscreen input tests не є живим Hyprland прийманням. Сценарій — V0_3_1_TESTING.md.

## Вимоги v0.4.0 (актуальні уточнення)

### Асинхронний запуск та діагностика

- Desktop Entry через GIO, папка через GIO URI, команда через /bin/sh -c.
  Папки не передаються shell; Unicode, пробіли, %, # та ? зберігаються буквально.
- Створення процесу повертає launchId одразу; тривале виконання не є timeout-помилкою.
  Backend продовжує обслуговувати load/save. Потоки-наглядачі забирають exit status,
  звільняють дочірні процеси та повідомляють підтверджені помилки запускників.
- Збережено UWSM/systemd user isolation і незалежність застосунків від Sidebar.
  Відсутні файли/дозволи, некоректна команда й ненульовий вихід не приховуються.
  PID, launchId, аргументи, exit status і stderr потрапляють у журнал.
- Компактний індикатор близько 20 px, приглушено-червоний, лише за активних помилок.
  Він розташований знизу вертикальної або справа горизонтальної панелі у власній
  смузі, не займає комірок і не змінює координат іконок при появі.
- Деталі при hover: темне вікно, accent рамка, заокруглення, перенос довгих шляхів,
  прокручування, перемикання між повідомленнями, автоматичне обмеження екраном.
  Вихід курсора ховає деталі, ПКМ/«Очистити» очищає лише активний список.
  До 50 унікальних повідомлень, повтори об’єднуються. Load не очищає список.
  Додаткові режими: повне повідомлення на відкритій панелі та лише журнал.

### Палітра й геометрія

- Реальні локальні файли shell/theme визначають native оформлення. Не припускати Waybar.
  Три кольори: background для фону; foreground для тексту/рамки; accent для hover,
  keyboard selection, auto separators і рамки помилок. Іконки не перефарбовувати.
- Наслідувати alpha/radius системної панелі, залишити ручні кольори та геометрію.
  Незалежна рамка: типово 1 px, налаштовується 0–8 px. Poll теми — 2 s.
- side: right (default), left, top, bottom. Анімація й activation strip з відповідного
  краю; Normal + exclusiveZone=0 враховує зарезервований системний простір, у тому
  числі зверху. Немає hardcoded висоти bar, додаткового резерву чи стискання вікон.
  Створюється поверхня на кожному екрані; fullscreen guard збережений.
- lengthMode: full (default), grid, custom; lengthPercent 1–100 (default70);
  alignment start/center/end (default center). Довжина обмежена доступним краєм,
  решта прокручується. activationFollowsPanel типово true; false дозволяє незалежну
  зону з edgeStart/edgeEnd на всьому доступному краї.

### Блоки та редагування

Для N стовпчиків основної сітки:

```text
blockIndex = floor(row/N)
horizontalRow = row % N
horizontalColumn = blockIndex*N + column
row = floor(horizontalColumn/N)*N + horizontalRow
column = horizontalColumn % N
```

- Блоки N×N не повертаються й не дзеркаляться. Порожні клітинки збережені,
  неповний останній блок доповнюється padding. Дані поза зменшеною сіткою зберігаються.
- Одна вертикальна конфігурація, горизонтальне представлення обчислюється.
  Редактор показує поточну орієнтацію, усі операції інвертує до канонічних координат.
  Стрілки відповідають екранним координатам і пропускають порожні клітинки.
- Власні перегородки всередині блоку горизонтальні, на точній межі блоків —
  вертикальні. Стабільний ID, колір, opacity, товщина, довжина та offset зберігаються.
  Placement/move preview не створює JSON до підтвердження; Esc скасовує.
- Автоматичні лінії між блоками вертикальні, неінтерактивні й відсутні в JSON.
  Межова власна лінія замінює відповідну автоматичну, без дублювання.
  Типово: enabled, 70% висоти блоку, 1 px, 40%, theme accent. Налаштування:
  autoSeparators, autoSeparatorLength (1–100), autoSeparatorThickness (1–16),
  autoSeparatorOpacity (0–1), autoSeparatorColor (порожній = theme accent).

### Сумісність та приймання

JSON version:1, адитивні defaults, backup перед записом міграції; сам load не
переписує файл. Зберегти pages/items/separators, managed icons, ручні параметри,
SUPER+ALT+Z / SUPER+ALT+F10 і будь-які інші вже вибрані клавіші. Hyprland integration,
installer transaction та systemd runtime не переписувати заради нового вигляду.
Обов’язкові автоматичні регресії запуску, черги, палітри, block/inverse, gaps,
перегородок, navigation, міграції й повторного встановлення. Реальне приймання
всіх чотирьох країв — окремо за V0_4_TESTING.md, без підміни його offscreen lint/tests.

## Вимоги v0.5.0 (мають пріоритет над історичними обмеженнями)

### Незалежна геометрія блоків

- blockSpacing: integer0–128 логічних px, default48, незалежний від spacing.
- Проміжок між блоками замінює звичайний gap лише на межі блоків у horizontal.
  Координати row/column/project/unproject не змінюються. Pixel geometry, extent,
  scroll, navigation reveal, hit testing і previews враховують blockSpacing.
- Автоматичні й користувацькі межові лінії — посередині проміжку; JSON не містить
  похідних автоматичних ліній. Обидва редактор/панель використовують GridLayout.js.

### Відкриті вікна та запуск

- Реактивні Hyprland.toplevels/activeToplevel, DesktopEntries.startupClass і ID;
  class/initialClass через lastIpcObject, appId через Wayland handle. Не зіставляти
  лише за title й не запускати частий зовнішній hyprctl poll.
- Автоматичний збіг приймається лише за однозначного власника identity token.
  Ручний windowClass (до 200 символів) є точним override для будь-якого ярлика.
  Фоновий процес без вікна не є відкритою програмою; враховуються всі workspaces/outputs.
- showRunning=true, runningLength=30 (1–100%), runningThickness=3 (1–8px),
  runningOpacity=1 (0–1), runningAutoColor=true, runningColor порожній/defaultaccent.
  Смужка з невеликим radius під іконкою не впливає на клітинки чи стан навігації.
- launchMode: always, focus, focus-shift(default). Shift+клік/Enter обходить focus
  лише у третьому режимі. За відсутності достовірного вікна — існуючий async launch.
  Не гарантувати додатковий екземпляр single-instance програм.
- Вибір вікна: локальна MRU історія, native focusHistoryID, далі адреса. Lua/legacy
  focus dispatch за точною адресою; підтвердження через activeToplevel, без replay
  чи автоматичного дублювання програми при невдалому focus.

### Декоративний текст у separator

- Та сама модель page.separators/stable IDs, optional displayMode line(default),
  lineText, text. Старі лінії не перетворювати примусово.
- Optional text (до 256), fontSize6–48(default14), bold=true, textAlign
  left/center/right, textGap0–48(default6), textColorRole accent(default)/foreground/custom,
  textColor, textOpacity0–1(default1). color/autoColor/opacity/length/thickness/offset
  лінії лишаються незалежними. Типовий автоматичний колір обох — accent.
- Текст входить у placement/move preview, але preview ніколи не є JSON.
  Збережено confirm/cancel/select/delete та механізм міжрядкових gap zones.
- Усередині блоку текст горизонтальний, на вертикальній межі також не повертається.
  Розмір обмежується вільним gap, довгі назви скорочуються з tooltip. За нульового
  доступного місця текст не малюється поверх іконок. Legacy дробові лінії збережені;
  текст у дробовій позиції всередині ряду приховується до достатнього проміжку.
- Runtime: жодних кліків/keyboard focus, тільки пасивний hover для повного тексту.
  У placement preview hover вимкнений, щоб не витісняти gap MouseArea.

### Сторінки

- 1–24 незалежних pages зі stable unique id, name, items, separators. Одна сторінка
  є стандартом, розміри/стиль/поведінка спільні. Старий main мігрує в пам’яті.
- Налаштування: створення/rename/duplicate/reorder/delete(confirm), не видаляти
  останню; move/copy вибраного item або separator на іншу сторінку. За конфлікту
  клітинок — вільна комірка або відмова без втрати джерела.
- PageUp/PageDown, Shift+wheel і compact clickable indicators; normal wheel — scroll.
  Для однієї сторінки немає додаткового резерву чи видимих перемикачів.
- rememberPage=true і startPageId=main(default); local session.json лише для ID.
  Якщо rememberPage=false, початкова сторінка відновлюється при mouse/keyboard open.
  Keyboard selection запам’ятовується за canonical cell, invalid/empty pages мають
  коректний selection=-1 або першу доступну іконку. Не створювати неактивні grids.

### Переносні копії

- ZIP formatVersion1: config.json, metadata.json (appVersion/createdAt UTC), icons/.
  Експортується лише збережена конфігурація з усіма pages/assets/preferences/keys.
  Без environment/system credentials/raw logs. Власні команди зберігаються точно;
  їх експорт потребує окремої згоди через можливі секрети, вписані користувачем.
- GUI FileDialogs, preview metadata/counts і commands warning до import confirmation;
  dirty draft warning. Import не виконує команди/скрипти чи Desktop Entry з архіву.
- Валідація schema, fingerprint, file paths, CRC, hashes, signatures та обмежень.
  Лише Store/Deflate; raw archive≤64 MiB, expanded≤128 MiB, members≤512,
  config≤2MiB, metadata≤64KiB, icon≤10MiB.
- Відхиляти traversal/absolute paths, duplicates, symlinks/special files/encryption,
  unsupported members/compression, зовнішні ресурси/script/DTD у SVG.
- Перед зміною — backup поточного JSON, stage immutable icons, config save через
  existing integration transaction. Помилка відновлює попередній JSON і прибирає
  тільки нові assets; старі іконки не видаляються. Некоректний архів не змінює config.
- Відсутні desktop/folder ярлики не видаляти; показувати unavailable marker.
  Imported key conflicts/недоступна перевірка зберігають чинні keys/autostart із notice.

### Діагностика й приймання

- Четверта вкладка: versions, main/backend/service, uptime, restarts, integration,
  keys, theme source/background/accent/foreground, active error count.
- Read-on-demand bounded logs, level filter, refresh, copy report, save sanitized log.
  Не включати довільні commands/stderr/environment/credentials у GUI report/export.
- Штучна звичайна/довга помилка через існуючий ErrorStore, accumulate/clear без
  аварії чи config mutation. Runtime restart лише після підтвердження/dirty warning,
  через чинний flock/runtime, helper поза основним service cgroup.
- Зберегти v0.4 async launches, four edges, block mapping, lengths, focus modes,
  hover/key highlights, icons/folders, systemd/IPC/reinstall і SUPER+ALT+Z/F10.
- Нових важких залежностей немає. On-demand diagnostics, native events, cached
  catalog/identities/folder availability, лише активна grid. Тривалу стабільність
  не вважати доведеною короткими smoke tests; окремий V0_5_TESTING.md обов’язковий.
- Не додавати pin-open, folder preview, taskbar replacement чи сторонні widgets.


## Уточнення v0.5.1

Вісім patch-вимог мають пріоритет над описом v0.5.0: background running highlight
з трьома відмінними станами; видимий текст у додаткових visual gaps; line length
до100% блоку; vertical і horizontal blockSpacing/auto boundaries; numeric wheel
без parent scrolling; horizontal X/Y mouse/touchpad scrolling із Shift pages;
повторний F10 через reusable window/native Lua focus; independent borderVisible.
Canonical cells/position, legacy indicator values, keys, pages/assets й async runtime
не змінюються міграцією. Optional borderColor — порожній/hex, borderVisible — bool.
Докладний сценарій приймання: V0_5_1_TESTING.md.


## Повторний запуск — 2026-12-07

Shift+клік/Shift+Return/Shift+Enter обходить native activation у всіх режимах.
Для звичайного натискання існуючі launch modes збережені. Optional item.repeatCommand
(str≤8192, без NUL) задає shell-команду лише для Shift; empty/absent — normal launcher.
UI поле доступне для desktop/command/folder. Підтримати save/copy/pages/ZIP, consent
для export/import warnings, не запускати при import. Source kind/desktopId/icon/
windowClass/cell та running indicators не змінюються. Нове вікно залежить від
підтримки програми та її explicit flags (приклад Chrome: --new-window).

## Додаткові вимоги керування та каруселей — 2026-12-19

- Shift+ЛКМ фіксується на press; arrows/WASD та Enter/Space еквівалентні.
- Wheel X/Y/trackpad, без подвійної обробки diagonal; Shift — сторінки.
- displayMode grid/linear/circular, спільна canonical конфігурація. Linear icon/row
  centering; circular center300°/edge180°, selected hero/name. Finite/loop, radius,
  iconSize/spacing/duration/background. Без втрати holes/headers/separators/groups.
- Налаштування розділені на8 пунктів лівої навігації з єдиними формами й чернеткою.
- Нові appearance-поля необов’язкові; JSON version1, grid default. Backup при save,
  чинні keys/runtime/installer/async launch зберігаються.
- Чесно розділяти Qt offscreen/pure geometry та live Layer Shell/input приймання.

## Коригуюче оновлення — 2026-12-19

- Один lifecycle hidden/open, одночасні input devices у всіх представленнях.
- Круглий фон disc/ring, transparent exterior і native ellipse/ring input region.
  Кардинальні дуги180°, center300°. Радіальні separator разом із групами, upright
  text, optional rotating app icons (defaultfalse).
- Optional appearance.decorations та per-item overrides: hover/selection/running/
  center SVG/PNG, scale/opacity/offset/rotation/colorMode/spin/spinSpeed. Незмінний
  customIcon; locally enabled override > global, absent inherits, empty is standard.
- Assets зберігаються у ROOT/icons і portable ZIP; validation/path bounds/rollback,
  backup/save та reinstall зберігають data/keys/coordinates. Hidden spin stopped.

## Доопрацювання локальної версії — 2026-12-19

- Усі4 decoration states видимі й незалежні; aspect fit/center, явний original/accent
  toggle зі збереженням alpha. Іконку програми не замінювати.
- Focus/WASD у всіх режимах; linear row navigation/wheel за фактичною орієнтацією.
- Optional1–6 concentric lanes: синхронні angular blocks, sparse/padded slots,
  separator flush і збереження canonical coordinates. Edge center точно на межі
  доступної області; незалежний hero offset. Optional fixed boundaries, rotating groups.
- Сім секцій: Carousel об’єднано з Appearance; єдиний selector і mode-conditional fields.
  Shared поля не дублювати; independent modeStyles з legacy fallback.
- Optional stylePresets: stable id/name/appearance, CRUD, snapshot тільки оформлення,
  не pages/behavior/pinned entries. Bounds32, validation, backup й переносні assets.

## Прямокутні кругові блоки та спільні розміри — 2026-12-20

- circularRows>1 означає прямокутники canonical columns×circularRows, а не променеві
  lanes. Порожні комірки/внутрішні перегородки збережені; padding лише UI. Transform
  задається Loader блока, іконки незалежно компенсують його rotation за перемикачем.
- iconSize, cellSize (0 auto, min icon), spacing, blockSpacing спільні для всіх views.
  Старі carouselIconSize/Spacing поля лишаються в JSON для сумісності, без precedence.
- circularOuterDiameter:0 auto або64–4096; circularInnerDiameter:-1 auto або0–4095;
  explicit inner<outer. circularRadialPosition:0–100%, circularAngularOffset:±360°.
- Geometry/frame/hit mask використовують один BlockCarousel.geometry. Фон і radial
  position незалежні; маска охоплює також блоки поза фоном. Viewport clamping не
  переписує requested config і не стирає items. Icon size не зменшується автоматично.
- Шаблони appearance зберігають усі параметри; програми/pages/keys не змінюються.
