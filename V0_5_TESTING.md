# Реальне приймання Omarchy Sidebar v0.5.0

Користувач підтвердив основну роботу v0.4, чотири краї та блокову сітку. Error UI
ще не пройшов окреме приймання. Агент перевіряв v0.5 автоматично й Qt offscreen;
справжній Hyprland/focus/scaling/native dialogs у цій сесії недоступні.
Виконуйте наведене в активній Omarchy-сесії без sudo.

## Оновлення та збереження

```bash
cd ~/omarchy-sidebar
~/.local/bin/omarchy-sidebar stop
./install.sh --install-deps
~/.local/bin/omarchy-sidebar start
~/.local/bin/omarchy-sidebar version
~/.local/bin/omarchy-sidebar status
~/.local/bin/omarchy-sidebar doctor
```

Очікується0.5.0, одна інстанція, service mode, чинні Z/F10. Перевірте всі старі
pins, папки/скрипти/custom icons/separators, координати та manual colors. Новий
blockSpacing не повинен змінити spacing. Schema лишається1, backup перед записом:
`~/.config/omarchy-sidebar/config.json.bak.*` (або ваш XDG_CONFIG_HOME).

Повторіть stop/install/start без overrides/--no-integrate. Не повинно бути власного
Lua conflict, дубльованих bindings чи втрат даних. Не обходьте справжній сторонній
конфлікт через unbind. Перевірте Z/F10 після наступного входу в систему.

## Геометрія та регресія v0.4

Для right/left/top/bottom повторіть V0_4_TESTING.md: direction/activation strip,
mouse/keyboard focus/Esc, Normal/zone0/reserved system bar, full/grid/custom lengths,
alignment, fullscreen guard, monitors/scale і збільшення висоти bar.

На top/bottom встановіть blockSpacing0/48/128 при незмінному spacing12 або вашому
значенні. Перевірте фактичний проміжок у runtime та editor, середину межових ліній,
розрахунок grid length, горизонтальний wheel/trackpad і scroll reveal при стрілках.
Для3×10/3×12 перевірте padding останнього блоку, drop у наступному блоці, move/swap
і повернення до vertical без змін canonical row/column. Зменшення сітки лише ховає
позамежні pins, збільшення повертає їх. Hover/key highlights і кольорові іконки збережені.

## Вікна та launch policy

1. Відкрийте дві віконні програми з pinned .desktop. Indicator повинен з’явитися
   лише коли є mapped window. Фоновий процес без вікна не дає indicator.
2. Два вікна однієї програми розташуйте на різних workspaces/monitors, сфокусуйте
   їх по черзі. З Sidebar активується останнє використане; workspace змінюється
   штатним focus dispatch. Закрийте обидва — смужка зникає без poll delay у2s.
3. Спробуйте Wayland і XWayland програми. Дивіться точні class/initialClass/appId
   локально через `hyprctl -j clients`, за потреби задайте windowClass у властивостях.
   Не публікуйте сирий clients dump із персональними заголовками.
4. Перевірте ambiguous StartupWMClass (наприклад профілі одного браузера): без
   достовірного зіставлення смужки немає. Явний клас — override користувача;
   він може відповідати всім вікнам цього класу, не лише певному профілю.
5. Перевірте всі три режими launch mouse/Enter: always; focus навіть із Shift;
   focus-shift із повторним launch через Shift+клік/Shift+Enter. Якщо програма
   single-instance, нове вікно/процес не гарантується самою Sidebar.
6. Змініть indicator length/thickness/opacity, auto/manual color, вимкніть його.
   Координати іконок і панель не зсуваються при відкритті/закритті вікон. Перевірте
   особливо останній ряд, усі чотири краї, spacing0 та3px thickness.
7. Під час activation закрийте відповідне вікно: має бути зрозуміла помилка,
   без автоматичного повторного запуску. При непідтвердженому focus перевірте logs.
8. Повторіть QDiskInfo/іншу колишню timeout-програму й тимчасову команду `sleep 12`.
   Backend/налаштування не блокуються, тривалість сама не є помилкою. Зупинка
   Sidebar не завершує GUI apps, запущені через GIO/UWSM/systemd.

## Текстові перегородки

- Створіть separator стандартним +/hover gap/confirm; Esc не змінює JSON.
  Перетворіть існуючу на lineText, введіть «ПРОЄКТИ», змініть font/bold/alignment,
  text gap, line/text colors й opacity незалежно. Перевірте line/text-only варіанти.
- Створіть лінії всередині блоку й на position=N. На horizontal межі текст
  горизонтальний, не накладається на icons; довга назва elide + повний tooltip.
  При gap0 малювання тексту може бути приховане, пасивний hover/властивості
  зберігають повний текст. Збільште gap для читабельного заголовка.
