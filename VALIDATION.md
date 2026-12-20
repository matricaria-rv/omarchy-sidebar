# Перевірки Omarchy Sidebar

## Прямокутні блоки та незалежна геометрія — 2026-12-20

- `scripts/check.sh`: **157 Python-тестів**, Node navigation/layout/v05/v051/carousel/
  appearance/decorations плюс **450** нових rectangular sparse/padding cases. Bash/
  Python syntax та строгий qmllint пройшли, лише Info про динамічний PanelWindow backend.
- Нові4 Python-тести перевіряють read-only legacy load, збереження старих per-mode
  keys, нові shared/diameter/radial/angular поля, snapshot/JSON/ZIP roundtrip, bounds/
  cross-diameter validation без запису при помилці та integrated reinstall2× без втрати
  pins/separators/keys/templates.
- `blocks-smoke`: production CarouselView/BlockCarousel, actual mapped pixel distances
  у rotated blocks, cells/holes/internal/boundary separator membership, whole-block
  navigation, icon world rotation on/off, diameter/position/angle, shared sizes у
  linear/circular та unchanged source JSON. `BLOCKS_SMOKE_OK`.
- PNG із synthetic fixture візуально оглянуто: верхній3×2 sparse блок і повернутий
  блок праворуч мають внутрішню сітку та свої лінії/заголовки. Рухомі заголовки
  обертаються з блоком; artwork може залишатися upright. Snapshot не у Git.
- Пройшли appearance, carousel, settings, decoration, editor-input, picker, errors,
  v05/v051, launch-input Qt probes, backend bridge4 варіанти, session recovery/circuit/
  hidden. У фінальних UI logs немає TypeError/ReferenceError/Binding loop/Unable to assign.
  Усунуто transient binding error при перемиканні legacy slots без before/after.
- Нові GUI поля мають одну групу shared sizes; legacy carousel size поля не стираються,
  але canonical sizes мають precedence. Властивості separator лишаються спільними.
- `hyprctl -j version`: `Couldn't set socket timeout (2)`. Native Hyprland/layer masks,
  monitor scaling, reserved space, фізичні input та довгий idle не перевірені графічно;
  сценарії у CAROUSEL_TESTING.md. Реальний config/Hyprland/service не змінювалися.
- За навмисно малого кола/великого блока чи крайніх радіальних значень можливе
  накладання/viewport clipping. Розміри іконок не зменшуються приховано, JSON items
  збережені; ці випадки описані як геометричне обмеження, а не «успішний» layout.

## Інтеграція параметрів оформлення та рядів — 2026-12-19

- `scripts/check.sh`: **153 Python-тести**, syntax checks, строгий qmllint (лише
  PanelWindow Info), усі попередні Node suites, нові **1080** concentric/sparse
  layouts, напрямки row/WASD, edge centers, mode maps та preset CRUD.
- Нові5 Python-тестів: старий JSON читається без запису; legacy fallback збережений;
  mode override allowlist/ranges; валідні appearance-only snapshots; snapshots assets
  у save/ZIP/import; повторне інтегроване встановлення2× без зміни pins/keys/profiles.
- `appearance-smoke` працює з production Settings/DecorationEditor/StylePresetEditor/
  CarouselSettings/CarouselView. QtTest натискає кожну з4 tabs, вводить image у
  TextField, перемикає tint CheckBox; окремі maps справді змінюються. Реальні wheel
  events у spin fields змінюють linear iconSize, circularRows і heroOffsetX через
  modeStyles та effective runtime appearance. Перевірено умовну видимість полів.
- Той самий probe перевіряє named preset create/save/load/rename/remove, незмінність
  pages/items; actual WASD keys у linear row/concentric, row wheel, independent mode
  values, stationary angles, точний right edge та offset лише hero. Звичайні лінії
  геометрично відцентровано по всьому radial band. Snapshot з fixture візуально
  оглянуто; до Git не доданий.
- `decoration-smoke` додатково перевіряє nonsquare SVG aspect/letterbox й alpha pixels,
  однаковий центр декоративного Loader та іконки, попередні tint/priority/spin/input
  регресії. PNG/SVG rotation/opacity виходять із тих самих production components.
- Пройшли settings7 sections, carousel5 positions, editor-input, picker, errors,
  launch-input, v05/v051, backend bridge4 layouts та recovery/circuit/hidden session.
  Фінальні probe logs без Binding loop/ReferenceError/TypeError/Unable to assign.
- `hyprctl -j version` повернув `Couldn't set socket timeout (2)`. **Живий Hyprland
  недоступний**: native layer focus/фізичний WASD, reserved-edge placement, маски,
  monitor scaling/hotplug і compositor blur залишаються ручними. Qt integration
  перевірена offscreen; це не заява про перевірку фізичної панелі.
- Реальна конфігурація користувача/Hyprland/service не змінювалася. Ручні сценарії
  розширено в CAROUSEL_TESTING.md. Installer/IPC/async launcher не переписувалися.

## Коригування вводу, круглої каруселі та фонів — 2026-12-19

- `scripts/check.sh`: **148 Python-тестів**, Node navigation/grid/v05/v051,
 960 icon/row carousel layouts,20 decoration inheritance/override cases, Bash/Python
 syntax та строгий qmllint. Лише дозволений Info про PanelWindow backend.
- Нові8 Python-тестів: read-only default migration; decorations не змінює app icon/
 coordinates; bounds/type/NaN/Inf/remote/jpg rejection; managed PNG/SVG; ZIP restore
 включно з вимкненими overrides; missing/nonportable/unsafe SVG refusal; transactional
 rollback JSON/assets; повторне інтегроване встановлення2× з незмінними keys/assets.
- `decoration-smoke`: production PanelSession/LauncherKeyScope/LauncherMouseArea/
 CarouselWheelHandler перевірені справжніми QtTest mouse→keys→wheel та open→mouse→keys.
 Є тільки mode open/hidden; Escape закриває. Це Qt offscreen, не доказ native focus.
- Той самий probe перевіряє actual Canvas pixels: alpha0 SVG corner і ring hole/
 exterior, непрозорий ring band/disc center, accent source-in RGB зі збереженням alpha;
 чотири стани, індивідуальний editor/priority/reset без зміни customIcon/coordinates;
 radial line90°, spin running та повна зупинка після animationsEnabled=false.
- PNG з fixture assets оглянуто візуально; sourceSize/DPR запобігає пікселізації SVG.
 Ефекти працюють software renderer, без Qt5Compat/ShaderEffect залежності. Snapshot
 з /tmp не додано до Git і не містить користувацьких даних.
- Пройшли carousel (5 positions із180° edges), settings (8 sections), launch-input,
 editor-input, icon-picker, errors, v05/v051, backend bridge4 variants, session
 recovery/circuit/hidden probes. Smoke backend fixture спершу не містив нового
 Python модуля; його додано й повну bridge-перевірку повторено успішно.
- Фінальні QML probe logs без Binding loop/ReferenceError/TypeError/Unable to assign.
 Offscreen IPC/masks і missing system icons — очікувані обмеження.
- Реальний HOME/config/Hyprland/service не змінювалися. Native ellipse/annulus mask,
 Exclusive focus після наведення, blur, reserved panels, actual edge rendering,
 DPI/hotplug і тривалий idle потребують CAROUSEL_TESTING.md; **Hyprland графічно
 не тестувався**. Оновлений installer regression не підміняє реальне перевстановлення.

## Каруселі та керування — 2026-12-19

- `scripts/check.sh`: **140 Python-тестів**, Bash/Python syntax, Node navigation,
  GridLayout/v05/v051 та нові **960** sparse icon/row layouts пройшли. Строгий
  qmllint пройшов; лише Info про динамічний PanelWindow backend (дві поверхні).
