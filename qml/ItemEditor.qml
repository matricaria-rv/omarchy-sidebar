pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs as Dialogs

Frame {
    id: editor
    required property var entry
    required property color foreground
    required property color accent
    property string iconRoot: ""
    property int revision: 0
    property color separatorForeground: foreground
    readonly property bool separator: !!entry && entry.kind === "separator"
    signal changed()
    signal pickIconRequested()
    function value(key, fallback) { return revision >= 0 && entry && entry[key] !== undefined ? entry[key] : fallback; }
    function update(key, value) { if (entry) { entry[key] = value; changed(); } }
    function resetIcon() { if (entry) { delete entry.customIcon; changed(); } }
    function chooseFolder() { folderDialog.open(); }
    function chooseIcon() { if (entry) pickIconRequested(); }
    function closeDialogs() { folderDialog.close(); iconDialog.close(); }
    function folderFromUrl(url) { return decodeURIComponent(url.toString().replace(/^file:\/\/(localhost)?/, "")); }
    Dialogs.FolderDialog {
        id: folderDialog
        title: "Виберіть папку"
        onAccepted: {
            if (!editor.entry || editor.separator) return;
            const path = editor.folderFromUrl(selectedFolder);
            editor.update("path", path);
            if (editor.entry.name === "Папка") editor.update("name", path.split("/").filter(part => part.length).pop() || "/");
        }
    }
    Dialogs.FileDialog {
        id: iconDialog
        title: "Виберіть іконку"
        fileMode: Dialogs.FileDialog.OpenFile
        nameFilters: ["Іконки (*.png *.svg *.jpg *.jpeg *.PNG *.SVG *.JPG *.JPEG)"]
        onAccepted: { if (editor.entry && !editor.separator) editor.update("customIcon", selectedFile.toString()); }
    }
    contentItem: ColumnLayout {
        RowLayout {
            visible: !editor.separator
            AppIcon { id: iconPreview; entry: editor.entry; iconRoot: editor.iconRoot; revision: editor.revision; Layout.preferredWidth: 48; Layout.preferredHeight: 48 }
            TextField { Layout.fillWidth: true; placeholderText: "Назва ярлика"; text: editor.value("name", ""); onTextEdited: editor.update("name", text) }
        }
        RowLayout {
            visible: !!editor.entry && editor.entry.kind === "folder"
            TextField { Layout.fillWidth: true; placeholderText: "/home/… або ~/…"; text: editor.value("path", ""); onTextEdited: editor.update("path", text) }
            Button { text: "Папка…"; onClicked: folderDialog.open() }
        }
        TextField { visible: !!editor.entry && editor.entry.kind === "command"; Layout.fillWidth: true; placeholderText: "Команда / скрипт"; text: editor.value("command", ""); onTextEdited: editor.update("command", text) }
        RowLayout {
            visible: !editor.separator
            TextField { Layout.fillWidth: true; placeholderText: "Системна іконка або шлях до файлу"; text: editor.value("customIcon", ""); onTextEdited: editor.update("customIcon", text) }
        }
        RowLayout {
            visible: !editor.separator
            Button { text: "Іконки…"; onClicked: editor.chooseIcon() }
            Button { text: "Файл…"; onClicked: iconDialog.open() }
            Button { text: "Стандартна"; onClicked: editor.resetIcon() }
        }
        Label { visible: !editor.separator; Layout.fillWidth: true; wrapMode: Text.WordWrap; color: editor.foreground; text: "Файл іконки копіюється при збереженні (до 10 MiB)." }
        Label { visible: !editor.separator && iconPreview.failed; Layout.fillWidth: true; wrapMode: Text.WordWrap; color: editor.foreground; text: "Не вдалося відобразити іконку; використано стандартну." }
        GridLayout {
            visible: editor.separator
            columns: 4
            Repeater {
                model: [{key:"position",label:"Між рядами",min:0,max:1000,scale:100,defaultValue:1},
                        {key:"length",label:"Довжина, %",min:1,max:100,scale:1,defaultValue:70},
                        {key:"thickness",label:"Товщина, px",min:1,max:16,scale:1,defaultValue:1},
                        {key:"opacity",label:"Непрозорість, %",min:0,max:1,scale:100,defaultValue:0.4},
                        {key:"offset",label:"Зсув X, px",min:-2000,max:2000,scale:1,defaultValue:0}]
                delegate: ColumnLayout {
                    id: field
                    required property var modelData
                    Layout.columnSpan: 2
                    Label { text: field.modelData.label; color: editor.foreground }
                    SpinBox {
                        Layout.fillWidth: true
                        editable: true
                        from: field.modelData.min * field.modelData.scale
                        to: field.modelData.max * field.modelData.scale
                        value: Math.round(editor.value(field.modelData.key, field.modelData.defaultValue) * field.modelData.scale)
                        textFromValue: (value, locale) => Number(field.modelData.key === "opacity" ? value : value / field.modelData.scale).toLocaleString(locale, "f", field.modelData.scale === 100 && field.modelData.key !== "opacity" ? 2 : 0)
                        valueFromText: (text, locale) => Math.round(Number.fromLocaleString(locale, text) * (field.modelData.key === "opacity" ? 1 : field.modelData.scale))
                        // Opacity displays percentages; position accepts fractional row boundaries.
                        onValueModified: editor.update(field.modelData.key, value / field.modelData.scale)
                    }
                }
            }
            CheckBox {
                Layout.columnSpan: 4; text: "Автоматичний колір теми"
                checked: editor.value("autoColor", !editor.value("color", ""))
                onToggled: {
                    if (!checked && !editor.value("color", "")) editor.update("color", editor.separatorForeground.toString());
                    editor.update("autoColor", checked);
                }
            }
            TextField { Layout.columnSpan: 4; Layout.fillWidth: true; enabled: !editor.value("autoColor", !editor.value("color", "")); placeholderText: "Ручний колір #rrggbb"; text: editor.value("color", ""); onTextEdited: editor.update("color", text) }
        }
        Item {
            visible: editor.separator
            Layout.fillWidth: true; Layout.preferredHeight: 24
            SeparatorLine { entry: editor.entry || ({}); areaWidth: parent.width; pitch: 0; y: 12; themeColor: editor.separatorForeground; revision: editor.revision }
        }
    }
}
