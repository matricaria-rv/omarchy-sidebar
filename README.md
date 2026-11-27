# Omarchy Sidebar v0.2.0

Незалежна панель швидкого запуску для Omarchy, Hyprland і Wayland на Quickshell/QML.
Вільна сітка зберігає порожні клітинки та координати, показує тільки ваші програми
з оригінальними кольоровими іконками. Налаштування містять три вкладки, пошук .desktop,
Drag/Drop, власні команди, зовнішній вигляд і поведінку.

Користувач підтвердив реальний запуск v0.1, гарячі клавіші, налаштування, додавання й
запуск програм. v0.2.0 перевірено автоматично та offscreen; повне графічне приймання
нового оформлення й розташування ще не виконано. Самовільна зупинка старої версії
не має встановленої причини; нова версія додає незалежний запуск і потрібні журнали.

## Оновлення зі збереженням програм і комбінацій

У терміналі активної сесії Hyprland, без sudo:

```bash
cd ~/omarchy-sidebar
~/.local/bin/omarchy-sidebar stop
./scripts/omarchy-sidebar stop
./install.sh --install-deps
~/.local/bin/omarchy-sidebar start
~/.local/bin/omarchy-sidebar status
```

У старої копії stop може повідомити про відсутність процесу — це нормально, якщо
ця копія не запускалась. Якщо є інша помилка зупинки, перевірте qs list --all.
Не використовуйте pkill quickshell: він зачепить основну панель Omarchy.
Новий інсталятор відмовляється оновлювати файли, поки керований Sidebar працює.

Існуючі JSON, координати, власні команди й обрані комбінації завантажуються, а не
скидаються. Файли перед зміною резервуються; невдале оновлення відкочується.
Реліз **0.2.0**, версія схеми JSON лишається **1** — не змінюйте її вручну на 2.

Залежності: Quickshell 0.3.x, Qt Quick Controls, Python 3.11+, GLib/GIO, Hyprland.
systemd/systemd-run вже входять до Arch/Omarchy; Node.js і luac потрібні лише для тестів.
Прапорець --install-deps встановлює відсутні пакети через sudo pacman --needed.
Для пробного встановлення без зміни інтеграції: ./install.sh --no-integrate.

Код: ~/.local/share/omarchy-sidebar; запускник: ~/.local/bin/omarchy-sidebar;
налаштування: ${XDG_CONFIG_HOME:-~/.config}/omarchy-sidebar/config.json.
Комбінації встановлюються лише через користувацький Lua/.conf Hyprland, без unbind
сторонніх прив’язок. Власні старі шляхи та обгортки exec/sh/uwsm-app розпізнаються.
Lua-прив’язки __lua також підтримуються: інсталятор звіряє встановлені файли,
позначене підключення, збережені клавіші, команди й унікальну активну пару.
Числовий ID callback або опис самі по собі не підтверджують власника.
Для повторного встановлення не потрібно змінювати ваші клавіші чи видаляти JSON.
При справжньому конфлікті: ./install.sh --suggest-shortcuts; явний вибір через
--toggle-key 'SUPER + ALT + Z' --settings-key 'SUPER + ALT + SHIFT + Z'.
Не вважайте цю пару вільною без перевірки активних прив’язок.

## Запуск і діагностика

```bash
omarchy-sidebar start              # фоновий запуск, повертає керування терміналу
omarchy-sidebar restart            # зупинити власний процес і запустити знову
omarchy-sidebar stop
omarchy-sidebar status
omarchy-sidebar settings
omarchy-sidebar toggle
omarchy-sidebar hide
omarchy-sidebar version
omarchy-sidebar doctor
omarchy-sidebar logs
omarchy-sidebar logs --follow
```

Якщо ~/.local/bin не на PATH, використайте повний шлях ~/.local/bin/omarchy-sidebar.
Локальна копія запускається через ./scripts/omarchy-sidebar із тими самими командами.
Спільне блокування не дозволяє двом керованим копіям працювати одночасно; IPC надсилається
активній копії. Стару некеровану v0.1 потрібно зупинити перед оновленням.

За доступного user bus start створює **transient systemd user service**
omarchy-sidebar.service, передаючи середовище Hyprland. Сервіс не належить термінальній
scope, тому закриття термінала його не зупиняє. Він прив’язаний до graphical-session.target;
окремий enable, root або linger не потрібні. Автозапуск лишається керованим існуючим
прапорцем і користувацькою конфігурацією Hyprland.

```bash
systemctl --user status omarchy-sidebar.service
journalctl --user -u omarchy-sidebar.service -b --no-pager
```