- Нові Python-тести: read-only load старого JSON із default grid, перемикання
  grid/linear/circular без змін pages/behavior, save/load/backup, enum/range/type
  відмови без запису, ZIP roundtrip нових параметрів і незмінних shortcuts.
- `launch-input-smoke`: реальні QtTest Shift press → release без Shift → click,
  наступний plain click без витоку latch; WASD, Space/Shift Space і попередні
  Enter/numpad/mouse маршрути. Жодної справжньої програми не запускалося.
- `carousel-smoke`: X/Y wheel, Shift pages, finite/loop end, animated centering,
  icon/row units, horizontal side,5 circular positions, hero/selected identity,
  click/repeat dispatch, empty page й незмінність source items/separators.
  Виявлений QV4 flatMap TypeError виправлено через reduce/concat.
- `settings-smoke` відвідав усі8 секцій без зміни чернетки. Пройшли editor-input
  (із новим розташуванням кнопки перегородки), Icon Picker, errors, v05, v051,
  backend bridge4 variants та session recovery/circuit/hidden probes.
- У фінальних probe logs немає Binding loop, ReferenceError, TypeError або
  Unable to assign. Headless IPC/masks та відсутні системні іконки лишаються
  очікуваними обмеженнями. Тестовий локальний PNG кругової каруселі візуально
  оглянуто: центральна назва/збільшена іконка та header видимі; довгі заголовки
  скорочуються у slot і мають tooltip. PNG містить тільки fixture, не входить у Git.
- Реальний config, інтеграція Hyprland та service не редагувалися; встановлювач
  не змінено. Тести idempotent reinstall і timeout regression лишилися у check.sh.
- **Живий Hyprland не тестувався**: фізичний Shift+ЛКМ, layers/input regions,
  compositor focus, reserved panels, scaling/multi-monitor, trackpad comfort та
  тривалий idle потребують CAROUSEL_TESTING.md. Offscreen перевірки не доводять
  фактичне створення нового вікна Chrome (для цього потрібна repeatCommand).

## Shift-запуск — 2026-12-07 (виправлення v0.5.1)

- `scripts/check.sh`: **137 Python-тестів**, Node navigation/layout/v05/v051,
  Bash/Python syntax та строгий qmllint пройшли. Залишено лише дозволений
  Info про PanelWindow; це не перевірка Layer Shell.
- Нові 6 Python-тестів перевіряють optional repeatCommand, save/load/очищення,
  відмову без зміни JSON для некоректних значень, асинхронний UWSM launch,
  реальну нешкідливу команду з Unicode/пробілами/спецсимволами,
  незмінність desktop launch та ZIP consent/roundtrip без виконання команд.
- `scripts/smoke-settings.sh launch-input-smoke`: `SHIFT_LAUNCH_SMOKE_OK`.
  Справжні QtTest mouse/key events на production LauncherMouseArea/LauncherKeyScope:
  click/Enter активують знайдене вікно, Shift+click/Return/numpad Enter формують
  repeat payload; legacy focus теж обходиться. Перевірено введення/очищення поля
  ItemEditor, fallback Desktop Entry, незмінність pinned identity/coordinates та
  matching для running indicator; arrows/PageDown/Esc залишаються робочими.
- Повторно пройшли settings, editor-input, icon-picker, errors, v05 та v051
  offscreen probes, backend bridge (4 варіанти), recovery/circuit/hidden session.
  У логах probes немає Binding loop/ReferenceError/TypeError/Unable to assign.
- Реальний JSON користувача валідовано read-only: сторінки та збережені параметри
  збережені, байти файла не змінювалися. Встановлювач/Hyprland/systemd не змінені;
  регресійні тести повторного встановлення входять до check.sh.
- Chrome та живий Hyprland не запускалися/не тестувалися. Offscreen не підтверджує
  фізичні hotkeys, focus compositor чи фактичне створення нового вікна Chrome.
  Без repeatCommand звичайний launcher може сам активувати single-instance програму.

### Ручна перевірка Shift після оновлення

1. Відкрийте налаштування через SUPER+ALT+F10. Виберіть Chrome, у властивостях
   задайте «Команда для Shift-запуску»: `google-chrome-stable --new-window`, збережіть.
2. Із відкритим Chrome звичайні click/Enter мають активувати наявне вікно;
   Shift+click, Shift+Enter та Shift+numpad Enter — відкрити нове вікно.
3. Перевірте running highlight, координати/іконку ярлика, повторний звичайний click
   і активацію з іншого workspace. Перевірте збереження поля після перезапуску.
4. Очистьте поле й збережіть: Shift передає звичайний Desktop Entry запускнику,
   подальша single-instance поведінка визначається програмою.
5. За бажанням задайте неіснуючу команду й перевірте справжню помилку через
   компактний індикатор/журнал, потім поверніть правильне значення.

## v0.5.1 — 2026-12-01

- Пройшли **131 Python-тест**,17 navigation assertions,63 960 reversible cells,
  12 870 попередніх pixel cases та22 968 нових cases для vertical blocks/auto lines,
  full100% dimensions/readable text bounds. Bash/Python syntax і строгий qmllint
  пройшли, лише дозволений Info PanelWindow.
- Пройшли Settings, editor-input, Icon Picker, errors, v05, **v051** Qt offscreen
  probes; production backend bridge (4 layouts/config combinations) та recovery/
  circuit/hidden session probes. У фінальних UI probes немає Binding loop,
  ReferenceError, TypeError чи Unable to assign. Missing host icons/unsupported
  masks/недоступний IPC в offscreen — відомі diagnostics, не live Wayland proof.
- v051-smoke надсилає справжні QtTest wheel events: numeric value changes і source
  bindings, no parent scroll на min/max, normal X/Y horizontal scroll, vertical
  scroll regression, Shift page без scroll; running/hover/keyboard background states.
- Header Text.visible/paintedWidth/height перевірені. Створено й візуально оглянуто
  offscreen PNG: український заголовок видимий між mock icons, без перекриття.
  Snapshot містить лише synthetic fixture, не користувацькі дані; у Git не додається.
- Повторне відкриття перевірено після симульованого public closed signal та real
  offscreen hide/remap; minimized restore/reused draft збережені. Це не фізичний
  F10 або справжній compositor-close test. Python перевіряє повторний Lua focus за
  точним address і native-mode propagation через IPC, legacy regressions збережені.
- У локальному runtime journal підтверджено причину F10: Lua manager відхиляв
  `focuswindow address:...` із parsing error. Виправлено dispatcher за usingLua,
  не змінюючи binding. Live `hyprctl -j version` тут досі недоступний (socket timeout).
- Border on/off save/reload зберігає width/color/pins/legacy indicator fields.
  Read-only migration реального JSON пройшла: всі старі поля/items/separators
  збережено, файл не змінювався. Backup залишається перед першим persistent save.
- Test setup тепер явно ізолює OMARCHY_SIDEBAR_SERVICE=0 від середовища agent;
  service-mode tests вмикають його самі. Production service/installer не змінені.
- Ручне приймання: V0_5_1_TESTING.md (4 edges, scale/trackpad, F10 на інших
  workspaces, typography, border), живий Hyprland агентом не тестувався.


## v0.5.0 — 2026-11-29

### Статус і межі

Користувач повідомив про успішне основне ручне приймання v0.4.0: панель, сторони
та блоки працюють. Окреме приймання нового error UI ще потрібне. Це свідчення
користувача про v0.4, а не результат графічного тестування v0.5 агентом.

Агент виконав локальні автоматичні та **Qt offscreen** перевірки нижче. Живий
Hyprland недоступний: read-only `hyprctl -j version` повернув “Couldn't set socket
 timeout (2)”. System configuration/service/pins справжнього HOME не змінювалися.
Native theme colors/shell source прочитані без запису; palette повертає поточні
background/foreground/accent із theme files, не вшиті значення. API WindowTracker/
DesktopEntry/focus перевірені за official docs і встановленими qmltypes.

