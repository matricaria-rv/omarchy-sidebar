# Історія змін

## Невипущені прямокутні блоки та спільна геометрія — 2026-12-20

- Багаторядна кругова карусель обертає цілі прямокутні блоки, без перепакування
  внутрішньої сітки. Sparse cells, padding та internal/boundary separators збережені.
- Незалежний icon rotation/counter-rotation; один animated cursor для цілих блоків.
- Спільні iconSize/cellSize/spacing/blockSpacing для всіх режимів і редактора;
  legacy per-mode sizes лишаються збереженими, але не перевизначають спільні.
- Незалежні outer/inner diameters, radial position%, angular offset, block gaps;
  UI, native mask, шаблони, validation та ZIP/reinstall roundtrip узгоджені.
- Додано rigid-distance/canonical-layout та production Qt regression probes.

## Невипущене доопрацювання локальної версії — 2026-12-19

- Чотири видимі вкладки декорацій, явний accent toggle, пропорційне центрування
  прямокутних SVG/PNG й узгоджений preview масштабу/зміщення.
- Власний focus scope каруселей, фізичний XKB WASD, навігація по/між рядами,
  wheel по рядах/кутових блоках. Concentric1–6 синхронних кілець із збереженням груп.
- Точний edge center, незалежні hero offsets, optional stationary arc boundaries;
  рухомі перегородки відцентровано по всій товщині концентричного поясу.
- Єдиний розділ Appearance/один mode selector, умовні форми, незалежні modeStyles.
- Іменовані appearance-only presets CRUD, validation, ZIP assets, reinstall tests.

## Невипущене коригування — 2026-12-19

- Єдиний hidden/open input lifecycle: mouse, wheel, keyboard одночасно, без modes.
- Disc/ring кругової каруселі з прозорими кутами й native input mask; крайові дуги180°.
- Радіальні перегородки за animated angle груп, optional icon rotation.
- Загальні та per-shortcut PNG/SVG фони4 станів, transform/opacity/original-accent/
  spin speed. Незмінні app icons; animation зупиняється hidden.
- Managed decoration assets у save/ZIP/import/reinstall, strict validation та rollback.
- Спільний редактор у Appearance/Properties, additive defaults без JSON rewrite load.

## Невипущене оновлення — 2026-12-19

- Shift+ЛКМ зберігає модифікатор на press до click; додано debug input trace.
- WASD, пробіл, дві осі wheel/trackpad з єдиним dominant-axis dispatch.
- Лінійна icon/row та кругова300°/90° каруселі у5 положеннях, finite/loop,
  центрування, збільшений selected icon/name, власні geometry/animation/background.
- Канонічні сторінки/комірки/декорації збережені; каруселі — похідна проєкція.
- Вісім розділів лівого меню, один редактор і один механізм ZIP/diagnostics.
- Additive schema1 defaults/validation, тести roundtrip/архіву та Qt input/projection.

## Невипущені виправлення — 2026-12-07

- Shift+клік/Return/Numpad Enter завжди обходить native focus, також у legacy focus mode.
- Додано optional repeatCommand у властивості desktop/folder/command: explicit
  new-window invocation, empty fallback, async UWSM/systemd без mutation pinned model.
- LauncherMouseArea/LauncherKeyScope спільні для production input і реальних QtTest
  modifier events; збережено arrows/pages/Esc, hover і running identity.
- Validation/save/reload та ZIP round trip підтримують поле. Повторні команди
  враховуються в export consent/import warning, не виконуються під час імпорту.

## 0.5.1 — 2026-12-01

- Running bar замінено повним фоном іконки; running/hover/keyboard selection
  відрізняються інтенсивністю й рамкою. Старі налаштування збережені.
- Текст перегородки більше не обрізається до малого gap: додаткова visual clearance,
  readable font, fractional text alignment без зміни saved position чи cells.
- Block spacing й auto boundaries діють в обох орієнтаціях; line length100% рахується
  від відповідної ширини/висоти блоку, без резерву під колишню running bar.
- Numeric wheel controls споживають подію, зберігають value bindings і не scroll-ять
  settings; explicit Flickable + mouse/touchpad X/Y wheel у main/editor, Shift pages.
- Виправлено підтверджений у локальному журналі Lua focus error для F10: IPC передає
  usingLua, CLI будує відповідний dispatcher. Native closed синхронізує visible;
  повторна активація не знищує відкриту чернетку.