Після stop transient unit може вже не існувати — це нормально. Якщо user bus недоступний,
start використовує setsid зі стандартними потоками поза терміналом і явно записує fallback
у журнал. Звичайне закриття термінала він переживає, але примусове очищення UWSM terminal
scope може зачепити такий fallback: у графічній Omarchy-сесії перевіряйте саме systemd-режим.
`start --detached` явно вибирає fallback для діагностики. `foreground` запускає керований
процес у терміналі та дублює журнал у stderr; для щоденної роботи використовуйте start.

Журнал із часом, PID, stderr, кодом/сигналом і причиною запитаного завершення:
${XDG_STATE_HOME:-~/.local/state}/omarchy-sidebar/runtime.log, до 2 MiB + 3 ротації.
Початкові помилки fallback також доступні у launcher.log. Файли журналу не додаються у Git.

Quickshell автоматично не перезапускається: Restart=no, його внутрішній crash-relaunch
вимкнено. Backend отримує максимум **3 відновлення за життя QML-сесії**, із затримками
1/2/4 секунди. Завислий запит обмежено 45 секундами, чергу — 8 запитами; потім є явна
помилка й потрібен restart після перегляду logs. Запити запуску/збереження не повторюються
автоматично. status показує backendRestarts/recoveryStopped. Приховування змінює тільки
стан панелі й не завершує жодного процесу.

## Оформлення і розташування

Sidebar використовує Normal + exclusiveZone=0: compositor враховує зарезервовану зону
верхньої панелі, а Sidebar не резервує місце для себе. Зона активації знаходиться всередині
цієї ж поверхні; висота Waybar ніде не задана вручну. Динамічну висоту/монітори/scale
обслуговує Layer Shell; це ще потрібно підтвердити в реальній сесії.
Якщо верхня панель сама не встановлює exclusive zone, цей механізм не може вгадати її межі.

Локально Waybar CSS відсутній: верхня панель — omarchy-shell на Quickshell. Її стиль
плоский, без рамки й заокруглення. Sidebar читає сучасний
~/.local/state/omarchy/current/theme/{colors,shell}.toml, user shell.toml/shell.json,
а також підтримує старий ~/.config/omarchy/current/theme. Якщо є ~/.config/waybar/style.css,
читає його локальні @import, @define-color, прості background/color/border/radius/opacity.
Це обмежений парсер, не повна реалізація GTK CSS; складні gradients/alpha()/calc() не підтримуються.
Зміна теми підхоплюється протягом 2 секунд. Іконки не перефарбовуються.

Нова опція «Наслідувати оформлення верхньої панелі» керує alpha, рамкою та заокругленням.
Старі opacity/radius збережені; вимкнення опції повертає їх. Ручна зміна opacity/radius
також вимикає наслідування. Рядки/стовпчики, розмір іконок, відступи й ручні кольори
залишаються вашими. Автоматичні кольори можна вимкнути окремо.

## Керування

Ваші збережені комбінації мають пріоритет. Початкові: Super+Z — панель,
Super+Shift+Z — налаштування. При мишачому відкритті клавіатурний фокус не захоплюється;
при клавіатурному — стрілки пропускають порожні місця, Enter запускає, Esc закриває.
Стартова сітка 3×12, 48 px, відступ 12 px; позамежні іконки не видаляються при зменшенні.
Налаштування зберігаються кнопкою «Зберегти»; подвійний клік додає до вибраної клітинки,
ПКМ видаляє без зсуву сусідів. Власні команди виконуються через sh -c. У service-режимі запуск програм
делегується UWSM або окремому app service, щоб stop Sidebar не прибивав їхній cgroup.

## Перевірки й видалення

```bash
./scripts/check.sh
./scripts/smoke-settings.sh
./scripts/smoke-backend.sh
./scripts/smoke-session.sh
./uninstall.sh
```

Видалення зупиняє власний supervisor, прибирає інтеграцію й встановлений код,
залишає JSON, журнали й backup. При недоступному композиторі: ./uninstall.sh --offline.

[VALIDATION.md](VALIDATION.md) — фактичні тести й межі;
[V0_2_TESTING.md](V0_2_TESTING.md) — ручне приймання та збір даних про зупинки;
[ARCHITECTURE.md](ARCHITECTURE.md), [PROJECT_SPEC.md](PROJECT_SPEC.md) — контекст розробки.
FIRST_RUN.md/RETEST.md зберігають історичні інструкції v0.1; актуальний start — фоновий.

Репозиторій: https://github.com/romahkyc-spec/omarchy-sidebar (private, доступ підтверджено
користувачем). Нові локальні коміти: git push origin main; тег: git push origin v0.2.0.
Для продовження в проєкті ChatGPT «прикольчики» передайте посилання й актуальні
AGENTS/ARCHITECTURE/PROJECT_SPEC/VALIDATION/V0_2_TESTING. Самого автоматичного додавання
до ChatGPT Projects агент не виконує; завантажені туди файли не синхронізуються з Git.