Окремо виконано read-only міграцію фактичного користувацького JSON у пам’яті:
1 сторінка,17 ярликів,5 перегородок; усі наявні поля, pins, координати, стилі й
keys збережені, оригінальні bytes файла не змінилися. Жодні команди/іконки з цього
JSON не запускалися й не копіювалися під час перевірки.

### Фінальні автоматичні результати

- `scripts/check.sh`: **128 Python tests**, із них17 нових v0.5 test methods;
  **17 navigation assertions**, **63 960** reversible canonical block cells,
  **12 870** pixel geometry cases з gap0/12/48 та blockSpacing0/48/128. Node також
  перевіряє text frames, class ambiguity/manual matching/MRU/focus policy/dialects,
  page CRUD/transfer та pixel-aware navigation зі зміною міжблокового gap.
- bash syntax, Python compile та строгий `qmllint -W 0` пройшли. Лише дозволений
  Info про динамічний PanelWindow backend, без нових warnings.
- Python v0.5: defaults/migration/backup/spacing preservation; multi-page/text/style/
  coords round trip, session policy; invalid fields/pages/classes; ZIP metadata/icons
  round trip після видалення оригіналу, consent для custom commands, no env/log export;
  missing resources/current keys при конфлікті; traversal/absolute/duplicate/symlink/
  special/FIFO/size/compression/corruption/hash/missing assets/unsafe SVG (також UTF16)
  rejection; fingerprint change; симульований interrupted save з JSON/assets rollback.
- Додаткові v0.5 Python-регресії: bounded privacy-safe logs/report/export; diagnostic
  при corrupt session/config без їх перезапису; missing live binds не видаються за
  working integration; restart helper command у незалежному user timer/unit (mock);
  **два справжні install.sh у temporary HOME з fake hyprctl** зберігають кілька
  pages, координати, text separators, assets, geometry й keys без overrides.
- Production Python backend обробив **150 JSON Lines requests** (12 async true
  launches +138 load) без помилок/блокування; `/proc/.../children` після завершення
  дочірніх порожній, backend нормально завершується після stdin EOF. Це короткий
  protocol/resource test, не багатоденний soak.
- Попередні async long10.3s/no-timeout, child survives backend, real spawn/exit7/127,
  installer transaction/rollback/idempotence, Lua ownership зі змінними callback IDs,
  F10, folder/asset/catalog/theme regressions лишилися й пройшли.

### Qt offscreen сценарії

Усі команди виконані до завершення з маркерами успіху:

- `scripts/smoke-settings.sh` → SETTINGS_SMOKE_OK.
- `scripts/smoke-settings.sh editor-input-smoke` → EDITOR_INPUT_SMOKE_OK:
  справжні mouse/key/wheel події, gap preview/cancel/confirm/context move/delete,
  resize+scroll, horizontal canonical mapping з blockSpacing і pin preservation.
- `scripts/smoke-settings.sh icon-picker-smoke` → ICON_PICKER_SMOKE_OK:
  1000 streamed records, async virtualized delegates, пошук/category/double-click/apply,
  original draft ref і cache reuse при повторному відкритті без rescan.
- `scripts/smoke-settings.sh errors-smoke` → ERRORS_SMOKE_OK:
  dedup/cap/poll persistence/hover popup/screen-size caps/clear/modes, попередня регресія.
- `scripts/smoke-settings.sh v05-smoke` → V05_SMOKE_OK:
  production Settings/PageState/WindowTracker з **підставним manager**, pages/transfer,
  canonical selection restore навіть після reorder масиву; actual PageDown/Shift-wheel,
  text/line opacity й vertical nonrotated text bounds, reactive close/matching/accent,
  MRU Lua request/active confirmation та непідтверджений focus error; actual clicks
  на short/long/clear diagnostic test error buttons без config mutation.
- `scripts/smoke-backend.sh` → чотири BACKEND_SMOKE_OK для repository-with-spaces
  та installed paths/save/load/assets із production backend dependencies.
- `scripts/smoke-session.sh` → SESSION_RECOVERY_OK, SESSION_CIRCUIT_OK (двічі),
  SESSION_HIDDEN_ALIVE_OK; finite recovery/watchdog/hidden lifetime незмінні.

У фінальних Settings/input/picker/errors/v05 logs немає Binding loop/ReferenceError/
TypeError/Unable to assign. Очікувані offscreen diagnostics: IPC socket unavailable,
unsupported masks і відсутні host icons; session probes навмисно вбивають/вішають
backend. Це не підтвердження справжніх Wayland sockets, masks чи native focus.

### Знайдені й виправлені під час аудиту регресії

- Passive tooltip handler нового SeparatorLine міг витісняти gap MouseArea, коли
  з’являвся preview. Hover вимкнений у placement/move preview й line-only режимі;
  реальний input smoke після цього знову проходить.
- Синхронний configChanged у PageState читав попередню derived page model і міг
  залишити старий array index після reorder. Reconcile відкладений до стабілізації
  bindings, selection відновлюється за canonical cell; додано сильний QML regression.
- Hidden export consent Dialog міг мати width 0 і binding loop wrap/implicitHeight.
  Додано мінімальну ширину; фінальний offscreen log чистий від цих loops.
- Довга error string у Settings footer могла витіснити вкладку; footer тепер два
  рядки, повний текст — у штатному ErrorStore/popup. Last-row running bar має
  trailing clearance, незалежний від кількості відкритих вікон.
- Відсутність конфліктів не доводить наявність active binds. Diagnostics окремо
  перевіряє точну керовану live-пару через вже наявні ownership функції.

### Відомі обмеження / ручне приймання

- Усі чотири краї/Layer Shell/physical keys, native Wayland/XWayland matching,
  activation across workspaces/outputs, PageSwitcher keyboard focus, scaling,
  dialogs/clipboard та GUI restart unit потребують V0_5_TESTING.md у живій сесії.
- Модель неоднозначних класів консервативна; exact manual class може відповідати
  кільком профілям однієї програми. Це свідомий override, title/process fallback немає.
- Focus verification1500ms не є launch timeout; UWSM має власну діагностику, а
  single-instance програма може ігнорувати повторний запуск. Async v0.4 limits чинні.
- Текст обмежений gap, за gap0/fractional position усередині ряду може бути
  прихований до збільшення відступів; full tooltip/properties зберігають назву.
- До24 pages; ZIP limits/Store-Deflate/самодостатні SVG. Архів не шифрується;
  literal secrets у command можна експортувати тільки після окремого consent.
- GUI logs очищені за allowlist: для повних stderr використовуйте локальний CLI logs,
  не публікуйте їх без перевірки. UI error list/session history не входять до ZIP.
- Import rollback покриває exceptions; power loss/SIGKILL може лишити unused stage/
  hash files. Config atomic, старі assets не видаляються; durable crash recovery і
  external-editor lock лишаються в roadmap. Backups/assets не чистяться автоматично.
- Folder availability TTL 30 s, launch перевіряє заново. Theme/config poll 2 s збережено,
  зовнішнього frequent hyprctl poll немає. CPU/RAM benchmark і hidden30–60min /
  багатоденний soak у справжньому desktop не проводились.


### Файли релізу v0.5.0

