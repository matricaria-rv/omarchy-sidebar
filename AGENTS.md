# Інструкції для агентів

## Контекст

Це Omarchy Sidebar v0.5.1: незалежний Quickshell/QML launcher для Hyprland.
Перед роботою прочитайте README.md, PROJECT_SPEC.md, ARCHITECTURE.md,
VALIDATION.md, AUDIT.md, V0_2_TESTING.md і ROADMAP.md. FIRST_RUN/RETEST описують історію v0.1. Основна документація українською, код та файли англійською.
Нові сценарії папок/іконок/перегородок — V0_3_TESTING.md.
Редактор/Icon Picker — V0_3_1_TESTING.md.
Не замінюйте Quickshell іншою технологією без прямої вказівки користувача.

## Інваріанти

- Не редагувати /usr/share/omarchy та базові компоненти робочого столу.
- Будь-яка інтеграція лише через користувацькі конфігурації; backup перед зміною.
- Не перезаписувати чужі комбінації/запускники. Відхиляти конфлікти з поясненням.
- Для __lua не довіряти окремо callback ID чи description: потрібні installed marker,
  позначене підключення, збережені клавіші, точні власні команди й унікальна live-пара.
  Не викликати opaque callbacks через eval/debug registry. Зберігати regression fixture
  Hyprland 0.56.2; тест перевстановлення має моделювати зміну ID після reload.
- Інсталятор і видалення мають бути повторюваними та зберігати дані користувача.
- Координати іконок незалежні від порядку масиву, видалення не ущільнює сітку.
- Одна сторінка v0.1, але формат pages потрібно зберегти для майбутніх міграцій.
- Єдиний PanelSession hidden/open: всі пристрої працюють разом; keyboard focus
  лише на відкритій активній поверхні, незалежно від джерела відкриття.
- Не резервувати простору для панелі. Не створювати невидимий щит для всього екрана.
- Не додавати секрети, конфіг користувача, персональні desktop entries чи логи у Git.
- Не припускати, що статичний qmllint підтвердив Layer Shell runtime.
- Separator зберігати в page.separators, ніколи в items/клітинках. Не додавати
  click/keyboard handlers на runtime-лінії; нові види не мають змінювати індекси запуску.
- Folder відкривати як локальний URI через GIO/application scope, без shell.
  Не percent-decode сирі шляхи: %/#/? можуть бути буквальними частинами назви.
- Іконки імпортувати при save до ROOT/icons; install/uninstall не видаляють копії.
  icon — стандартна, customIcon — override. Після save приймати канонічні icon refs.
- Зберігати JSON version:1. Старий config без нових необов’язкових полів не
  переписувати при load і не мігрувати keys/appearance через додавання нових типів.
- Вибирати/видаляти перегородки за id, не індексом. Моделі JS-масивів замінювати
  новими slice/filter, щоб Repeater отримував повідомлення. Preview — лише UI-стан;
  Esc не змінює дані, autoColor не стирає color.
- Icon Picker повертає лише рядок override; власник змінює оригінальну чернетку.
  var-аргументи QML сигналів можуть копіювати map, втрачаючи зв’язок з оригіналом.

## Робочий процес

Перевіряйте актуальні офіційні API Quickshell/Hyprland до зміни інтеграції.
Системна Omarchy може використовувати Lua або .conf — не покладайтеся на стару wiki.
Звіряйте встановлені qmltypes; не використовуйте QtQuick Item.state для controller.
Не запускайте застосунок від root. Не запускайте install/uninstall на справжньому HOME
у звичайному автоматичному тесті — використовуйте тимчасовий HOME/XDG_CONFIG_HOME.