- borderVisible окремий від borderWidth/borderColor; toggle не змінює padding/data.
- Додано Python/Node/offscreen регресії та ручний сценарій. Live Hyprland не тестувався.

## 0.5.0 — 2026-11-29 (функціональний обсяг підготовлено; live приймання очікується)

- Незалежний blockSpacing48px (0–128), спільна pixel geometry/extent/hit testing
  для runtime/editor/preview, межові лінії посередині проміжку. Логічні координати збережені.
- Native reactive window indicators: exact Desktop Entry ID/StartupWMClass/appId/
  class/initialClass, conservative ambiguity policy й manual windowClass. Presence
  не є process tracking. MRU/native/address вибір і підтвердження focus за address,
  Lua/legacy dispatch, три режими запуску (типово focus, Shift повторний launch).
- Розширено separator: line/lineText/text, шрифт/bold/alignment/gap, незалежні
  text/line color/opacity, горизонтальний текст на вертикальній межі, clipping/elide/
  tooltip без icon overlap. Preview пасивний, stable IDs/confirm/cancel збережені.
- Optional1–24 pages: CRUD, duplicate/reorder, confirm delete, move/copy елементів,
  initial/remember policy, canonical selection restore, PageUp/Down/Shift wheel/click.
  Для single page немає додаткового резерву, неактивні grids не створюються.
- Portable ZIP export/import із metadata/icons, preview/fingerprint/commands consent,
  limits/path/hash/type/SVG validation, stage/backup/rollback. Конфліктні imported
  keys/autostart не застосовуються; відсутні ярлики збережені й позначаються.
- Четверта вкладка Diagnostics: versions/state/theme/keys/uptime/restarts/errors,
  bounded очищений журнал/filter/copy/save, safe short/long test errors і clear.
  Confirmed restart використовує existing runtime та helper поза service cgroup.
- Icon catalog cache, identity index, folder availability TTL; active/in-bounds QML
  delegates, без frequent external hyprctl polling. Нових runtime dependencies немає.
- Збережено schema1/data/assets/Z/F10/Hyprland integration/installer/systemd/async launch.
  Виправлено hover conflict у placement preview та обмежено Settings error footer.
- Додано Python/Node/Qt offscreen регресії, V0_5_TESTING.md і документацію міграції.
  Користувач підтвердив основні краї/блоки v0.4.0; v0.5 live Hyprland не тестувався агентом.

## 0.4.0 — 2026-11-29 (підготовлено, очікує реального приймання Hyprland)

- Асинхронний запуск Desktop Entry/GIO, папок і команд: негайний launchId,
  незалежна session, watcher/reaping без timeout, stderr і exit status у журналі.
  UWSM/systemd ізоляцію збережено, підтверджені помилки повертаються через events.
- Компактний індикатор із hover-вікном, перегортанням, clear, dedup і лімітом50;
  режими indicator/full/log. Config poll не очищає повідомлення, pins не зсуваються.
- Native Omarchy Shell style має пріоритет над stale Waybar CSS: background,
  foreground-рамка (типово1px, регульована), accent hover/keyboard/auto lines/errors.
  Геометрія alpha/radius наслідується окремо, ручний режим і кольорові іконки збережені.
- Чотири краї, відповідні animation/input masks, full/grid/custom довжина й alignment,
  компактна activation zone з можливістю незалежного налаштування. Normal/zone0 лишилися.
- Чистий модуль блокової проєкції/inverse: квадратні блоки без повороту/дзеркала,
  padding неповного блоку, орієнтовані editor/navigation/wheel і mini preview.
- Користувацькі лінії переносяться з блоком; межові стають вертикальними.
  Похідні автоматичні межі налаштовуються/вимикаються, без дублювання й запису в JSON.
  Placement/move preview, stable IDs і видалення збережені.
- Адитивна schema1 міграція з backup перед записом. Pins/assets/координати/клавіші,
  робочі hl.bind, інсталятор і background runtime збережені.
- Додано Python/Node/offscreen регресії та V0_4_TESTING.md. Живі Layer Shell,
  UWSM/GIO, multi-monitor, scale й фізичні Z/F10 у цій сесії не тестувалися.

## 0.3.1 — 2026-11-28

- Спільне вікно Icon Picker: XDG/legacy roots, Inherits/hicolor, інші встановлені
  теми, категорії, пошук, дедуплікація розмірів, preview, double click/Apply, файл/reset.
  Окремий Python worker передає метадані пакетами; GridView віртуалізує async-зображення.
