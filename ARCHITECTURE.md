# Архітектура v0.5.1

## Процеси та життєвий цикл

```text
scripts/omarchy-sidebar → runtime.py start
  → transient systemd --user service (основний режим)
    → runtime.py supervise [user-wide flock]
      → qs -n -p <root>/qml
        → shell.qml / Sidebar.qml / Settings.qml
        → BackendSession.qml
          → BackendProcess.qml → python3 <root>/scripts/backend.py
```

Якщо user bus недоступний, start створює від'єднаний supervisor через setsid і DEVNULL
stdin. Це запасний режим; UWSM може прибрати процеси terminal scope, тому основний режим
в Omarchy — справжній user service поза термінальною scope. Додаткові пакети/enable/linger
не потрібні. graphical-session.target задає час життя сервісу; потрібні змінні Wayland,
Hyprland, D-Bus, XDG і PATH передаються до unit аргументами, без shell-інтерполяції.

Єдина logical instance на користувача захищена flock у XDG_RUNTIME_DIR/omarchy-sidebar
(за відсутності XDG_RUNTIME_DIR — під XDG_STATE_HOME/omarchy-sidebar).
instance.json містить PID supervisor/Quickshell, root, час, версію й прапорець service.
Запис атомарний. IPC з будь-якої нової копії адресує активний root. stop перевіряє PID
і cmdline, завершує лише власний supervisor; fallback для v0.1 використовує qs kill
тільки з конкретним QML-шляхом. restart — stop, потім start. Конкурентні start не
створюють кілька Quickshell. Старі необліковані v0.1 треба зупинити при переході.

Supervisor забирає stdout/stderr Quickshell, ставить timestamp і записує runtime.log
з ротацією 2 MiB × (поточний + 3 backup), режим файла 0600. Фіксує вихідний код/сигнал,
запитану зупинку та помилки запуску. Сам Quickshell не перезапускається автоматично:
Restart=no і QS_DISABLE_CRASH_HANDLER=1. Ненульовий вихід лишає видимий failure.
Після stop/crash прибирається процесна група shell/backend. У service-режимі Desktop Entry/GIO і власні команди запускаються через uwsm-app
(або окремий systemd-run app service), щоб вийти із cgroup Sidebar. Сам setsid не
виводить процес із cgroup. У fallback-режимі застосовуються окремі POSIX-сесії.
Застосунки не повинні завершуватися разом із Sidebar. Це додатково перевіряється вручну для GUI.

## BackendSession і протокол

BackendProcess визначає тільки справжній файловий шлях через
Quickshell.shellPath("../scripts/backend.py"). Qt.resolvedUrl для зовнішнього Python
не використовується — він може перетворитися на qrc:/qs-blackhole.

BackendSession володіє Process, stderr/stdout, pending-load, чергою та watchdog:

- JSON Lines: {action: load|save|launch, config: object|null}.
- Відповідь: {config, theme, action} або {error, action}.
- При запуску/відновленні надсилається тільки load. Невиконані save/launch не replay.
- Періодичний load кожні 2 секунди працює й при прихованій панелі; є тільки один
  незавершений load і максимум 8 запитів загалом.
- 45 секунд без відповіді → запис помилки, SIGTERM, через 2 секунди SIGKILL за потреби.
- Після exit — максимум три відновлення із затримками 1/2/4 секунди за життя сесії.
  Після вичерпання потрібен ручний restart; успішна відповідь не скидає лічильник.
- Семантична помилка JSON/config не дорівнює crash і не спричиняє restart loop.
- Python пише службові повідомлення та traceback неочікуваних винятків лише в stderr;
  stdout лишається JSON. Повний config і власні команди не журналюються навмисно.

shell.qml отримує відповіді Session, зберігає останню конфігурацію/тему, відкриває
вікна й IPC. Незмінний JSON не перебудовує делегати. Backend не healthy — панель
звільняє фокус і лишається недоступною до успішної відповіді. Помилки видно в status/logs.

## Панель і геометрія

Окрема Sidebar поверхня на кожен монітор. PanelSession.mode: hidden/open,
activeScreen — ім'я активної поверхні; selected — індекс sparse item.
Reveal переміщує прямокутник, а clickthrough mask у hidden залишає лише edge-зону.
Приховування не змінює життєвий цикл й не викликає Qt.quit/Process.stop.
Усі пристрої доступні одночасно. Відкрита активна поверхня має Exclusive focus;
закрита — None. Pointer exit запускає hideDelay, оброблена клавіша скасовує таймер.
Таймери звіряють власника монітора; hotplug обробляється через screensChanged.

v0.2: **ExclusionMode.Normal + exclusiveZone=0**, Overlay. Це враховує зарезервовані
зони інших панелей, не додаючи власної. Вікно й hover-зона починаються в наданій
композитором геометрії; висота Waybar не читається й не задається магічним числом.
Layer Shell відповідає за монітор, логічні координати, scale і зміни зон.
Якщо верхня панель не резервує зону, без іншого протоколу її межі автоматично не відомі.
Поведінка на справжньому Hyprland очікує ручного приймання.

## Тема та налаштування