Після зміни логіки виконайте scripts/check.sh. Для налаштувань —
scripts/smoke-settings.sh, а для редактора/Picker також probes editor-input-smoke та
icon-picker-smoke цієї команди; для протоколу QML↔Python — scripts/smoke-backend.sh;
для відновлення/тайм-аутів — scripts/smoke-session.sh. QtTest/Node.js — лише dev dependencies. Для змін інтеграції
додайте сценарій rollback/idempotence. Для QML перевіряйте необхідні UI сценарії вручну,
якщо доступний композитор; інакше явно зазначте обмеження.
Після редагування реальної конфігурації Hyprland: hyprctl reload та configerrors.

Не позначайте roadmap-вимогу завершеною без доказу. Оновлюйте CHANGELOG і VALIDATION
за результатами перевірок. Не стверджуйте, що GitHub або ChatGPT Projects синхронізовано,
якщо це не було фактично зроблено. Початковий коміт використовує технічну локальну email
адресу; перед публічним релізом користувач може вибрати власний Git identity.

Команда scripts/omarchy-sidebar doctor є read-only. Не плутайте проходження
offscreen smoke з роботою Wayland input mask чи справжніми подіями Drag/Drop.
Стан GitHub: приватний репозиторій опубліковано користувачем і надано доступ ChatGPT;
не запускайте repo create повторно. Результат push кожного нового коміту перевіряйте окремо.

Для зовнішнього Python-компонента використовуйте BackendProcess.qml і Quickshell.shellPath,
не Qt.resolvedUrl: зовнішні QML URL можуть бути qs-blackhole. Smoke має використовувати
production-компонент. Не публікуйте новий запускник до завершення транзакції встановлення.
Типові конфліктні hotkeys не замінюйте мовчки; пропонуйте live-перевірені пари та явні прапорці.

Інваріанти v0.2: native Normal + exclusiveZone=0, без hardcoded bar height. Hidden
не завершує процес. Default start — user service / detached supervisor, не exec qs у
терміналі; flock один на користувача. Не вмикати нескінченний Restart=always.
Backend має finite retry budget, watchdog і не replay save/launch. Журнал лишається
після failure. Не вбивати всю Quickshell/Omarchy сесію через pkill.
Зберігати schema version:1, pins і обрані keys. Нові параметри не стирають старих.
Поточний вибір користувача — SUPER+ALT+Z / SUPER+ALT+F10. Не повертати SHIFT+Z
при оновленні. Нові інсталяції використовують цю пару; інші збережені keys не
мігрувати мовчки. Генерувати hl.bind + hl.dsp.exec_cmd; впізнавати legacy o.bind.
Не обходити конфлікт тимчасової eval-прив’язки за її ID: потрібен перехід на
збережену конфігурацію з live-перевіркою. --no-integrate не має змінювати keys.
XKB grp:alt_shift_toggle може споживати ALT/SHIFT; binds JSON сам по собі не
підтверджує спрацьовування фізичної комбінації. Не переписувати input.lua мовчки.
IPC settings має підтверджувати показ і фокус точного власного клієнта, зберігати
відкриту чернетку. Успішний dispatch без перевірки activewindow не є доказом фокусу.
Тема поточного Omarchy розташована в XDG_STATE_HOME/omarchy/current/theme;
підтримувати legacy config path та наявний Waybar CSS, без редагування їхніх файлів.

## Інваріанти v0.4.0

- Канонічні row/column завжди вертикальні; GridLayout.js є єдиною проєкцією,
  inverse потрібен для редактора. Не транспонувати JSON і не ущільнювати padding.
- Авто-перегородки — похідний UI-стан, не JSON. Власні межові лінії прибирають
  відповідну автоматичну. Автоматичний колір — theme.accent, manual color зберігати.
- Native shell theme має пріоритет над застарілим Waybar CSS. Рамка foreground,
  товщина окрема (типово 1 px). Не hardcode кольори активної теми чи висоту bar.
- launch ack означає прийнятий процес, не гарантований успіх програми. launching.py
  не чекає в backend request, reaps у thread без timeout, не replay launch.
  Не прив’язувати stderr програми до PIPE, що зламається після зупинки backend.
- Активні помилки ErrorStore не очищати звичайним load/save. Dedup/cap/clear
  не видаляють журнал. ErrorIndicator не займає клітинок і не перекриває їх.