- `AGENTS.md`
- `ARCHITECTURE.md`
- `AUDIT.md`
- `CHANGELOG.md`
- `PROJECT_SPEC.md`
- `README.md`
- `ROADMAP.md`
- `V0_5_TESTING.md`
- `VALIDATION.md`
- `VERSION`
- `qml/Diagnostics.qml`
- `qml/GridEditor.qml`
- `qml/GridLayout.js`
- `qml/GridWheelHandler.qml`
- `qml/IconPicker.qml`
- `qml/ItemEditor.qml`
- `qml/MiniGridPreview.qml`
- `qml/Navigation.js`
- `qml/PageManager.qml`
- `qml/PageState.qml`
- `qml/PageSwitcher.qml`
- `qml/Pages.js`
- `qml/RunningIndicator.qml`
- `qml/RunningSettings.qml`
- `qml/SeparatorLine.qml`
- `qml/Settings.qml`
- `qml/Sidebar.qml`
- `qml/WindowMatch.js`
- `qml/WindowTracker.qml`
- `qml/shell.qml`
- `scripts/backend.py`
- `scripts/backup_archive.py`
- `scripts/check.sh`
- `scripts/diagnostics.py`
- `scripts/runtime.py`
- `scripts/smoke-backend.sh`
- `scripts/smoke-settings.sh`
- `tests/editor-input-smoke.qml`
- `tests/icon-picker-smoke.qml`
- `tests/test_v05.py`
- `tests/v05-smoke.qml`
- `tests/v05.cjs`

## v0.4.0 — 2026-11-29

### Межі перевірки

Реальна Omarchy/Hyprland сесія з цього sandbox недоступна. Не виконувались живі
Layer Shell placement/focus, monitor scale, reserved bar geometry, UWSM/GIO GUI
запуски чи фізичні Z/F10. Нижче — виконані автоматичні тести й **Qt offscreen**,
а не підтвердження реального графічного приймання. Користувацький JSON, активна
інсталяція, Hyprland конфігурація та systemd service не змінювалися.

Локально прочитано native Omarchy Shell Bar.qml/Color.qml/Style.qml, shell.json,
активні colors.toml/shell.toml. Підтверджено файли native bar, а не припущення про
Waybar. Поточні значення кольорів не вшиті в код. Свіжі PopupWindow/PopupAnchor,
ExclusionMode та systemd-run API звірені з primary docs і встановленими qmltypes.

### Виконані перевірки

- `scripts/check.sh`: **111 Python tests**, **17 navigation assertions**, **63 960**
  reversible layout cells (N1–12, rows1–40), sparse/padding, separators, gaps,
  navigation й length/alignment. bash syntax, py_compile та строгий qmllint пройшли.
  У qmllint лише дозволений Info про динамічний PanelWindow backend.
- Сім нових Python-регресій: реальний процес10.3 s повертає ack <1s і не блокує load;
  жодної timeout-помилки після завершення; detached child завершує роботу після
  виходу backend-процесу; PermissionError/missing launcher; stderr+exit7; invalid
  shell command127 через async events; legacy migration без load-write та з backup
  перед save; native colors/shell проти stale CSS, refresh accent; validation нових полів.
  Це тести процесів stdlib/тимчасового HOME, не реальних GUI apps/UWSM.
- Існуючі installer rollback/idempotence, Lua ownership із мінливими callback IDs,
  F10 та systemd-wrapper тести лишилися й пройшли; installer не переписувався.
- `scripts/smoke-settings.sh`: production Settings/ItemEditor save draft,
  placement/cancel/move/delete stable IDs, color та icon assets — SETTINGS_SMOKE_OK.
- `scripts/smoke-settings.sh editor-input-smoke`: справжні QtTest mouse/key/wheel
  події; gap placement/context delete/move, cancel, scroll/resize, горизонтальний
  cell hit інвертується до canonical row3/column1; folder add, block gap position4,
  four-side draft toggles не змінюють items. Колесо прокручує contentX.
  EDITOR_INPUT_SMOKE_OK.
- `scripts/smoke-settings.sh icon-picker-smoke`: пошук/category/doubleclick/apply,
  1000 streamed synthetic icons, обмежені delegates, original draft refs —
  ICON_PICKER_SMOKE_OK. Каталог системних іконок додатково покритий Python-тестами.
- `scripts/smoke-settings.sh errors-smoke`: actual hover → PopupWindow visible,
  size caps, dedup, repeat count, 50-message cap, load events не стирають список,
  ПКМ clear, log/full modes. ERRORS_SMOKE_OK. Позицію popup на справжньому
  multi-monitor/fractional-scale Wayland desktop це не підтверджує.
- `scripts/smoke-backend.sh`: BACKEND_SMOKE_OK для repository-with-spaces та
  installed paths, production Python bridge/load/save/import assets.
- `scripts/smoke-session.sh`: SESSION_RECOVERY_OK, SESSION_CIRCUIT_OK і
  SESSION_HIDDEN_ALIVE_OK; finite retry/watchdog без replay збережено.
- `git diff --check`: без помилок whitespace.

Offscreen може друкувати IPC socket unavailable, unsupported window masks і missing
host icons. Session smoke навмисно вбиває/завішує backend для recovery/circuit tests.
У нових input/errors/picker сценаріях немає Binding loop/ReferenceError/TypeError/
Unable to assign. Ці diagnostics не видаються за успішну перевірку live IPC/masks.

### Відомі обмеження й наступний крок

- Успішний wrapper ack не гарантує майбутнього стану програми. Якщо backend вже
  завершився, пізній exit status не буде в його UI; використовуйте UWSM/systemd journal.
- Сторонній uwsm-app має власний IPC timeout. Sidebar більше не ставить10s timeout,
  але не приховує підтверджену помилку самого UWSM.
- Stderr detached-процесу йде в anonymous file, не app-owned PIPE; це забезпечує
  незалежність від backend, але verbose довготривалий процес може збільшувати spool
  до свого завершення. Для журналювання таких команд краще окремий user unit.
- Активна UI-черга не зберігається між перезапусками; постійний runtime.log збережений.
- Native exclusive zones потрібні від системної панелі; її нерезервовані межі
  неможливо автоматично вгадати. CSS fallback лишається обмеженим простим GTK CSS.
- Реальне приймання всіх чотирьох країв, lengths, blocks/separators, theme refresh,
  launches/errors і regression runtime: [V0_4_TESTING.md](V0_4_TESTING.md).


### Файли релізу v0.4.0

- `AGENTS.md`
- `ARCHITECTURE.md`
- `CHANGELOG.md`
- `PROJECT_SPEC.md`
- `README.md`
- `ROADMAP.md`
- `V0_4_TESTING.md`
- `VALIDATION.md`
- `VERSION`
- `qml/ErrorIndicator.qml`
- `qml/ErrorStore.qml`
- `qml/GridEditor.qml`
- `qml/GridLayout.js`
- `qml/GridWheelHandler.qml`
- `qml/MiniGridPreview.qml`
- `qml/SeparatorLine.qml`
- `qml/Settings.qml`
- `qml/Sidebar.qml`
- `qml/shell.qml`
- `scripts/backend.py`
- `scripts/check.sh`
- `scripts/launching.py`
- `scripts/runtime.py`
- `scripts/smoke-backend.sh`
- `scripts/smoke-settings.sh`
- `tests/editor-input-smoke.qml`
- `tests/errors-smoke.qml`
- `tests/layout.cjs`
- `tests/settings-smoke.qml`
- `tests/test_backend.py`
- `tests/test_v03.py`
- `tests/test_v04.py`

## v0.3.1 — редактор, Icon Picker та кольори (2026-11-28)

Користувач реально перевірив v0.3.0 та повідомив про недоліки. У цій сесії
виконано автоматичні тести й Qt offscreen input тести; живий Hyprland, native
діалоги, фізичні монітори та їх scale не тестувалися. Реальні конфігурації й
активний Sidebar користувача не змінювалися.

### Аналіз і зміни

- Видалення v0.3.0 змінювало JS-масив через splice, залишаючи ту саму ідентичність
  моделі; додатково вибір залежав від індексу. Тепер slice/filter повідомляють модель,
  операції використовують ID, а після видалення не лишається неявно вибраний ярлик.
- Новий GridEditor має окремі gap hit areas і ширші edit line hit areas. Placement
  та move preview не входять до JSON. Runtime SeparatorLine лишився пасивним.