Backend theme() читає сучасний XDG_STATE_HOME/omarchy/current/theme і старий
XDG_CONFIG_HOME/omarchy/current/theme; palette — colors.toml, bar roles — shell.toml
із user overrides XDG_CONFIG_HOME/omarchy/shell.toml і shell.json bar.transparent.
Локально верхня панель — omarchy-shell, без Waybar CSS; її повна поверхня плоска,
без бордера/radius, alpha з bar.background-alpha.

За відсутності native shell configuration і за наявності XDG_CONFIG_HOME/waybar/style.css обмежений парсер розгортає локальні @import
(до 8 файлів, кожен до 1 MiB), @define-color й основні властивості */window#waybar.
Підтримує #rrggbb, rgb/rgba, transparent; не емулює GTK CSS gradients/calc/alpha().
Цикли імпорту й невірні значення не повинні ламати завантаження конфігурації.
Відповідь theme містить background/foreground/accent, opacity/radius/borderWidth/borderColor/source.

appearance.followBarStyle (новий bool, true за замовчуванням) застосовує bar chrome;
старі opacity/radius залишаються збереженими й відновлюються при вимкненні опції.
Ручна зміна opacity/radius вимикає followBarStyle. Палітра autoTheme і розміри/відступи
сітки керуються незалежно. Іконки — звичайні системні Image без tint.

## Дані та встановлення