- Після змін запуску перевіряти test_v04; після QML — також errors-smoke.
  V0_4_TESTING.md відрізняє offscreen від живого Layer Shell приймання.

## Інваріанти v0.5.0

- Перед змінами прочитати також V0_5_TESTING.md. Користувач підтвердив основні
  чотири краї/блоки v0.4, але error UI та весь v0.5 ще потребують live приймання.
- blockSpacing — pixel-only gap між блоками, default48/0–128, не spacing і не
  зміна project/unproject. GridLayout.pixel/extent/separator/gaps спільні для views.
- Active windows лише з native model, exact conservative identity ownership,
  manual windowClass override, без title matching чи frequent external hyprctl.
  MRU sort тільки для activation; indicators не залежать від focus history.
- Не replay focus як запуск програми. Перевіряти activeToplevel, Lua/legacy dialect,
  race закритого вікна та Shift policy. Тестова manager injectable, production native.
- Pages мають independent items/separators; обійти всі pages при validate/import/export/
  prepare_icons. Ніколи не обрізати pins через shrink. Runtime delegates тільки active
  page/in-bounds; selection пам’ятати за cell. Single page reserve=0.
- PageSwitcher не бере keyboard focus. Page change скидає viewport/reveals selection.
  Session ID — окремий session.json, не часті записи всього config.
- Separator text/line opacity незалежні, текст не повертається й не накриває icons.
  Лише пасивний hover для tooltip дозволений у runtime. Preview allowHover=false:
  інакше hover витісняє gap MouseArea й може зламати placement/move.
- Archive validation перед будь-яким записом: bounds/paths/types/hash/schema/fingerprint.
  Ніколи extractall чи execute archive commands. Нові hash assets immutable, rollback
  видаляє тільки створені ним файли, старі assets/backups не чистити автоматично.
- Не додавати raw logs/env/commands у diagnostics. GUI log — bounded allowlist.
  Export custom commands вимагає окремого consent/includeCommands=true: у них
  можуть бути literal user secrets, не обіцяти автоматичного їх виявлення/видалення.
- Restart helper має пережити stop основного service cgroup й використовувати
  existing runtime/flock. Немає нескінченних restart чи нового supervisor.
- Додатково до check.sh запускати v05-smoke, усі попередні input/picker/errors/backend/
  session probes. tests/v05.cjs містить незалежні geometry/matching/pages тести.
  ZIP тестувати в temporary HOME, включно з corrupt/traversal/symlink/FIFO/rollback.


## Patch v0.5.1

- Measure/pixel/extent/separator/gaps повинні отримувати ті самі page.separators;
  block spacing працює в обох орієнтаціях. Немає зміни canonical coordinates.
- Text rows резервують visual space; не повертати старе clip-to-small-gap.
- RunningIndicator — повний background; не повертати strip/tail чи стирати legacy values.
- Numeric wheel має приймати event і зберігати QML value binding; root/editor використовують
  explicit Flickable. Shift wheel залишається page switch, не content scroll.
- F10 IPC передає usingLua. Не припускати legacy focuswindow для Lua manager;
  focus success — exact address confirmation, а не лише dispatcher exit0.
- Після змін запускати також v051-smoke і tests/v051.cjs; border toggle не стирає color/width.


## Shift launch

- Shift завжди обходить activation, включно з legacy focus mode. Optional repeatCommand
  застосовується лише до transient command payload; pinned item не змінювати.
- Не вгадувати --new-window для довільних програм. Порожнє поле — normal launcher;
  це не гарантія нового вікна single-instance app без її власного прапорця.
- Repeat overrides також є custom commands для ZIP consent/import warnings.
- Після змін input/router виконувати `scripts/smoke-settings.sh launch-input-smoke`:
  це production mouse/key components із справжніми QtTest Shift events.

## Інваріанти каруселей