- autoColor відокремлено від color, foreground теми — від manual foreground Sidebar.
  Старі manual кольори не стираються. Старі IDs/autoColor додаються в пам’яті й при save.
- Каталог звірено з Freedesktop Icon Theme spec, Qt SplitView/GridView docs та
  локальними qmltypes. Python worker не декодує картинки, images async/virtualized.
  Під час GUI-тесту виявлено копіювання var map у сигналі Picker; результат тепер
  є рядком, а Settings змінює справжній iconTarget чернетки. Це перевіряється окремо.

### Пройдено автоматично

- **104 Python-тести**, **17 navigation assertions**, bash -n, py_compile, luac -p,
  строгий qmllint (лише Info PanelWindow). git diff --check без помилок.
- 9 нових Python-регресій: детерміновані/унікальні legacy IDs без перезапису при load;
  save/reload/move/delete зі збереженням manual color, стилю, даних і клавіш; відмова
  для invalid/duplicate IDs/autoColor; системний XPM; оновлення effective foreground
  з theme file незалежно від manual Sidebar colors; XDG/legacy roots, inheritance
  cycles/hicolor, категорії/інші теми, size dedup, malformed metadata, batches ≤256.
- Окремо виконано справжній локальний worker: **10 027 унікальних назв, 41 JSON batch**,
  близько **1,9 s** у цій машині/темах. Це вимір метаданих, не benchmark GPU й не
  гарантія часу для довільного каталогу.
- scripts/smoke-settings.sh: чинний редактор offscreen — sparse put/move/swap/remove,
  folder/icon/reset, canonical refs, preview без JSON, cancel/repeat cancel,
  IDs, move зі стилем, видалення, manual/auto/manual color та opacity. Зміна
  foreground fake controller негайно змінює лінію, не змінюючи збережений manual color.
- scripts/smoke-settings.sh editor-input-smoke: **події QtTest mouse/key**, а не лише
  виклики методів. Натискання toolbar, hover gap/cell, підтвердження кліком, ПКМ-меню,
  видалення MenuItem, Esc, move через меню, scroll + iconSize change та наступний
  клік у gap. Перевірено незмінність координат іконок, стилю/ID і висоти сітки.
- scripts/smoke-settings.sh icon-picker-smoke: **події QtTest mouse/key** з 1000
  синтетичних streamed записів. Клавіатурний пошук, категорія Devices, double click,
  Apply для folder/command/desktop; delegate count >0 і <100 замість усіх 1000.
  Окремий реальний ItemEditor→Settings→Picker цикл підтверджує, що override потрапляє
  в оригінальний draft item. Дані каталогу тестові, зображення PNG справді декодується.
- scripts/smoke-backend.sh і scripts/smoke-session.sh: production save/load/asset import
  у repo-with-spaces/installed layouts, recovery/circuit breaker/hidden lifetime.
  Усі попередні F10/native Lua ownership/installer rollback/idempotence тести збережені.

Offscreen logs містять відомі повідомлення про IPC socket, окремі відсутні системні
іконки/window masks; session тест навмисно завершує backend. Нові input/picker probes
не мають Binding loop/ReferenceError/TypeError/Unable to assign. Зображення в Picker
завантажуються лише для створених delegates; повний native compositor IPC тут не перевірявся.

### Ручне приймання та межі

V0_3_1_TESTING.md описує native FileDialog/портали, SplitView resize, інші монітори/DPI,
прокручування великих реальних каталогів, theme switch, runtime click-through ліній,
Z/F10/systemd і повторний install. До цієї перевірки не заявляємо про графічне приймання
в Hyprland. Active theme визначається з user Qt/GTK/KDE settings/gsettings; кінцевий
preview/name lookup використовує фактичний Qt icon provider. Некоректні теми пропускаються;
legacy дерева без index.theme не обходять symlink-директорії (depth limit 5).
Схема лишається **version:1**, версія програми — **0.3.1**. Installer і Hyprland не змінені.

## v0.3.0 — папки, власні іконки, перегородки (2026-11-27)

Користувач підтвердив, що попередня версія працює. Ця сесія не змінювала реальні
налаштування, прив’язки або активний сервіс користувача й не виконувала графічного
приймання v0.3 у Hyprland. Клавіші Z/F10, Layer Shell та runtime/IPC recovery збережені.

До реалізації прочитано актуальні Qt FolderDialog/FileDialog docs і звірено
локальний QtQuick.Dialogs module/qmltypes (Qt 6.12.0), Qt SVG plugin та gio help open.
Посилання на первинні API — ARCHITECTURE.md. Діалоги використовують стандартні
selectedFolder/selectedFile; пакет qt6-declarative містить Controls/Dialogs,
qt6-svg потрібен для SVG. Python runtime не отримав сторонніх залежностей.

### Автоматично пройдено

- scripts/check.sh: **95 Python-тестів**, **17 navigation assertions**, bash -n,
  py_compile, luac -p для generated config та строгий qmllint. Є лише дозволений
  Info для динамічного PanelWindow, без QML warnings.
- 12 нових Python-тестів: старий JSON/координати/тема/behavior/keys незмінні після
  load; round trip folder/separators; декорації не займають клітинок; відмова для
  некоректних чисел/кольорів без перезапису JSON; одна правильно encoded URI для
  шляхів із пробілами/кирилицею/лапками/#?%/shell-символами; service application scope;
  недоступність/права/GIO failure; відмова remote/relative/NUL path; import/dedup PNG,
  SVG/JPG/system icon/reset; незмінність конфігурації при невдалому import;
  icons + folder + separators переживають два install і offline uninstall у temp HOME.
  GIO dispatch перевірено через mock; реальний файловий менеджер не відкривався.
- 5 нових navigation assertions: folder входить до звичайної навігації,
  separator пропускається навіть при некоректному потраплянні у вхідний масив.
- scripts/smoke-settings.sh: реальний production Settings/ItemEditor/AppIcon/
  SeparatorLine у Qt offscreen. Перевірено existing sparse put/move/swap/remove,
  назву/іконку folder, reset, URL decoding, canonical saved icon refs, збереження
  зайнятої клітинки при додаванні папки, кілька ліній/видалення, позицію/довжину
  та відсутність focus. Синтетичні PNG/JPG/SVG декодуються до Image.Ready; PNG має
  шлях із кирилицею та #?%. Графічні діалоги не відкривалися автоматично.
- scripts/smoke-backend.sh: чотири production QML↔Python save/load цикли з folder,
  separators та import PNG, у repo-with-spaces та installed layouts з двома стартовими
  станами. Перевірено iconRoot URI та збережені managed refs/шляхи/перегородки.
- scripts/smoke-session.sh: recovery, finite retry/circuit breaker і hidden lifetime
  продовжують проходити. Supervisor/service/logging/dedup та всі попередні Lua ownership,
  F10 migration, installer rollback/idempotence тести залишаються в загальному наборі.
- git diff --check без помилок. VERSION, runtime version та status — 0.3.0;
  схема користувацького JSON лишається **version:1**.

Offscreen logs мають очікувані повідомлення про недоступний IPC socket, деякі
системні іконки/window masks; session тест навмисно завершує backend для перевірки
recovery. Ці повідомлення не є підтвердженням роботи живого IPC/Wayland чи нових збоїв.
Нові Qt компоненти не мають Binding loop/ReferenceError/TypeError у smoke logs.

### Залишилося вручну

V0_3_TESTING.md описує реальні FolderDialog/FileDialog, вибір/відміну й preview,
мишачий/клавіатурний запуск файлового менеджера, повідомлення про недоступну папку
на панелі, click-through ліній, тему, масштабування/scroll, збереження іконок після
оновлення й регресії Z/F10/systemd. Перенесення оригіналу іконки перевірено автоматично
на рівні backend, але повне відображення після реального restart ще потребує приймання.