- Розміри іконок/spacing/blockSpacing міняйте з preview/move. Не повинно бути
  зникнення gap hover при появі preview. Runtime separator не перехоплює кліки
  чи keyboard focus. Move/delete/ПКМ меню і manual color reset працюють.
- Save/restart/reload зберігають IDs/text/style/позицію; theme change змінює
  auto accent/foreground ролі, але не ваші manual colors. Автолінії без тексту,
  не дублюють власну межову separator.

## Сторінки та вибір

1. Із початковою однією сторінкою runtime не має page controls чи додаткового місця.
2. У Сторінки… створіть дві, перейменуйте, дублюйте, переставте ↑/↓, виберіть initial.
   Власні папки/commands/icons/text separators і canonical positions незалежні.
3. Move/copy елемент і separator на іншу сторінку. При зайнятій координаті —
   перша вільна клітинка; при повній цільовій сітці source не видаляється.
4. PageUp/Down, Shift+wheel та click page numbers перемикають сторінки в усіх
   положеннях. Звичайне колесо scroll-ить. Page кнопки не крадуть keyboard focus:
   після click стрілки/Enter/Esc працюють. Empty page не запускає старий selection.
5. Виділіть різні клітинки, перемикайтеся туди/назад; selection відновлюється за
   клітинкою. Перевірте scroll reveal у великій horizontal/vertical сітці.
6. rememberPage=true → після restart/login остання сторінка; false → initial page
   при mouse/keyboard open. Delete confirmation: cancel без змін, confirm видаляє
   тільки цю сторінку; останню не видалити. Видалена initial/active має valid fallback.

## Переносна копія

Експортуйте через Діагностика → Експорт ZIP. Копія містить лише **збережену**
конфігурацію й assets; архів не зашифрований. Якщо є custom commands, окреме
підтвердження попереджає про можливі literal secrets у них. Cancel не створює архів.
Команди з token/password не передавайте іншим людям разом із копією.

1. Включіть кілька сторінок, folder, command, custom PNG/SVG/JPG, текстові лінії,
   manual colors/geometry. Збережіть і експортуйте. Назва ZIP може мати Unicode/пробіли.
2. Змініть тестову сторінку, імпортуйте копію: preview date/version/counts, commands
   warning та dirty warning. Cancel нічого не змінює. Confirm створює JSON backup.
3. Перевірте всі елементи/координати/assets після reload. Перенесений оригінальний
   файл custom icon більше не потрібний. Missing apps/folders не зникають, мають `!`.
4. Для конфлікту імпортованих keys використовуйте тестову копію; чужу прив’язку
   не видаляйте. Import має зберегти робочі keys/autostart і показати notice.
5. Некоректний або неповний ZIP відхиляється без config mutation. Crafted malicious
   ZIP/FIFO/size/rollback сценарії автоматично покриті tests/test_v05.py — не
   потрібно створювати небезпечні файли у справжньому HOME для ручного приймання.
6. ZIP не містить environment/system credentials/raw logs/session history. Старі
   assets не очищаються автоматично, щоб не ламати попередні JSON backups.

## Діагностика та система повідомлень

- Четверта вкладка: перевірте versions, main/backend/service, uptime/restarters,
  keys/integration, theme source/три кольори й error count. Refresh оновлює snapshot;
  невідомі/недоступні поля не означають автоматично зупинку main process.
- Створіть кілька тестових помилок і довге повідомлення. Жоден процес не падає,
  JSON не змінюється. Наведіть на край/open Z: badge20px знизу/справа, count,
  hover popup, ‹/›, wrap, screen bounds, clear/ПКМ. Відведення ховає popup.
- Зачекайте кілька load polls: список не очищується. Clear прибирає UI, не журнал.
  Режими indicator/full/log працюють. Налаштування не стискаються довгою помилкою.
- Log level filter, refresh, clipboard report і save log не містять commands,
  arbitrary stderr чи credentials. GUI log очищений і обмежений; CLI logs повний.
- Зробіть незбережену зміну, натисніть Restart…: dirty warning, cancel зберігає
  чернетку; confirm запускає одну інстанцію через existing runtime. Z/F10 працюють.

## Стабільність і завершення приймання

Залиште Sidebar hidden30–60 хвилин, закрийте термінал, відкрийте/закрийте apps,
змініть тему, монітор/scale, повторіть settings/restart/start. Перевірте status/logs,
відсутність дубльованих процесів і zombies; короткі автоматичні тести не доводять
стабільність багатоденного користування. Не чистіть backups/assets до приймання.

```bash
~/.local/bin/omarchy-sidebar status
~/.local/bin/omarchy-sidebar doctor
~/.local/bin/omarchy-sidebar logs --follow
journalctl --user -u omarchy-sidebar.service -b --no-pager
hyprctl configerrors
hyprctl -j binds
```

Для звіту: сторона/length, monitor/scale, версії, точні кроки та очищений report із
Діагностики. Не публікуйте raw logs із вашими custom commands/особистими даними.