- Властивості перенесено ліворуч; SplitView з незалежним scroll зберігає висоту сітки.
- Перегородка створюється лише кліком між рядами; hover preview не входить до JSON.
  Esc/повторна кнопка скасовує. Переміщення використовує той самий режим.
- Виправлено stale model після видалення: стабільні ID, заміна масивів, вибір за ID,
  розширені hit zones, контекстне меню та кнопка видалення. Старі лінії мігруються
  в пам’яті й записуються лише при save. Координати іконок не змінюються.
- autoColor відділено від color; foreground теми спільний для preview/runtime,
  ручний колір не стирається, opacity застосовується окремо.
- Додано 9 Python-регресій і два offscreen QtTest сценарії з подіями миші/клавіатури.
  Жива сесія Hyprland не тестувалася. Installer, runtime та Z/F10 інтеграція збережені.

## 0.3.0 — 2026-11-27 (підготовлено, нові GUI-сценарії очікують ручного приймання)

- Додано folder: графічний вибір, ручний шлях, назва, стандартний файловий менеджер
  через GIO та повідомлення про недоступність. Файлові шляхи не виконуються через shell.
- Додано customIcon для програм/папок/команд: системне ім’я, PNG/SVG/JPG/JPEG,
  FileDialog, preview/reset. Копії за content hash зберігаються в config/icons й
  переживають оновлення та видалення встановленого коду. Ліміт 10 MiB.
- Додано незалежні separators з fractional position між рядами, довжиною, товщиною,
  прозорістю, кольором теми/ручним кольором та X offset. Типові 70% / 1 px / 40%.
  Без клітинок, ущільнення, pointer handlers чи keyboard focus.
- Додано контекстний редактор властивостей, кнопки папки/перегородки, вибір і preview
  ліній. Збереження повертає канонічні managed icon refs у чернетку.
- Адитивна міграція JSON version:1; старі дані, Z/F10, тема й параметри зберігаються.
  Робоча Hyprland-інтеграція та життєвий цикл не змінені. Додано перевірку наявності
  QtQuick.Dialogs і SVG plugin у залежностях встановлювача.
- Додано 12 Python-тестів нових типів/міграції/asset persistence, 5 navigation assertions
  і розширено production QML/backend smoke. Докладні результати — VALIDATION.md.

### Виправлення після v0.2.0, включені до v0.3.0

- Постійна реєстрація через hl.bind + hl.dsp.exec_cmd; legacy o.bind залишається
  сумісним для визначення власника та міграції. Типова пара нових встановлень:
  SUPER+ALT+Z для панелі, SUPER+ALT+F10 для налаштувань. Існуючі keys без явних
  overrides не змінюються. F10 обрано користувачем після реальної перевірки.
- Додано тест міграції старої пари на Z/F10, виконання збереженого Lua у свіжому
  стані та повторного встановлення зі збереженням pins/appearance/сторонньої прив’язки.
  --no-integrate з overrides клавіш відхиляється для збереження узгодженості JSON/Lua.
- Діагностовано конфлікт SUPER+ALT+SHIFT+Z з XKB grp:alt_shift_toggle через
  відтворення у libxkbcommon; інсталятор і doctor пояснюють конфлікт розкладки.
  Клавіші Sidebar та системне перемикання розкладки автоматично не змінюються.
- Усі керівні IPC-запити журналюються на стороні CLI та QML; settings повертає
  результат показу, а runtime активує точне вікно свого PID й перевіряє activewindow.
  Повторний settings зберігає чернетку, знімає minimized і переходить до його workspace.
- Поля гарячих клавіш розширено; додано діагностику доказів власності Lua-прив’язок
  та регресію переходу --no-integrate → два звичайних встановлення зі збереженням JSON.
- Виправлено повторне встановлення з Lua-прив’язками Hyprland 0.56.2 (__lua).
  Власник визначається за встановленими файлами, позначеним підключенням, збереженими
  клавішами, точними командами та унікальною активною парою, без залежності від ID
  callback. Старі описи підтримуються; нові містять окрему мітку дії.
  Додано 15 регресійних тестів, зокрема два послідовні встановлення зі збереженням JSON.
- Підсвітка іконки спільна для наведення мишки та клавіатурного вибору; додано
  плавну анімацію прозорості 120 мс без зміни вибраної клітинки при hover.