Свідомі обмеження: одна сторінка; максимум 200 ліній; local icon ≤10 MiB; SVG має
бути самодостатнім (без пакування зовнішніх ресурсів). Header/XML validation не є
повним декодуванням усіх зображень; Qt показує fallback при помилці. Невикористані
копії іконок не видаляються автоматично, оскільки на них можуть посилатися backup JSON.
Для rollback до v0.2 потрібен JSON до додавання folder, а не лише старий код.

## Постійні hl.bind та перехід на F10 — після v0.2.0

Користувач підтвердив відкриття налаштувань через тимчасове
hl.bind("SUPER + ALT + F10", hl.dsp.exec_cmd("… settings")) у Hyprland eval.
Локальний helpers.lua повторно прочитано: o.bind для рядка команди також викликає
hl.dsp.exec_cmd → hl.bind. Порівняно з офіційними API Hyprland v0.56.2 (джерела
в ARCHITECTURE.md). Різниця між перевіреним F10 і старим SHIFT+Z включає самі клавіші;
тест не доводить несправності o.bind. Попередній тест справжньої libxkbcommon
відтворив втрату потрібного модифікатора через grp:alt_shift_toggle.

Нова генерація використовує явний hl.bind(key, hl.dsp.exec_cmd(command),
{description=label}); legacy o.bind читається для перевірки власника. Нові defaults:
SUPER+ALT+Z / SUPER+ALT+F10. Існуючі налаштування зберігаються; явний одноразовий
перехід описаний у README. Заміна відбувається лише у власному generated-файлі
з одним позначеним dofile. Старий callback зникає після штатного reload, unbind немає.
JSON, generated config і marker відновлюються при відмові транзакції.

Пройдено scripts/check.sh: **83 Python-тести**, 12 navigation assertions,
bash -n, py_compile, luac -p та строгий qmllint (лише Info PanelWindow).
Нові регресії перевіряють native ownership без залежності від ID, відмову для
довільних dispatcher/options, відмову для недоведеної тимчасової F10-прив’язки
та заборону --no-integrate разом з overrides клавіш.

Ізольований end-to-end тест починається зі старих o.bind Z/SHIFT+Z та сторонньої
F11. Справжній install.sh з явними overrides мігрує на Z/F10, після чого повторний
install.sh без прапорців зберігає результат. Fake hyprctl для reload запускає
справжній lua з безпечними stub-функціями hl/o та виконує збережені main/include у
новому Lua-стані. Це перевіряє синтаксис і завантаження постійних декларацій,
точні клавіші, dispatcher-команди й описи; shell-команди не виконуються.
Перевірено відсутність старого SHIFT+Z у generated-файлі, єдине підключення,
незмінність сторонньої декларації/активного запису та всіх інших pages/appearance/behavior.
Резервна копія JSON створюється. Це симуляція перезавантаження конфігурації,
а не фактичний reboot або графічний тест Hyprland.

