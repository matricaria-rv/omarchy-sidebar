# Архітектура

## Компоненти

- `qml/shell.qml`: стан програми, життєвий цикл Python-процесу, IPC, монітори,
  запуск, тема, вибір іконок, окреме вікно налаштувань.
- `qml/Sidebar.qml`: Layer Shell поверхня, input mask, анімація, hover timers,
  фокус клавіатури, відображення розрідженої сітки, fullscreen guard.
- `qml/Settings.qml`: три вкладки, незалежна JSON-чернетка, системний список,
  внутрішній Drag/Drop, переміщення/обмін координат, форма параметрів.
- `qml/Navigation.js`: чиста функція пошуку наступного зайнятого місця.
- `scripts/backend.py`: стандартна бібліотека Python; JSON, перевірка даних,
  атомарний запис, резервування, тема TOML, Hyprland integration, GIO launch.
- `scripts/omarchy-sidebar`: старт/стоп та адресовані конкретному QML шляху IPC-команди.
- `qml/BackendProcess.qml`: спільний production Process із Quickshell.shellPath("../scripts/backend.py").
- `install.sh`: аргументи, залежності та перевірка версій; `scripts/install.py`:
  preflight, staging/snapshot, інтеграція та запис JSON, публікація запускника останньою дією,
  rollback коду/конфігів/запускника при помилці. `uninstall.sh`: користувацьке видалення.

## Протокол

Один довгоживучий Python-процес обмінюється JSON Lines через stdin/stdout.
Запит: `{action: "load"|"save"|"launch", config: object|null}`.
У save `config` — конфігурація; у launch — запис із desktopId.
Відповідь: `{config, theme}` або `{error: string}`.
`Process.write` подає запити, `SplitParser` читає цілі рядки.
Один процес послідовно обробляє запити, уникаючи паралельних записів.
Оновлення теми/конфігурації кожні 2 секунди, не більше одного незавершеного load;
чернетка редактора не перезаписується. Завершення backend звільняє фокус і блокує відкриття.
Зовнішній одночасний редактор JSON не захищається міжпроцесним lock: last writer wins.

## Стан панелі

`mode`: hidden / mouse / keyboard, `activeScreen`: ім’я монітора,
`selected`: індекс запису у масиві items. Input mask прихованої поверхні
залишає лише смугу активації. Частка відкриття reveal керує зміщенням прямокутника за праву межу;
зміна ширини прихованої панелі не запускає її появу.
Overlay + ExclusionMode.Ignore не резервує простору. При закритті input mask
одразу звужується; візуальна частина завершує анімацію.
KeyboardFocus.Exclusive вмикається лише у клавіатурному режимі відповідного монітора.
Hyprland.monitorFor(screen).activeWorkspace.hasFullscreen керує блокуванням.

## JSON v1

```json
{
  "version": 1,
  "appearance": {"columns": 3, "rows": 12, "iconSize": 48, "spacing": 12,
    "opacity": 0.95, "radius": 16, "autoTheme": true,
    "background": "#1a1b26", "foreground": "#c0caf5", "accent": "#7aa2f7"},
  "behavior": {"toggleKey": "SUPER + Z", "settingsKey": "SUPER + SHIFT + Z",
    "edgeWidth": 2, "edgeStart": 0, "edgeEnd": 100, "openDelay": 150,
    "hideDelay": 300, "animationDuration": 180, "autostart": true,
    "blockFullscreen": true},
  "pages": [{"id": "main", "items": [
    {"kind": "desktop", "desktopId": "org.example.App", "name": "App",
     "icon": "org.example.App", "row": 1, "column": 2},
    {"kind": "command", "name": "Script", "command": "~/bin/task",
     "icon": "utilities-terminal", "row": 4, "column": 0}
  ]}]
}
```

Координати незалежні від індексу. Колізії координат відхиляються.
Позамежні записи зберігаються для повернення після збільшення сітки.
Невідома версія/пошкоджений JSON не перезаписуються типовими даними.
Тимчасовий файл створюється у тому самому каталозі з mode 0600, fsync і os.replace.
Для наступних сторінок потрібна явна міграція/розширення validate та активний pageId.

## Інтеграція