Версія 0.5.0, схема JSON **version:1**. Формат pages=[{id:main,items:[...]} збережено;
координати row/column не залежать від індексу, зменшення меж не видаляє записи.
Валідація, mkstemp+fsync+replace і backup залишаються; кількох зовнішніх редакторів
не серіалізуємо (last writer wins).

### Нові дані v0.3 (адитивна міграція)

`items` містить лише клітинкові desktop/command/folder. Folder додає `path`,
зберігаючи name/icon/row/column та існуючі поля. `customIcon` — необов’язкове
перевизначення для кожного типу: системне ім’я або `icons/<sha256>.png|svg|jpg`.
`icon` залишається стандартною іконкою, щоб reset не знищував попереднє значення.

`pages[0].separators` — необов’язковий окремий масив записів kind=separator:
position (0…1000, кроки між рядами), length (1…100%), thickness (1…16 px),
opacity (0…1), offset (−2000…2000 px), color (порожній рядок або #rrggbb).
Відсутні поля мають значення 1/70/1/0.4/0/колір теми відповідно. Старі файли
без separators/customIcon не переписуються під час load; координати й старі поля
копіюються без ущільнення. Валідатор не допускає separator у items.

SeparatorLine.qml — пасивний Rectangle, без input handlers і layout participation.
Позиція y = position × (iconSize + spacing) − spacing/2 − thickness/2; довжина
відносна до ширини області сітки, x центрований плюс offset. Той самий компонент
малює runtime, сітку редактора та preview. Окремі масиви виключають вплив на
індекси launch; Navigation.js додатково пропускає kind=separator.

ItemEditor.qml редагує вибраний об’єкт чернетки; FolderDialog/FileDialog належать
дереву вікна налаштувань. AppIcon.qml спільний для панелі, сітки й preview:
customIcon → збережений стандартний icon → folder/application fallback. Файлові
URL кодуються по сегментах, кольори іконок не змінюються. Базовий URI конфігурації
приходить у відповіді backend як iconRoot, а не з відносного QML URL.

local_path декодує лише локальні file URLs; сирі абсолютні шляхи та ~ не проходять
через shell або percent-decoding. launch_folder перевіряє directory/access і
передає ['gio','open',path.as_uri()] через наявний application_command, зберігаючи
відокремлення запущеного файлового менеджера від service cgroup. Помилка launch
повертає панель у попередній режим для показу повідомлення.

prepare_icons виконується лише при save, після validate. import_icon обмежує
розмір 10 MiB, розширення, перевіряє сигнатури PNG/JPEG та XML root SVG без DTD;
копія з content hash записується атомарно через mkstemp/fsync/replace. Remote URLs
і небезпечні відносні managed-посилання відхиляються. Це не повний декодер зображень:
відображення перевіряє Qt, а помилка показує fallback і повідомлення у preview.
Копії — у ROOT/icons, поза встановленими qml/scripts, тому install/uninstall їх
не видаляють. Невдалий save може лишити невикористану копію; GC навмисно відсутній
через посилання з backup JSON. SVG із зовнішніми ресурсами не пакується рекурсивно.
Під час save редагування заблоковане; acceptSaved підміняє чернетку канонічною
відповіддю, включно з managed icon refs. Немає змін протоколу replay/recovery.

install.sh перевіряє залежності й версії; install.py зберігає snapshots, готує код,
застосовує конфіг та інтеграцію, публікує symlink останнім, відкочує відмови.
Оновлення при активному керованому процесі відхиляється. Існуючі pins/комбінації
не замінюються типовими, додається лише нове поле followBarStyle.

Lua: окремий dofile з hl.bind/hl.dsp.exec_cmd та o.launch_on_start;
.conf: source з bind/exec-once. Типова пара нових інсталяцій — SUPER+ALT+Z/F10;
під час оновлення збережені клавіші мають пріоритет над defaults.
read_bindings читає live Hyprland, власні команди розпізнаються за нормалізованим
точним executable/action: installed symlink, installed scripts, repo scripts, bare name
через PATH, контрольовані exec/sh/uwsm обгортки. Description не є доказом ownership.
Сторонні команди й workspace bindings не ігноруються. Keycode bindings потребують
ручного зіставлення. Немає unbind чи мовчазного автоматичного вибору заміни.

У Hyprland 0.56.2 o.bind через hl.dsp.exec_cmd створює Lua callback: у binds видно
dispatcher=__lua та arg=індекс у Lua registry, а не shell-команду. Індекс змінний.
managed_lua_records читає installed marker, старий JSON, рівно одне позначене dofile
у користувацькому hyprland.lua та контрольований декларативний формат власного файла.
Перевіряються обидві збережені клавіші, точні launcher/action і описи; сторонній Lua
у generated-файлі або закоментоване підключення не приймаються. Lua не виконується.
verified_lua_bindings додатково вимагає унікальну повну пару глобальних прив’язок
без нестандартних flags. Дублі, відсутні файли або розбіжності залишаються конфліктами.
Нові описи містять org.omarchy.Sidebar/toggle або /settings; старий Omarchy Sidebar
приймається лише з тим самим набором доказів. Callback ID не є доказом власника.
Це звірення походження за файлами й IPC, а не читання тіла callback: IPC його не
розкриває, тож довільні динамічні зміни Lua неможливо повністю автентифікувати.
Registry callbacks не викликаються й не аналізуються через debug/eval.
Декларативний reader підтримує старий o.bind та новий точний формат
hl.bind(key, hl.dsp.exec_cmd(command), { description = label }); довільні callback
чи додаткові опції не приймаються як доказ. Зміна ключів використовує старий JSON
для розпізнавання старої live-пари, після чого інтеграція й новий JSON зберігаються
однією транзакцією. --no-integrate з overrides клавіш заборонено, щоб не роз’єднати
збережені ключі й декларації. Новий include залишається єдиним після перевстановлення.
lua_binding_report доступний у doctor та повідомленні про opaque conflict:
показує успішність доказів за файлами, очікувані дії/клавіші й кількість активних
збігів. Відсутність доказів не обходиться через --no-integrate або allowlist ID.
preflight окремо перевіряє input:kb_options; конфлікт XKB — попередження,
недоступність цієї додаткової діагностики не блокує безпечне оновлення.

Керівний IPC проходить через runtime.send_ipc з request ID, журналюванням відповіді,
stderr, коду завершення та timeout. QML журналює кожне отримання; settings повертає
JSON visible/reused/reason. Settings.showSettings не скидає відкриту чернетку,
знімає minimized і повідомляє visible/backingWindowVisible. CLI після відповіді
чекає появи клієнта до 10 запитів clients, звіряє PID поточного shell і точний title,
викликає focuswindow за валідованою hex-адресою та до 5 разів перевіряє activewindow.
Використовується наявний workspace вікна; перенесення вікна або його пересоздання
не потрібне. Межа кожного hyprctl — 2 с; IPC — 5 с. Помилка фокусу дає ненульовий
код, запит відкриття не повторюється. Тіло callback і JSON конфігурації не логуються.

Зміна toggleKey/settingsKey/autostart оновлює інтеграцію з rollback JSON і marker;
інші налаштування не викликають hyprctl reload. uninstall зупиняє supervisor і прибирає
лише власні файли/позначений блок, залишаючи конфіг, журнали й backup.

## API та докази

Локально Quickshell 0.3.2. Звірено qmltypes, Omarchy Commons Color/Style,
plugins/bar/Bar.qml та default/hypr/helpers.lua (лише читання).

- [ExclusionMode](https://quickshell.org/docs/v0.3.0/types/Quickshell/ExclusionMode/)
- [PanelWindow](https://quickshell.org/docs/v0.3.0/types/Quickshell/PanelWindow/)
- [Layer Shell exclusive zone](https://wayland.app/protocols/wlr-layer-shell-unstable-v1)
- [Quickshell global](https://quickshell.org/docs/v0.3.0/types/Quickshell/Quickshell/)
- [systemd.service](https://www.freedesktop.org/software/systemd/man/latest/systemd.service.html)
- [Hyprland v0.56.2: hl.bind та registry reference](https://github.com/hyprwm/Hyprland/blob/v0.56.2/src/config/lua/bindings/LuaBindingsToplevel.cpp)
- [Hyprland v0.56.2: exec_cmd closure](https://github.com/hyprwm/Hyprland/blob/v0.56.2/src/config/lua/bindings/LuaBindingsDispatchers.cpp)
- [Hyprland v0.56.2: формат binds JSON](https://github.com/hyprwm/Hyprland/blob/v0.56.2/src/debug/HyprCtl.cpp)
- [Quickshell IpcHandler](https://quickshell.org/docs/v0.3.0/types/Quickshell.Io/IpcHandler/)
- [Quickshell FloatingWindow](https://quickshell.org/docs/v0.3.0/types/Quickshell/FloatingWindow/)
- [Qt FolderDialog](https://doc.qt.io/qt-6/qml-qtquick-dialogs-folderdialog.html)
- [Qt FileDialog](https://doc.qt.io/qt-6/qml-qtquick-dialogs-filedialog.html)
- [XKB keymap і стани модифікаторів](https://xkbcommon.org/doc/current/keymap-text-format-v1-v2.html)

Автотести не замінюють графічне приймання; результати — VALIDATION.md,
ручний сценарій та причини невизначеності — V0_2_TESTING.md.


## Редактор та каталог v0.3.1

Settings має SplitView, дві ліві підвкладки та окремий GridEditor праворуч. Властивості
не беруть участі у вертикальному layout сітки. GridEditor рахує geometry у логічних
координатах scroll content: cellSize=max(56,iconSize+24), gap=12, pitch=cellSize+gap.
Gap hit areas існують лише між рядами; підтвердження створює/переміщує лінію лише ЛКМ.
placing/movingSeparatorId/hoverGap — UI-стан. previewSeparator повертає копію,
не мутує JSON; Esc скидає режим. Контекстне меню та ширша зона вибору існують лише
в редакторі, не у runtime SeparatorLine.

Причина stale deletion v0.3.0: splice змінював той самий JS-масив, модель могла
не отримати повідомлення, а вибір за індексом залежав від перебудови. Тепер
separators повертає slice, видалення присвоює filter-масив, вибір/меню працюють з id.
migrate_separators додає відсутні UUID5 з індексу/старих даних, autoColor — за
наявністю ручного color. load мігрує лише пам’ять; save записує нові поля. Порожній
список не додається. Дубль/невалідний явний ID відхиляється.

autoColor не стирає color. SeparatorLine використовує ефективний theme.accent
(separatorForeground у shell), незалежно від manual foreground Sidebar. Один
компонент малює grid/runtime/preview; opacity застосовується один раз. При першому
переході до manual порожній color ініціалізується accent; явний manual вимагає #rrggbb.

IconPicker належить Settings і повертає рядок chosen(value). Власник зберігає
iconTarget — справжній об’єкт чернетки. Signal(var target) навмисно не використано:
QML QVariantMap може копіювати об’єкт. Поки Picker відкритий, батьківський редактор
і save заблоковані. F10/showSettings скасовує непідтверджений Picker, зберігаючи draft.

scripts/icon_catalog.py — окремий finite worker, не частина довгоживучого backend.
Читає метадані: XDG_DATA_HOME/icons, XDG_DATA_DIRS/icons, ~/.icons, pixmaps,
index.theme Directories/ScaledDirectories/Context/Inherits. Цикли успадкування
обмежені visited set. Пріоритет: активна/батьківські теми, hicolor, інші встановлені;
одна назва на всі розміри. Theme визначається з Qt/GTK/KDE user settings або gsettings
(timeout 2 s). Кінцевий preview/symbolic lookup використовує Quickshell.hasThemeIcon/
iconPath — фактичний Qt provider. Унікальний ресурс іншої теми повертається file URL
для import-on-save; також дозволено системний XPM. Нових Python dependencies немає.

Worker передає до 256 записів на рядок JSON, зображень не декодує. Пошук має debounce
100 ms. GridView віртуалізує delegates з cacheBuffer=100, images async/sourceSize=48/56.
Процес сканує один раз на відкриття, закривається з Picker, не перезапускається циклічно.
Malformed metadata пропускається; дерева без index не обходять symlink-директорії
та мають depth limit 5. Native dialogs і live scale/Hyprland — ручне приймання.

Джерела API: [Icon Theme Specification](https://specifications.freedesktop.org/icon-theme/latest/),
[SplitView](https://doc.qt.io/qt-6/qml-qtquick-controls-splitview.html),
[GridView](https://doc.qt.io/qt-6/qml-qtquick-gridview.html).

## v0.4.0: запуск, повідомлення та орієнтації

`launching.py` відокремлює прийняття запуску від його результату. Popen створюється
з DEVNULL stdin/stdout, незалежною POSIX session і anonymous-file stderr; request
одразу повертає UUID launchId. Daemon watcher викликає wait без timeout, читає до
8 KiB stderr, журналює code/PID/ID і ставить ненульові результати в lock-protected
чергу (до128). Наступна відповідь backend віддає events один раз. Незавершені
launch requests ніколи не replay при backend recovery. Відсутній запускник/permission
помилка повертається звичайним error response. GIO обробляє Desktop Entry field codes,
Terminal і D-Bus; application_command зберігає UWSM або systemd-run user unit.
Нова POSIX session сама не виходить із systemd cgroup — тому wrappers необхідні.

Backend не тримає app-owned PIPE: закриття backend не спричинить SIGPIPE у програми.
Зворотний бік — stderr spool може рости до завершення запускника; читаються лише
перші8 KiB. Довготривалі дуже балакучі custom commands краще запускати через
власний systemd unit/журнал. Якщо backend завершується раніше програми, пізній exit
status уже не надходить у його чергу; UWSM/systemd journal лишається джерелом
подальшої діагностики. Прийнятий wrapper не доводить здоров’я downstream програми.
Сама UWSM може повернути свою підтверджену IPC-помилку; її ненульовий код не ігнорується.

`ErrorStore.qml` тримає до50 унікальних активних повідомлень, повтори рахуються.
Події backend і локальні QML errors потрапляють сюди, але load/save не очищають список.
Очистка/перезапуск скидають UI-стан, не runtime.log. `ErrorIndicator.qml` реалізує
20px badge, перегортання та PopupWindow з `PopupAdjustment.All`, wrapAnywhere і
обмеженням розмірів поточним screen. Popup не бере keyboard focus; hover утримує
відкриту Sidebar, 120ms grace дозволяє перейти до деталей. Повний режим
показує це саме вікно на відкритій панелі; log mode ховає badge.

`GridLayout.js` — незалежні чисті функції, тестовані Node vm після видалення pragma.
project/unproject/dimensions/items переносять квадратні блоки N×N. Порядок масиву
items не змінюється: Navigation повертає ті самі canonical item indices за
проєктованими координатами. Поза налаштованою сіткою pins приховані, але не видалені.
GridEditor спочатку інвертує hit/drop coordinates, далі використовує старі put/move.
Revision читається у bindings розмірів/орієнтації, бо draft є JS-object.
`GridWheelHandler.qml` переводить звичайне колесо/trackpad у contentX для top/bottom;
vertical ScrollView лишається стандартним. `MiniGridPreview.qml` показує блоки й pins.

separator/gaps/automatic обчислюють geometry у тих самих projected координатах.
Канонічна position=N*k на внутрішній межі створює одну вертикальну лінію;
решта переноситься горизонтально всередині блоку. Автоматичні межі — похідні об’єкти
тільки для Repeater, виключені за наявності власної лінії на тій самій межі.
SeparatorLine спільний для runtime/editor/preview і використовує theme.accent.

PanelWindow має Normal + zone0 і динамічні anchors: дві вздовж краю, одну поперек.
Compositor визначає доступну геометрію з exclusive zones системних панелей.
Внутрішня surface займає full/grid/custom довжину, вирівнюється вздовж host і
анімується назовні по поперечній осі. Input Region покриває surface у відкритому
стані та лише edge strip у прихованому, compact порожні ділянки не блокують вікна.
Доступну довжину обчислено з фактичного width/height host після compositor arrangement,
не з припущення про висоту верхнього bar. Локальні відступи включають borderWidth;
окрема незмінна смуга для errors не змінює положення pins під час появи помилки.

Native style перевірено за `/usr/share/omarchy/shell/plugins/bar/Bar.qml`,
`Commons/Color.qml`, `Style.qml`, user shell.json і current theme colors/shell.toml.
Це аналіз файлів, не доказ доступу до процесу живої панелі з sandbox.
Native shell configuration виключає застарілий Waybar CSS fallback. Palette reload
що2 s читає background/foreground/accent заново; ручні кольори Sidebar незалежні.
Наслідування геометрії керує alpha/radius, товщина foreground-рамки окрема.

Перевірені API: [PopupWindow](https://quickshell.org/docs/v0.3.0/types/Quickshell/PopupWindow/),
[PopupAnchor](https://quickshell.org/docs/v0.3.0/types/Quickshell/PopupAnchor/),
[ExclusionMode](https://quickshell.org/docs/v0.3.0/types/Quickshell/ExclusionMode/),
[systemd-run](https://www.freedesktop.org/software/systemd/man/latest/systemd-run.html).
Міграція лише додає optional defaults у validate/load; write_changed створює backup
перед першим записом. Schema лишається1. Інтеграція Hyprland і service lifecycle збережені.

## v0.5.0: незалежні блоки, вікна, сторінки та безпечні копії

### Геометрія й декоративний текст

GridLayout.project/unproject лишаються логічними. Нові pixel/extent приймають
blockSpacing, а block origin дорівнює `blockIndex*(N*pitch-spacing+blockSpacing)`.
Міжблоковий gap замінює звичайний spacing, не додається до нього. Separator/gaps
рахують центр цього простору; той самий модуль використовують Sidebar, GridEditor
і MiniGridPreview. scrollSelected оперує pixel coordinates, Navigation — projected directions із pixel distances. Зміна орієнтації/відступів не переписує canonical JSON.

SeparatorLine тепер Item із незалежними line segments і Text. Color/lineOpacity
зберігають стару семантику; textOpacity окрема. separatorFrame обмежує текст реально
вільним gap (у тому числі після offset); label elide й passive tooltip показують
довгі назви без повороту на межі блоків. Legacy line-only geometry не змінена.
Preview вимикає hover: активний HoverHandler над gap MouseArea інакше спричиняє
onExited/втрату preview. Цю регресію знайшов справжній Qt offscreen input тест.

### Reactive windows

WindowTracker — один QtObject з Hyprland.toplevels/activeToplevel. Приватні поля
clients беруться з lastIpcObject, Wayland appId — з dedicated property. Native events
hydrate class після open/close; невідомі початкові class можуть уточнюватися після
windowtitle events. Title не використовується як matching token. Немає зовнішнього
hyprctl poll. manager/desktopEntries injectable для offscreen тесту, production
значення — native singletons.

WindowMatch.js — чистий модуль нормалізації exact tokens, ownership index,
conservative matching, MRU ranking, launch-mode policy та Lua/legacy focus request.
Індекс Desktop Entry aliases будується один раз на зміну native catalog.
manual windowClass є authoritative override; command/folder без override не
вгадуються. FocusHistoryID використовується лише якщо доступний; stable address
order — fallback. Власна MRU історія обмежується наявними windows.

Активація спочатку закриває layer keyboard focus, потім dispatch за точною
перевіреною address. activeToplevel підтверджує результат; finite1500ms verification
повідомляє непідтверджений focus, не запускаючи програму повторно. Це не timeout
запуску програми. Індикатори перевіряють лише presence, MRU sort потрібен тільки
під час активації. RunningIndicator — decorative Rectangle, не нова клітинка.
Trailing clearance для останнього ряду залежить від налаштувань, не числа вікон:
відкриття/закриття програми не зсуває icons і не змінює panel size.

### Pages і стан вибору

Backend.validate підтримує1–24 pages з унікальними ID, окремими occupancy/ID sets.
Migration/prepare_icons обходять усі сторінки; старий main отримує назву в пам’яті.
Pages.js — create/rename/remove/duplicate/reorder/transfer без native effects.
Duplicate/copy separators створюють нові IDs, move зберігає ID за відсутності колізії.
Перед додаванням item перевіряється вільне місце; source не видаляється при помилці.

PageState тримає activeId, selected index і remembered canonical cells на сторінку.
При page change вибір відновлюється за координатами, а не індексом чужої моделі.
PageUp/Down, Shift+wheel і PageSwitcher викликають той самий switch. Кнопки runtime
не отримують keyboard focus. Viewport скидається й reveal selection прокручує
до вибраної іконки. Для single page reserve=0; неактивні items не інстанціюються.
visibleEntries також не створює QML delegates для збережених позамежних pins.

behavior.rememberPage/startPageId визначають initial policy. page-state backend action
атомарно записує тільки pageId у local session.json, не переписує config при кожному
перемиканні. Пошкоджений/застарілий session ID безпечно ігнорується. Session/history
не експортуються; збережені preferences експортуються.

### Архіви та транзакція

backup_archive.py використовує тільки stdlib. Не викликає extractall. Read_regular
відкриває NONBLOCK, перевіряє regular file/size і читає bounded snapshot (захищає
також від зависання на FIFO). Zip metadata і member contents перевіряються до writes.
Підтримані тільки Store/Deflate, raw64 MiB/expanded128 MiB/512 members;
JSON2MiB, metadata 64 KiB, icons10MiB. CRC перевіряє ZipExtFile, SHA-256 звіряє
immutable asset names. SVG DTD/entities/stylesheets/script/external href/url
відхиляються, включно з UTF-16/32 headers. ZIP path types/traversal/duplicates/
encryption/special files не допускаються. Старі system icon names лишаються names.

Експорт будує normalized portable config copy: raw local customIcon переходить
у hash-based icons ref без зміни поточної конфігурації. Тимчасовий ZIP fsync і
os.replace; результат600. Власні commands потребують includeCommands=true після
окремого UI consent. Секрети з інших джерел не читаються, commands не редагуються
мовчки: literal секрет у command може потрапити в архів лише після підтвердження.

Import preview повертає metadata/counts/fingerprint, не змінюючи файлів.
Apply перечитує snapshot і звіряє fingerprint, schema та assets, перевіряє keys.
Конфлікт/неможливість перевірки залишає чинні keys/autostart і notice. Stage під ROOT
з regular600 files; os.link атомарно додає лише відсутні hash assets, нічого не
перезаписуючи. Поточний config backup перед save через існуючу backend/integration
transaction. При exception snapshot JSON відновлюється й прибираються лише newly
created assets. Інші іконки збережені, тому старі JSON backups працездатні.
Це rollback звичайних помилок; раптовий SIGKILL/power failure може залишити невикористані
stage/hash files. Atomic JSON не стає частковим; hard-crash transaction recovery/locking
із зовнішніми редакторами лишається окремим майбутнім удосконаленням.

### Diagnostics, IPC і продуктивність

Протокол JSON Lines залишив форму {action,config}. Optional actions:
page-state, diagnostics, archive-preview/export/import, save-log, restart-runtime.
Звичайні load/save/launch незмінні; config-bearing responses додатково містять
lastPageId/unavailableFolders. Auxiliary responses не перетирають theme/config.
BackendSession finite queue/watchdog/recovery/no-replay збережено. Diagnostic busy
скидається також при backend fault. Повний error string у Settings footer обмежено
двома рядками; повний текст тримається тільки в ErrorStore/popup/log.

Diagnostics.qml не poll-ить зовнішні команди: snapshot лише при відкритті вкладки
чи Refresh. diagnostics.py обмежує версії/timeouts, поля instance, log bytes/lines.
До GUI/copy/export потрапляє allowlist відомих event categories/числових полів;
довільні commands/stdout/stderr/environment не потрапляють у звіт. Raw rotating
runtime.log лишається тільки локальним джерелом CLI logs. Folder availability cache
TTL 30 s; запуск завжди робить fresh access check. Відсутні ярлики не видаляються.
Icon Picker кешує completed metadata catalog до palette key change/manual refresh;
картинки залишаються async/virtualized. Повторне відкриття не сканує FS заново.

Restart confirmation використовує existing runtime.restart/flock. schedule_restart
створює окремий transient user timer+unit з дозволеним session environment і затримкою1s,
щоб helper пережив KillMode=control-group основного unit. Detached fallback допустимий
тільки поза service; недоступний user bus у service дає справжню помилку. Немає
Restart=always чи другого launcher daemon. Встановлювач і managed bindings не змінені.

API звірено з [Hyprland model](https://quickshell.org/docs/v0.3.0/types/Quickshell.Hyprland/Hyprland/),
[HyprlandToplevel](https://quickshell.org/docs/v0.3.0/types/Quickshell.Hyprland/HyprlandToplevel/),
[DesktopEntry](https://quickshell.org/docs/v0.3.0/types/Quickshell/DesktopEntry/) та
[актуальними dispatchers](https://wiki.hypr.land/configuring/core/dispatchers/),
а також установленими qmltypes. lastIpcObject не обіцяє самостійного refresh усіх
полів — це враховано event hydration. Реальний compositor focus потребує ручного тесту.


## Patch v0.5.1

GridLayout.measure визначає blockWidth/blockHeight, horizontal/vertical block gaps
та readable row gaps з fontSize+8. Pixel/extent/gaps/separator/frame/navigation
використовують ту саму геометрію і page.separators. Text placement візуально округлює
fractional position, не змінюючи JSON. 100% line length — dimension блоку, не viewport.
RunningIndicator тепер background Item під AppIcon: fill strength0.22/0.36/0.56,
outline0/1/2 для running/hover/selected. Legacy length/thickness не видаляються.

ScrollView має sole explicit Flickable. GridWheelHandler обробляє vertical/horizontal
axes, Mouse/TouchPad, зупиняє inertia і споживає Shift page events. WheelSpinBox/
WheelSlider використовують native increase/decrease, тож binding не розривається,
та приймають подію навіть на межі діапазону. Перевірено реальними QtTest wheel events.

У журналі старої версії підтверджено помилку Lua parsing legacy focuswindow address.
Settings IPC додає usingLua, focus_settings обирає Lua/legacy dispatch без зміни
binds і підтверджує exact address через activewindow. Settings.onClosed синхронізує
proxy.visible; приховане backing window можна remap, відкриту чернетку не скидати.
Відключення borderVisible задає effective width0, але padding використовує збережену
товщину, тому координати не зсуваються. Колір — borderColor або foreground.

API звірено з [WheelHandler](https://doc.qt.io/qt-6/qml-qtquick-wheelhandler.html),
[FloatingWindow](https://quickshell.org/docs/v0.3.0/types/Quickshell/FloatingWindow/)
та встановленими qmltypes. Native compositor/physical F10 ще потребують ручного тесту.


## Shift launch override — 2026-12-07

Production LauncherMouseArea і LauncherKeyScope передають bool forceNew з Qt.ShiftModifier
для click/Return/Enter. WindowMatch.shouldFocus завжди false при Shift незалежно від
legacy activation mode; normal always/focus/focus-shift policy лишається збереженою.
Root launch спочатку обходить focus, далі WindowMatch.launchItem будує transient
{kind:command,name,command:repeatCommand}, лише якщо override непорожній. Інакше
використовує original launch payload. Desktop Entry existence перевіряється тільки
для payload.kind=desktop, тож explicit command не залежить від старого desktopId.

Pinned entry ніколи не переписується в command: running identity/cache/coordinates
й наступний звичайний focus не змінюються. Backend виконує payload через існуючий
async launch_command/application_command, без нових timeout/replay чи IPC changes.
Optional repeatCommand — string до8192 без NUL; load не додає порожні поля в legacy
items. Власна shell-команда є explicit user intent, не auto-guessed browser flags.
Archive counts/consent охоплюють і repeatCommand на desktop/folder, не лише command-kind.

## Представлення каруселей (2026-12-19)

appearance.displayMode: grid (default), linear, circular. CarouselLayout.js створює
slots із canonical items і separators: зберігає holes, групування за rows та sourceIndex,
але не змінює JSON. CarouselView завантажує лише видимі делегати через Loader,
обчислює відстань до animated cursor і finite/loop selection. Auto separators
додаються похідно через GridLayout.automatic без дублів із користувацькими межами.
Linear використовує Sidebar surface та існуючі length/side/focus механізми.
CircularPanel має окрему компактну Layer Shell surface, Normal/zone0, fullscreen
і activeScreen guard; Sidebar лишається edge trigger без другого keyboard grab.
У прихованому стані carousel delegates вивантажені, нових polling timers немає.

LauncherMouseArea тримає Shift від press до click (скасування скидає latch).
LauncherKeyScope обробляє arrows/WASD, Enter/Space; всі ведуть до єдиного launch.
WheelInput.js вибирає dominant axis; кожна подія обробляється одним із двох
WheelHandlers. CarouselWheelHandler акумулює high-resolution deltas, Shift веде
лише до page navigation. GridWheelHandler зберігає oriented grid scrolling.
Settings має navigation index і map до єдиного shared editor/form stack. Groups
та Programs використовують ту саму чернетку; Diagnostics.archiveOnly розділяє
ZIP та діагностику без дублювання підтверджень і response handlers.

## Коригування оформлення та вводу — 2026-12-19

PanelSession.qml зберігає тільки lifecycle hidden/open й activeScreen; source не
впливає на пристрої. Sidebar і CircularPanel звіряють activeScreen/fullscreen та
надають Exclusive focus тільки одній відкритій поверхні. Interacted сигнал
LauncherKeyScope зупиняє pending hide. Немає режимів mouse/keyboard чи додаткових
частих polling процесів. Наявний IPC/runtime/systemd контракт збережено.

CircularBackdrop малює disc/ring із прозорими кутами. RegionShape.Ellipse, Subtract
для кільця й Combine hero/name/footer використовують orbit із CarouselView.
Кардинальні arc sweep180°, center300°. RadialSeparator обчислює лінію за angle
делегата, без повороту тексту. carouselRotateIcons змінює тільки AppIcon.rotation.

appearance.decorations і optional item.decorations містять running/hovered/selected/
center state maps. Decoration.resolve визначає глобальні/локальні пріоритети;
RunningIndicator приховує standard fill/border лише після ready декоративного asset.
DecorativeImage використовує DPR-aware Canvas.loadImage(sourceSize), source-in для
accent, cached texture та NumberAnimation трансформації, без redraw кожного кадру
обертання. Grid передає opened як animationsEnabled; carousel delegates unload hidden.
DecorationEditor спільний для загального й індивідуального оформлення. decorations.py
валідує типи/ranges/file refs і перелічує всі assets. prepare_icons копіює їх у
hash-based icons/; ZIP використовує ту саму validation/staging/rollback транзакцію.

## Об’єднане оформлення та концентричні ряди — 2026-12-19

Appearance.js.effective об’єднує старі плоскі appearance з modeStyles[displayMode].
ShellRoot використовує цей результат, тому mode-specific GUI поля керують production
Sidebar/CircularPanel/CarouselView, а не лише preview. Appearance.set записує тільки
allowlisted ключі поточного режиму; спільна палітра/рамка/decorations не дублюються.
backend.validate перевіряє overrides та optional top-level stylePresets без втрати
pages/behavior. StylePresets.js зберігає лише копію appearance; preset CRUD не торкає
pins, per-item decorations чи keys. decorations.asset_refs обходить також snapshots,
тому наявна import/export/managed-copy транзакція переносить їхні assets.

CarouselView є LauncherKeyScope; autoFocus в runtime та explicit click focus у preview.
KeyMap.js обробляє Qt arrows/letters і Linux XKB scans25/38/39/40 без зміни Hyprland.
CarouselLayout.move розрізняє within/across group; shiftSlot забезпечує row/block wheel.
ringSlots пакує canonical cell stream у кутові блоки з lane indices, flush на separator
і padding виключно у UI. Усі lanes мають однаковий animated angle й окремі радіуси.
rings() обмежує effective lanes/pitch за доступним радіусом; жодного видалення items.
Рухомі separator стоять у центрі radial band, fixed boundary angles від cursor не залежать.
orbit центрується на0/width/height для крайових положень; hero() додає окремий inset/delta.
Native Region та renderer використовують ті самі координати без колишніх8px margins.

DecorationEditor має явні4 state tabs та tint CheckBox з palette для читабельності.
DecorativeImage визначає intrinsic aspect через bounded Image metadata й застосовує
Decoration.fit, DPR-aware loadImage і source-in. Preview та runtime мають той самий
центр; тест перевіряє координати й pixels несумірного SVG. Проміжні текстові шляхи
без PNG/SVG suffix не завантажуються з filesystem при кожному натисканні клавіші.

## Жорсткі прямокутні блоки — 2026-12-20

BlockCarousel.js є pure presentation module. blocks() вибирає fixed-height зрізи
канонічних рядків, додає localRow/localColumn/sourceIndex і padding без запису JSON.
Внутрішні перегородки отримують локальну позицію; boundary entries прив’язані до
проміжку перед/після блока. metrics() спільно задає cell/pitch/text gap/rectangle.
CarouselView Loader має block width/height, orbit translation і rotation(angle+90).
Дочірні AppIcon мають0 або -parentRotation залежно від carouselRotateIcons, тоді як
внутрішні лінії/текст лишаються частиною єдиного блока. Pairwise distances invariant.
Blocks.advance/move забезпечують whole-block wheel та visual keyboard selection.
Single-icon circle і linear views зберігають окреме представлення.

Appearance.effective завжди бере iconSize/cellSize/spacing/blockSpacing з canonical
shared keys; legacy modeStyles розміри збережені як дані, але не мають precedence.
Alias setter carouselIconSize/Spacing записує canonical shared keys. SharedGeometrySettings
є єдиною GUI-формою цих параметрів. Sidebar/GridEditor center icons усередині комірок.
Лінійний ряд враховує blockSpacing; GridLayout отримує cell-based pitch без зміни coords.

geometry() незалежно обчислює outer/inner radius та radial interpolation; diameter0/-1
зберігає auto/legacy radius fallback. Viewport caps фону не переписують config. Radius
діапазон не зменшує самі іконки. preferredSize використовується CircularPanel; input
ellipse/annulus envelope враховує і повний block diagonal, щоб icons поза фоном були
доступні. Angular offset впливає на блоки/звичайні межі, fixed arc boundaries незмінні.
Python validation і snapshot validation дозволяють ті самі поля, тому чинні save/ZIP/
backup/reinstall транзакції зберігають геометрію і всі старі дані.