Read-only перевірка справжніх встановлених файлів усе ще знаходить дві старі власні
декларації. Live hyprctl недоступний (Couldn't set socket timeout (2)), тому
користувацькі файли, активні callbacks і сервіс не змінювалися з середовища агента.
Застосування нових клавіш очікує команди міграції з README в терміналі Omarchy.
Тимчасовий F10 із eval не обходиться за ID/описом: перед переходом потрібно повернути
Hyprland до збережених файлів через reload, зберігши інші потрібні тимчасові зміни.
Збереження після справжнього входу/reboot перевірити за V0_2_TESTING.md.

## Settings IPC, XKB і перехід з --no-integrate — після v0.2.0

Користувач підтвердив реальну роботу systemd background mode, відкриття панелі
мишкою/клавіатурою та підсвічування іконок. Налаштування працюють через термінал,
але не через SUPER+ALT+SHIFT+Z.

Лише прочитано локальні helper/input/bindings/main/generated config. o.bind
передає рядок через hl.dsp.exec_cmd до hl.bind; порядок модифікаторів не змінює маску.
Статичний пошук у користувацьких і стандартних bindings не виявив іншої декларації
SUPER+ALT+SHIFT+Z; це не замінює live-перевірки динамічних прив’язок.
У користувацькому input.lua знайдено us,ua, intl та grp:alt_shift_toggle.

**Відтворений конфлікт:** через справжню локальну libxkbcommon скомпільовано ці
параметри й натиснуто XKB keycodes Super_L, Alt_L, Shift_L. Для порядку
Super→Alt→Shift ефективна маска 72; для Super→Shift→Alt — 65. Прив’язка очікує 73.
З grp:alts_toggle обидва порядки дають 73. Це пояснює, чому зареєстрований settings
callback може не викликатися; нова прив’язка з тим самим chord цього не виправляє.
Додано відтворюваний тест; libxkbcommon — необов’язкова dev-перевірка, без нової
runtime-залежності. Зміна способу перемикання розкладки лишається явним вибором
користувача; input.lua не змінено під час цього аудиту.

У QML усунуто раннє повернення для вже відкритого settings: чернетка зберігається,
minimized скидається. Runtime після settings перевіряє PID/title/address власного
клієнта, викликає focuswindow і підтверджує фокус через activewindow. Пошук має
обмежений бюджет, повторного відкриття чи нескінченного циклу немає. CLI і QML
журналюють керівні IPC та результати; periodic backend load не дублюється в цьому журналі.
Поля клавіш отримали preferredWidth=480 і fillWidth.

Поточний код підтвердив обидві власні прив’язки з наданої fixture __lua 23/39
за справжніми встановленими файлами (лише читання). Нового відтворення відмови
перевстановлення за цією парою немає. Додано doctor.luaBindings і докази в тексті
відмови, щоб наступна розбіжність показувала файли/клавіші/активні збіги замість
припущення за callback ID. Регресія тепер спершу виконує --no-integrate, а потім
два справжні install.sh з fake hyprctl/reload у тимчасовому HOME. Обидва integrated
оновлення пройшли; JSON, pins, appearance і клавіші побайтово збережені.

Пройдено **79 Python-тестів**, 12 navigation assertions, bash -n, py_compile,
генерований Lua через luac -p та строгий qmllint (лише дозволений Info PanelWindow).
10 нових тестів перевіряють журнал IPC, відмови/timeout без replay, точний PID/address,
асинхронний mapping, обмеження спроб, неоднозначність клієнтів, підтвердження фокусу,
XKB і некоректну відповідь додаткової діагностики.
scripts/smoke-settings.sh пройшов offscreen: відмова без config, show/reuse,
відновлення minimized зі збереженою чернеткою та sparse put/move/swap/remove.
Offscreen видає відомі попередження про іконки/window masks і недоступний IPC socket;
результат SETTINGS_SMOKE_OK не є перевіркою IPC-сокета або фокусу в композиторі.

Live hyprctl залишається недоступним (Couldn't set socket timeout (2)). Фізичні
натискання, перехід між workspace, підняття вікна та реальний reload нової інтеграції
потрібно перевірити за V0_2_TESTING.md. Зміни користувацького Hyprland не застосовувалися.

## Повторне встановлення з Lua-прив’язками — після v0.2.0

Локальний пакет: Hyprland 0.56.2-4. Прочитано системний default/hypr/helpers.lua:
o.bind перетворює рядок команди на hl.dsp.exec_cmd, потім передає його hl.bind.
Звірено офіційні вихідні файли тега v0.56.2 (посилання в ARCHITECTURE.md):
bind зберігає callback у Lua registry; binds показує __lua та числовий reference,
а не команду. submap_universal у цій версії серіалізується як рядок "false".

Додано fixture для наданої користувачем пари SUPER+ALT+Z (__lua 23) та
SUPER+ALT+SHIFT+Z (__lua 39). Це репрезентативний JSON із зазначеним форматом,
не новий live dump із сокета. Read-only звірення цієї fixture зі справжніми
встановленими marker/JSON/include/командами користувача підтвердило обидві прив’язки;
файли, клавіші й закріплені програми не змінювались.

Власник звіряється за всіма цими файлами та унікальною глобальною активною парою.
ID не аналізується, опис сам по собі недостатній. Нові описи містять мітки дій,
старий формат сумісний. Конфлікти лишаються при дублях, чужих командах, змінених
клавішах у generated-файлі, неповній парі, змінених flags/submap або відсутніх доказах.
Lua-файли й callback не виконуються для перевірки власника.

Пройдено scripts/check.sh: **69 Python-тестів**, 12 перевірок навігації, bash -n,
py_compile, luac -p у складі тестів та строгий qmllint (лише Info для PanelWindow).
15 нових регресій перевіряють legacy/new описи, зміну ID, сторонні дублікати,
закоментовані підключення, незмінність файлів при відмові, зміну запропонованих клавіш
відносно старого JSON. Два послідовні запускання справжнього install.sh у тимчасовому
HOME з підставним hyprctl моделюють reload із новими ID/описами; конфігурація JSON
після обох встановлень побайтово незмінна, включно з pins, appearance і клавішами.

Live hyprctl -j binds та version у середовищі агента повертають
"Couldn't set socket timeout (2)". Нового реального reload або графічного приймання
не виконано. Для ручної перевірки: зупинити Sidebar, виконати ./install.sh, запустити
Sidebar, перевірити обидві обрані клавіші та pins; повторити встановлення після stop.
При розбіжності доказів інсталятор пояснить причину; не видаляйте JSON і не робіть unbind.

## Підсвітка при наведенні — після v0.2.0

У Sidebar.qml спільна highlighted-умова об’єднує MouseArea.containsMouse та чинний
клавіатурний вибір. Один Rectangle зберігає accent/radius=8/opacity=0.35 й анімує
прозорість за 120 мс. Hover не змінює selected або режим панелі.
Пройдено scripts/check.sh: 54 Python-тести, 12 перевірок навігації, bash -n,
py_compile, luac -p у складі тестів і строгий qmllint (лише Info для PanelWindow).
Графічну анімацію в Hyprland не перевірено. Вручну: навести/відвести мишу,
потім перевірити стрілки та збереження клавіатурної підсвітки при наведенні на іншу іконку.


## Реліз v0.2.0 — 2026-11-27

### Підтвердження користувача

Користувач реально перевірив v0.1: панель запускається, обрані комбінації працюють,
налаштування відкриваються, програми додаються й запускаються. Також повідомив про
епізодичну зупинку у hidden. Це не є графічним прийманням нових змін v0.2.

### Діагностика причини зупинки

Виконано read-only coredumpctl list/info, огляд user journal, поточного стану та коду.
Знайдені лише core 70765/70767 від 2026-11-26 18:42 — попередня тестова спроба без
доступу до Wayland. Backtrace першого містить QGuiApplicationPrivate::createPlatformIntegration;
ці SIGABRT не доводять причини нової зупинки прихованої панелі. Нового відповідного
core/журналу Sidebar до v0.2 немає. Поточна вільна пам'ять не виключає минулого OOM.

Код приховування змінює mode/reveal/mask, не викликає quit чи зупинку backend.
Попередній start був foreground exec qs; залежність від термінала підтверджена кодом,
але приписувати їй конкретну зупинку без часу/журналу не можна. Виправлено життєвий цикл
і додано дані для доказової діагностики наступного випадку.

### Пройдено автоматично

- **54 Python unittest**, без пропусків у цьому середовищі; попередні 39 та 15 тестів v0.2.
- Справжній supervisor із неграфічним fake qs: exit=23 записано й не перезапущено;
  duplicate supervisor відхилено flock; targeted stop, foreground stop та detached
  start→завершення launcher→restart перевірено реальними subprocess.
- Окремі app cgroups через UWSM/systemd-run перевірено mock-тестом; справжня custom
  команда пережила завершення backend у subprocess-тесті; завершений дочірній процес
  в іншому тесті зібрано без zombie. Для GUI потрібен ручний stop check.
- systemd-run command перевірено mock-тестом: Restart=no, PartOf graphical-session.target,
  KillMode=control-group та session environment. Реальний user service не запускали.
- Тема: сучасний state path, legacy fallback, shell overrides, локальні Waybar imports,
  rgba/alpha/border/radius, цикли imports і некоректні bar дані.
- Upgrade: старі pins, keys, spacing, opacity/radius лишаються; додано followBarStyle.
  Власні legacy PATH/symlink/exec/sh/UWSM команди розпізнаються; сторонні відхиляються.
- Інсталятор відмовляється оновлювати активний керований процес; JSON schema лишається 1.
- **12 тверджень навігації**, bash -n, py_compile усіх scripts/tests Python, luac -p
  згенерованих конфігів у складі тестів, строгий qmllint (-W 0, uncreatable-type=info).
- `smoke-settings.sh`: реальний Settings.qml/операції моделі, SETTINGS_SMOKE_OK.
- `smoke-backend.sh`: production BackendProcess, два layouts × повторний запуск,
  persistence та AppId — чотири BACKEND_SMOKE_OK.
- **smoke-session.sh** із production BackendSession:
  once → один recovery і здоровий backend; always → рівно початковий процес + 3 retries,
  після чого circuit відкритий; hang → watchdog і bounded termination; idle → offscreen
  вікно приховано, а backend продовжує працювати. Отримано SESSION_RECOVERY_OK,
  два SESSION_CIRCUIT_OK та SESSION_HIDDEN_ALIVE_OK. Тайм-аути/затримки в тесті скорочені.
- `omarchy-sidebar version` повертає 0.2.0. git diff --check без помилок.

### Локальний стиль і геометрія

~/.config/waybar та packaged Waybar CSS відсутні. Встановлений Omarchy використовує
omarchy-shell/Quickshell. Перевірено його Bar.qml, Commons Color/Style, theme shell.toml,
user shell.toml і shell.json. Сучасний theme path знаходиться у ~/.local/state/omarchy,
bar.background-alpha=1.0, повна поверхня без рамки/radius. Новий адаптер враховує це;
існуючі розміри/відступи сітки й ручні значення не видаляються.

Код Sidebar переведено на Normal/exclusiveZone=0 за документацією Layer Shell.
Немає hardcoded bar height або власної позитивної exclusive zone. **Живу геометрію
під верхньою панеллю, resize/scale/hotplug не перевірено.** Це приймається через V0_2_TESTING.md.

### Межі

hyprctl -j binds: Couldn't set socket timeout (2). User systemctl: Operation not permitted.
Offscreen не реалізує PanelWindow/Layer Shell; IPC socket недоступний sandbox.
Реальні Wayland-фокус/зарезервовані зони, переживання закриття UWSM terminal scope,
реальна реєстрація user service і графічне оформлення ще не підтверджені.
Неграфічний fake qs не замінює цих тестів. Випадкова зупинка не оголошується повністю
усунутою без повторного живого спостереження. Основні Omarchy-конфігурації не змінені
агентом; сервіс на справжньому робочому столі не активовано.

Подальші тести, log collection та оновлення — V0_2_TESTING.md і README.md.

---

## Історія перевірок v0.1


## Останнє виправлення — 2026-11-27

Повідомлення користувача про реальний тест: конфлікт SUPER+Z з arg=23 та помилка
Python із qrc:/qs-blackhole. Це уточнює попередній статус: утиліту вже пробували
запустити на справжньому робочому столі, але успішне графічне приймання не підтверджено.

- Пройдено **39 Python unittest**, без пропусків: попередні 30 плюс 9 регресій
  для конфліктів/кандидатів, явних hotkey-прапорців, read-only підказок, свіжої відмови,
  rollback оновлення, старого partial install, відмови публікації symlink і повторних команд запускника.
- Пройдено 12 перевірок навігації, bash -n, py_compile всіх scripts/*.py та tests,
  luac -p у складі тестів і строгий qmllint без warning/error (PanelWindow — Info).
- Settings smoke пройдено. Backend smoke тепер використовує **справжній BackendProcess.qml**,
  сусідній scripts/backend.py, довільний CWD і шляхи з пробілами. Чотири запуски:
  repository layout → повторно з persistence; installed layout → повторно з persistence.
  Кожен отримав BACKEND_SMOKE_OK; додатково перевіряється Quickshell.appId.
- Попередній backend smoke запускав окремий Process із локальним backend.py всередині
  QML root; тому він не виявив production-помилку ../scripts. Старий результат не є
  доказом коректності старого шляху, і цей пропуск усунуто в тесті.
- Повторено hyprctl -j binds: `Couldn't set socket timeout (2)`. Живий список недоступний.
  ./install.sh --suggest-shortcuts за цих умов завершується з поясненням, без traceback
  і без зміни конфігів. Пара Super+Alt+Z / Super+Alt+Shift+Z поки кандидат, не підтверджена
  вільна пара для сесії користувача. Жодні реальні прив’язки не змінювалися.
- У поточному користувацькому стані знайдено встановлені qml/scripts, symlink запускника,
  generated config і installed marker. Це може бути попередня інсталяція; без її логу
  не встановлюємо, яка конкретна спроба створила кожен файл. Порядок старого install.sh
  підтверджує, що symlink публікувався до завершення інтеграції.
- AppId org.omarchy.Sidebar підтверджено offscreen. Сокети IPC і D-Bus/portal недоступні
  у sandbox; усунення конкретного попередження Qt та одночасний duplicate start
  потребують живого RETEST.md. Послідовні перезапуски backend пройдено.

Інструкція відновлення й повторного тесту — [RETEST.md](RETEST.md).

## Попередній аудит — 2026-11-26

Дата: 2026-11-26. Arch/Omarchy; Quickshell 0.3.2, revision
2b4501a282689792b62e94f3fb30d8f512324fe6. Стан вимог — [AUDIT.md](AUDIT.md),
інструкція реального тесту — [FIRST_RUN.md](FIRST_RUN.md).

## Автоматично пройдено

`./scripts/check.sh` завершився кодом 0:

- **30 Python unittest**, усі пройшли, без пропусків у цьому середовищі.
- JSON round trip, sparse/позамежні позиції, backup, валідація версії/типів/кольорів,
  відмова від зламаного JSON без перезапису, нормалізація комбінацій та їх колізії.
- Відновлення інтеграції/JSON/installed marker при помилках запису й configerrors,
  збереження прав файлів, відсутність reload для змін зовнішнього вигляду/таймерів.
- Ідемпотентне підключення й видалення Lua та .conf, захист чужих конфігів,
  пошкоджених маркерів і symlink, очищення власних осиротілих файлів.
- Повторний shell install/uninstall у тимчасовому HOME; повний шлях інтеграції
  з fake hyprctl; відмова preflight не створює код/запускник; чужі файли залишаються.
- Справжній Python JSON Lines subprocess: load → помилка невідомої дії → save → load,
  процес продовжує працювати після помилки.
- GIO: XDG/вкладений desktopId перевірені mock-тестом; окремий **справжній** виклик
  gio launch запустив лише тимчасовий неграфічний Python probe, що створив marker.
  Це не підтверджує запуск GUI, Terminal=true, Flatpak чи D-Bus activation.
- `doctor` не створює конфігурацію й не змінює Hyprland.
- `luac -p`: згенерована інтеграція з українським шляхом синтаксично коректна.
- **12 тверджень** навігації у Node.js: початковий вибір за координатами, напрямки,
  порожні клітинки, краї сітки, невалідний/прихований selected.
- `bash -n` для install/uninstall/launcher та всіх scripts/*.sh.
- `python3 -m py_compile` для backend і Python-тестів.
- `qmllint --uncreatable-type info -W 0 qml/*.qml tests/*.qml`: код 0, помилок і
  warning немає. Діагностику про динамічний PanelWindow backend явно залишено як Info.
  Звичайний qmllint без цього параметра показує її як warning; вона не є доказом runtime.

`./scripts/smoke-settings.sh` завершився кодом 0:

- Quickshell offscreen завантажив реальний Settings.qml (`Configuration Loaded`).
- Перевірено put/move/swap/remove, відмову для позамежної позиції, збереження чернетки
  при повторному showSettings і повторний виклик controller.close (mock); отримано `SETTINGS_SMOKE_OK`.
- Це виклики моделі у QML, не справжні mouse drag events і не перевірка видимого вікна.

`./scripts/smoke-backend.sh` завершився кодом 0:

- Реальні Quickshell Process.write/SplitParser та Python пройшли load → save → load
  з перевіркою збережених даних (`BACKEND_SMOKE_OK`).
- Усі конфігурації smoke-тестів створені в тимчасових каталогах і видалені після тесту.

У smoke-логах є очікувана для sandbox помилка створення **IPC socket** Quickshell.
Тому ці тести не підтверджують qs ipc call. Є також попередження відсутніх іконок
у headless-темі. Обидва success marker підтверджують лише описані вище перевірки.

## Що перевірити не вдалося

- `hyprctl version`: `Couldn't set socket timeout (2)` — композитор недоступний агенту.
- Повторний повний offscreen запуск shell.qml у тимчасовому XDG завершився кодом 255:
  `No PanelWindow backend loaded`. Offscreen не реалізує Layer Shell.
- Попередня Wayland-спроба отримала `Failed to create wl_display (Operation not permitted)`.
  Новий запуск справжніх вікон користувача не виконувався.
- Висування, input mask/pass-through, фокус, реальні hotkeys, фізичний Drag/Drop,
  fullscreen, multi-monitor/hotplug, scale, реальний login/autostart залишаються ручними.
- Встановлення пакетів pacman не запускалося: потрібні runtime-компоненти вже є.
- ShellCheck не встановлено, тому його не запускали; bash -n пройдено.

Реальні ~/.config/hypr та ~/.config/omarchy не змінено. Панель не активовано
на робочому столі користувача. Не вважати автоматичні тести повним графічним прийманням.

## GitHub

Користувач повідомив про успішне створення приватного
[romahkyc-spec/omarchy-sidebar](https://github.com/romahkyc-spec/omarchy-sidebar),
push і надання ChatGPT доступу. Локально підтверджено origin на цей URL та гілку main.
Це замінює попередній статус «репозиторій не створено». Приватність і права тут
зафіксовано за повідомленням користувача, а не за недоступною API-перевіркою.
Автоматичного додавання репозиторію до ChatGPT Projects агент не виконував.

## Відомі обмеження

- Графічне приймання на реальному композиторі залишається відкритим.
- Немає preview перетягуваної іконки. Drag/Drop треба перевірити мишкою.
- Одна сторінка; великі сітки прокручуються, автоматичного масштабування немає.
- Keycode-based прив’язки не зіставляються автоматично з keysyms; перегляньте їх вручну.
- Автоматична інтеграція потребує звичайного файла головного конфіга Hyprland.
  Для symlink доступний пробний запуск без інтеграції; сам symlink не замінюється.
- При недоступному Hyprland зміни гарячих клавіш/автозапуску відхиляються.
  Звичайні зміни сітки/таймерів зберігаються без reload.
- Тема перечитується кожні 2 секунди, не через файловий watch.
- Backup конфігів і встановленого коду не очищуються автоматично.
- Зовнішні редактори JSON працюють за last writer wins; при збереженні чернетка
  може перезаписати зовнішні зміни, внесені за час редагування.
- Немає recovery UI для пошкодженого JSON. Виправте файл або відновіть backup.
- Автозапуск перевіряється на наступному вході; його вимкнення не зупиняє поточну панель.

Ручне приймання, відкат і шаблон звіту: [FIRST_RUN.md](FIRST_RUN.md).