## 0.2.0 — 2026-11-27

- start відокремлено від термінала: transient systemd user service з передаванням
  Hyprland environment або явний setsid fallback, спільне блокування дублів.
- Додано restart, logs/--follow, foreground, version і runtime-дані doctor/status.
- Постійний журнал із ротацією, PID, кодом/сигналом завершення та stderr;
  Quickshell не перезапускається автоматично й не приховує failure циклом.
- BackendSession відновлює Python максимум тричі, має backoff 1/2/4 s, watchdog 45 s
  і обмежену чергу. Незавершені save/launch не повторюються.
- Приховування лишається зміною стану; додано offscreen idle/hidden lifetime test.
- Overlay переведено на Normal + exclusiveZone=0 для врахування верхньої панелі
  без власної reserved zone або жорстко заданої висоти Waybar.
- Виправлено шлях сучасної теми Omarchy в XDG_STATE_HOME; додано bar style і простий
  Waybar CSS reader, followBarStyle з поверненням збережених manual opacity/radius.
- Розширено точне розпізнавання власних старих binding-команд, PATH і UWSM обгорток.
- Збережено sparse grid, кольорові іконки, користувацькі pins/keys і JSON schema v1.
- Додано тести supervisor/service command, restart/dedup/logging, style/migration і
  bounded backend recovery. Причина попереднього випадкового завершення не встановлена;
  нова геометрія й systemd integration очікують реального графічного приймання.

## Виправлення першого реального тесту — 2026-11-27

- Замінено Qt.resolvedUrl зовнішнього backend на Quickshell.shellPath у BackendProcess.qml.
- Додано окремий AppId org.omarchy.Sidebar; дизайн і основна поведінка панелі не змінені.
- Конфлікти комбінацій показують dispatcher/arg; додано read-only --suggest-shortcuts
  та явні --toggle-key/--settings-key без unbind чи автоматичного вибору заміни.
- Встановлення публікує запускник після інтеграції й JSON, повертає snapshots при відмові;
  старі успішні й часткові інсталяції не видаляються при конфлікті оновлення.
- Додано регресійні тести транзакції, шляхів, повторного запуску та інструкцію RETEST.md.

## Аудит перед першим ручним тестом — 2026-11-26

- Виправлено таймери між моніторами, захист клавіатурного режиму, стан backend і приховану анімацію.
- Додано прокручування широкої сітки й відновлення вибору за координатами.
- Збереження зовнішнього вигляду/таймерів більше не перезавантажує Hyprland.
- JSON, прив’язки й installed marker відновлюються разом при помилці запису/валідації.
- Посилено валідацію структури JSON, кольорів і семантично однакових комбінацій.
- Додано preflight, version checks, захист чужих/зламаних symlink, backup встановленого коду.
- Додано read-only doctor, справжній тест GIO без GUI, QML↔Python smoke.
- Пройдено 30 Python-тестів, 12 перевірок навігації, два offscreen smoke-сценарії;
  qmllint у строгому режимі, bash -n, py_compile та luac -p.
- Оновлено статус GitHub за підтвердженням користувача; додано AUDIT.md і FIRST_RUN.md.
- Фокус, Layer Shell, реальний Drag/Drop, fullscreen та multi-monitor очікують ручного тесту.

## Після початкового коміту

- Повторно перевірено GitHub CLI після авторизації користувача romahkyc-spec.
- Спроба створення приватного репозиторію заблокована мережевою ізоляцією агента.
- Оновлено статус і команди публікації; повторна авторизація не потрібна через цю помилку.

## 0.1.0 — 2026-11-26 (початкова реалізація, очікує графічного приймання)

- Створено Quickshell/QML панель праворуч із Layer Shell Overlay та input mask.
- Додано мишачий/клавіатурний режими, таймери, анімацію та fullscreen guard.
- Додано розріджену сітку 3×12 і напрямлену навігацію через зайняті клітинки.
- Додано три вкладки налаштувань, .desktop список, Drag/Drop, власні команди.
- Додано JSON v1, валідацію, атомарне збереження та backup.
- Додано тему Omarchy та ручні кольори, запуск .desktop через GIO.
- Додано Lua/.conf інтеграцію, перевірку конфліктів, rollback, install/uninstall.
- Створено українську документацію, backend/навігаційні тести та QML smoke test.
- GitHub публікацію і повне графічне приймання залишено відкритими через середовище.