Lua: `dofile` окремого файла з o.bind і o.launch_on_start.
.conf: `source` окремого файла з bind та exec-once.
Головний файл містить тільки позначений блок. Malformed markers і чужі generated-файли відхиляються. Конфлікти перевіряються за modmask/key
фактичного `hyprctl -j binds`, власні команди розпізнаються за точним шляхом запускника, аргументом і dispatcher=exec.
Порядок модифікаторів нормалізується, дублікати заборонені. Keycode-прив’язки потребують ручної перевірки.
Зміни в налаштуваннях переписують інтеграцію лише за наявності installed marker
і зміни toggleKey/settingsKey/autostart. Решта параметрів зберігаються без hyprctl.
Після reload перевіряються configerrors; помилки відкочують змінені файли, JSON
і installed marker зі збереженням прав. Інтеграція не підміняє symlink головного файла.
Це операція з rollback, не миттєва атомарна заміна кількох файлів при аварії живлення.
Резервні копії не видаляються автоматично. Інсталятор перевіряє залежності й активні
комбінації до копіювання коду; оновлення зберігає попередні scripts/qml як *.bak.*.
Команда doctor лише читає залежності/config/IPC і не створює конфіг та не виконує reload.

## Запуск програм

Список і desktopId надає Quickshell DesktopEntries. GIO запускає вихідний .desktop,
знайдений за XDG_DATA_HOME, потім XDG_DATA_DIRS із пріоритетом першого входження.
Враховано вкладені шляхи Desktop Entry ID. Це потрібно, бо Quickshell 0.3 execute()
за документацією не обробляє Terminal і всі field codes.
Власна команда запускається явно через sh, системний Exec не передається до sh.

## Перевірені API

Дата: 2026-11-26; локальна версія Quickshell 0.3.2, revision
2b4501a282689792b62e94f3fb30d8f512324fe6 (Omarchy).
Звірено офіційні документи серії 0.3 та встановлені .qmltypes.

- [PanelWindow](https://quickshell.org/docs/v0.3.0/types/Quickshell/PanelWindow/)
- [WlrLayershell](https://quickshell.org/docs/v0.3.0/types/Quickshell.Wayland/WlrLayershell/)
- [Region](https://quickshell.org/docs/v0.3.0/types/Quickshell/Region/)
- [DesktopEntry](https://quickshell.org/docs/v0.3.0/types/Quickshell/DesktopEntry/)
- [IpcHandler](https://quickshell.org/docs/v0.3.0/types/Quickshell.Io/IpcHandler/)
- [HyprlandWorkspace](https://quickshell.org/docs/v0.3.0/types/Quickshell.Hyprland/HyprlandWorkspace/)

Lua інтеграція додатково звірена з локальними файлами користувача та
/usr/share/omarchy/default/hypr. Це не заміняє живої перевірки на композиторі.

## Виправлення шляхів і встановлення 2026-11-27

Qt.resolvedUrl для файла за межами QML root не використовується: Quickshell може
замінити такий URL на qrc:/qs-blackhole. Quickshell.shellPath повертає справжній
файловий шлях із sibling scripts для репозиторію й встановленої копії.
Smoke-тест копіює саме BackendProcess.qml, а не повторює спосіб формування шляху.

Root shell.qml задає //@ pragma AppId org.omarchy.Sidebar. ShellId не змінюється:
IPC і -n лишаються прив’язаними до шляху конфігурації. AppId не гарантує справність
системного D-Bus/portal, їхні попередження потребують окремої живої перевірки.

read_bindings читає hyprctl -j binds; check_conflicts показує всі колізії з dispatcher/arg.
available_shortcuts пропонує пари з перевіреного snapshot, не вибираючи їх автоматично.
install.sh --suggest-shortcuts є read-only, --toggle-key/--settings-key — явний вибір
користувача. Обрана конфігурація перевіряється до зміни файлів і повторно при інтеграції.
Backup коду створюється після успішного встановлення; на відмові повертаються snapshots.
Після успішного --no-integrate наявна інтеграція лишається такою, як була.

API звірено повторно: [Quickshell.shellPath/shellDir](https://quickshell.org/docs/v0.3.0/types/Quickshell/Quickshell/)
та [AppId pragma](https://quickshell.org/docs/v0.3.2/guide/advanced/).