- CarouselLayout.js є presentation-only; не компактувати holes або canonical rows.
- Не використовуйте Array.flatMap у production QML JS: локальний QV4 його не підтримує.
- Shift latch скидається після click/cancel, не після release; regression має early
  Shift release та наступний plain click. Mouse/key route використовують один launch.
- CircularPanel не повинен створювати другий keyboard grab поруч із Sidebar.
- Перевіряти tests/carousel.cjs, test_carousel.py та carousel-smoke; navigation/menu
  tests мають враховувати7 розділів. Повне live приймання — CAROUSEL_TESTING.md.

## Коригування каруселей і декорації

- Circle/ring Canvas і native Region маска мають використовувати ту саму orbit/
  innerRadius/outerRadius. Прозорі кути не повинні блокувати інші вікна; ring центр
  пропускає кліки крім hero/name/footer. Live перевірка обов’язкова перед її заявою.
- Радіальні лінії отримують той самий angle/cursor, що групи; текст не обертати.
- Decorations — окрема optional map, не customIcon; всі посилання в усіх pages,
  включно з disabled overrides, копіювати/export/import через decorations.asset_refs.
- Валідація decorations.py перед записом; PNG/SVG перевіряти тим самим ZIP checker.
  Не дозволяти зовнішні SVG ресурси/скрипти або непереносні refs у ZIP.
- DecorationEditor змінює чернетку, не runtime pin; локальні enabled states мають
  пріоритет, absent успадковує, empty image означає стандартний фон.
- Spin не має працювати в hidden. Canvas image sourceSize має враховувати DPR,
  фарбування source-in зберігає alpha. Не додавати ShaderEffect-only fallback без
  тестів software renderer. decoration-smoke перевіряє pixels/input/priority/spin.
- Новий backend module також копіювати у smoke-backend.sh sandbox fixture.

## Об’єднане оформлення/концентричні каруселі

- Appearance.js.effective використовується production controller та preview однаково;
  нові mode-specific поля додавати в JS/Python allowlists. Legacy flat keys не стирати.
- StylePresets тільки appearance, не pages/behavior/items. Asset traversal має включати
  усі snapshots, навіть неактивні/disabled. Не зберігати команд чи environment у preset.
- CarouselView має власний LauncherKeyScope; preview autoFocus=false до кліку, щоб
  не красти клавіші у форм. WASD фізичні scans Linux/XKB; arrows/QtTest fallback зберегти.
- Concentric padding не потрапляє в JSON. Separator flush не змішує сусідні групи.
  Fixed arc angles не залежать від cursor; rotating lines центрувати в radial band.
- Decoration.fit зберігає aspect/center, popup state tabs мають записувати різні maps.
- Додатково виконати appearance-smoke, tests/appearance.cjs та test_appearance.py;
  QtTest wheel/tabs/tint перевіряє реальні GUI bindings. Для кількох Qt windows
  активувати правильне тестове window; forceActiveFocus сам по собі його не активує.

## Прямокутні блоки та спільна геометрія

- Runtime multi-row circle використовує BlockCarousel.blocks, не ringSlots. Не
  перепаковувати cells за кількістю кілець: зберігати canonical rows/columns/holes.
- Loader блока виконує єдиний rotation/translation. Internal separators/text
  обертаються як частина блока; radial boundary labels лишаються upright. Іконки
  компенсують лише rotation блока при вимкненому carouselRotateIcons.
- Shared sizes мають precedence над legacy per-mode sizes у Appearance.effective.
  Не видаляти legacy JSON keys. Cell geometry й icon artwork — різні розміри.
- Outer/inner diameters і radial interpolation незалежні; mask envelope включає
  bounds блоків поза фоном. Не приховувати невдалу геометрію автоматичним shrink icons.
- Виконувати tests/blocks.cjs, test_block_geometry.py та blocks-smoke, включно з
  pairwise pixel distances/rotation flags. Qt binding transitions мають guards для
  legacy slots без before/after/separators. Перед push звірити remote й Git state.
