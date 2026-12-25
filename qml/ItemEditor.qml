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
    property var globalDecorations:({})
    property color backgroundColor:"#20252b"
    property string iconRoot: ""
    property int revision: 0
    property color separatorForeground: accent
    readonly property bool separator: !!entry && entry.kind === "separator"
    signal changed()
    signal pickIconRequested()
    function value(key, fallback) { return revision >= 0 && entry && entry[key] !== undefined ? entry[key] : fallback; }
    function update(key, value) { if (entry) { entry[key] = value; changed(); } }
    function resetIcon() { if (entry) { delete entry.customIcon; changed(); } }
    function chooseFolder() { folderDialog.open(); }
    function chooseIcon() { if (entry) pickIconRequested(); }
    function closeDialogs() { folderDialog.close(); iconDialog.close();decorationEditor.closeDialogs(); }
    function folderFromUrl(url) { return decodeURIComponent(url.toString().replace(/^file:\/\/(localhost)?/, "")); }
    Dialogs.FolderDialog {
        acceptLabel:I18n.tr("Застосувати"); rejectLabel:I18n.tr("Скасувати");
        id: folderDialog
        title: I18n.tr("Виберіть папку")
        onAccepted: {
            if (!editor.entry || editor.separator) return;
            const path = editor.folderFromUrl(selectedFolder);
            editor.update("path", path);
            if (editor.entry.name === I18n.tr("Папка")) editor.update("name", path.split("/").filter(part => part.length).pop() || "/");
        }
    }
    Dialogs.FileDialog {
        acceptLabel:I18n.tr("Застосувати"); rejectLabel:I18n.tr("Скасувати");
        id: iconDialog
        title: I18n.tr("Виберіть іконку")
        fileMode: Dialogs.FileDialog.OpenFile
        nameFilters: [I18n.tr("Іконки (*.png *.svg *.jpg *.jpeg *.PNG *.SVG *.JPG *.JPEG)")]
        onAccepted: { if (editor.entry && !editor.separator) editor.update("customIcon", selectedFile.toString()); }
    }
    contentItem: ColumnLayout {
        RowLayout {
            visible: !editor.separator
            AppIcon { id: iconPreview; entry: editor.entry; iconRoot: editor.iconRoot; revision: editor.revision; Layout.preferredWidth: 48; Layout.preferredHeight: 48 }
            TextField { Layout.fillWidth: true;Layout.minimumWidth:0; placeholderText: I18n.tr("Назва ярлика"); text: editor.value("name", ""); onTextEdited: editor.update("name", text) }
        }
        RowLayout {
            visible: !!editor.entry && editor.entry.kind === "folder"
            TextField { Layout.fillWidth: true;Layout.minimumWidth:0; placeholderText: I18n.tr("/home/… або ~/…"); text: editor.value("path", ""); onTextEdited: editor.update("path", text) }
            Button { text: I18n.tr("Папка…"); onClicked: folderDialog.open() }
        }
        TextField { visible: !!editor.entry && editor.entry.kind === "command"; Layout.fillWidth: true;Layout.minimumWidth:0; placeholderText: I18n.tr("Команда / скрипт"); text: editor.value("command", ""); onTextEdited: editor.update("command", text) }
        RowLayout {
            visible: !editor.separator
            TextField { Layout.fillWidth: true;Layout.minimumWidth:0; placeholderText: I18n.tr("Системна іконка або шлях до файлу"); text: editor.value("customIcon", ""); onTextEdited: editor.update("customIcon", text) }
        }
        Flow {
            Layout.fillWidth:true;spacing:4
            visible: !editor.separator
            Button { text: I18n.tr("Іконки…"); onClicked: editor.chooseIcon() }
            Button { text: I18n.tr("Файл…"); onClicked: iconDialog.open() }
            Button { text: I18n.tr("Стандартна"); onClicked: editor.resetIcon() }
        }
        Label { visible: !editor.separator; Layout.fillWidth: true;Layout.minimumWidth:0; wrapMode: Text.WordWrap; color: editor.foreground; text: I18n.tr("Файл іконки копіюється при збереженні (до 10 MiB).") }
        Label { visible: !editor.separator && iconPreview.failed; Layout.fillWidth: true;Layout.minimumWidth:0; wrapMode: Text.WordWrap; color: editor.foreground; text: I18n.tr("Не вдалося відобразити іконку; використано стандартну.") }
        DecorationEditor {
            id:decorationEditor;Layout.fillWidth:true;Layout.maximumWidth:editor.availableWidth;Layout.minimumWidth:0;visible:!editor.separator
            target:editor.entry;perItem:true;globalSettings:editor.globalDecorations
            revision:editor.revision;foreground:editor.foreground;backgroundColor:editor.backgroundColor;accent:editor.accent;iconRoot:editor.iconRoot
            onChanged:editor.changed()
        }
        TextField {
            objectName:"repeatCommandField";visible:!editor.separator;Layout.fillWidth:true
            placeholderText:I18n.tr("Команда для Shift-запуску (необов’язково)");maximumLength:8192
            text:editor.value("repeatCommand","");onTextEdited:editor.update("repeatCommand",text)
        }
        Label {
            visible:!editor.separator;Layout.fillWidth:true;Layout.minimumWidth:0;wrapMode:Text.WordWrap;color:editor.foreground
            text:I18n.tr("Shift+клік / Shift+Enter: наприклад google-chrome-stable --new-window. Порожнє поле — звичайний запуск програми.")
        }
        TextField {visible:!editor.separator;Layout.fillWidth:true;Layout.minimumWidth:0;placeholderText:I18n.tr("Точний class/app ID вікна (необов’язково)");maximumLength:200;text:editor.value("windowClass","");onTextEdited:editor.update("windowClass",text)}
        ColumnLayout {
            visible:editor.separator;Layout.fillWidth:true
            ComboBox {
                Layout.fillWidth:true;Layout.minimumWidth:0;model:[I18n.tr("Тільки лінія"),I18n.tr("Лінія з текстом"),I18n.tr("Тільки текст")]
                currentIndex:Math.max(0,["line","lineText","text"].indexOf(editor.value("displayMode","line")))
                onActivated:editor.update("displayMode",["line","lineText","text"][currentIndex])
            }
            TextField {Layout.fillWidth:true;Layout.minimumWidth:0;placeholderText:I18n.tr("Текст перегородки");maximumLength:256;text:editor.value("text","");onTextEdited:editor.update("text",text)}
            CheckBox {text:I18n.tr("Жирний шрифт");checked:editor.value("bold",true);onToggled:editor.update("bold",checked)}
            ComboBox {
                Layout.fillWidth:true;Layout.minimumWidth:0;model:[I18n.tr("Ліворуч / на початку"),I18n.tr("По центру"),I18n.tr("Праворуч / у кінці")]
                currentIndex:Math.max(0,["left","center","right"].indexOf(editor.value("textAlign","center")))
                onActivated:editor.update("textAlign",["left","center","right"][currentIndex])
            }
            ComboBox {
                Layout.fillWidth:true;Layout.minimumWidth:0;model:[I18n.tr("Текст: accent теми"),I18n.tr("Текст: foreground"),I18n.tr("Текст: власний колір")]
                currentIndex:Math.max(0,["accent","foreground","custom"].indexOf(editor.value("textColorRole","accent")))
                onActivated:{if(currentIndex===2 && !editor.value("textColor","")) editor.update("textColor",editor.accent.toString());editor.update("textColorRole",["accent","foreground","custom"][currentIndex]);}
            }
            TextField {Layout.fillWidth:true;Layout.minimumWidth:0;enabled:editor.value("textColorRole","accent")==="custom";placeholderText:I18n.tr("Колір тексту #rrggbb");text:editor.value("textColor","");onTextEdited:editor.update("textColor",text)}
            Label {Layout.fillWidth:true;Layout.minimumWidth:0;wrapMode:Text.WordWrap;text:I18n.tr("Текст обмежується вільним проміжком; збільште відступи для великих заголовків.");color:editor.foreground}
        }
        GridLayout {
            visible: editor.separator
            columns: 4
            Repeater {
                model: [{key:"fontSize",label:I18n.tr("Шрифт, px"),min:6,max:48,scale:1,defaultValue:14},
                        {key:"textGap",label:I18n.tr("Від тексту до лінії"),min:0,max:48,scale:1,defaultValue:6},
                        {key:"textOpacity",label:I18n.tr("Непрозорість тексту, %"),min:0,max:1,scale:100,defaultValue:1},
                        {key:"position",label:I18n.tr("Між рядами"),min:0,max:1000,scale:100,defaultValue:1},
                        {key:"length",label:I18n.tr("Довжина, %"),min:1,max:100,scale:1,defaultValue:70},
                        {key:"thickness",label:I18n.tr("Товщина, px"),min:1,max:16,scale:1,defaultValue:1},
                        {key:"opacity",label:I18n.tr("Непрозорість, %"),min:0,max:1,scale:100,defaultValue:0.4},
                        {key:"offset",label:I18n.tr("Зсув X, px"),min:-2000,max:2000,scale:1,defaultValue:0}]
                delegate: ColumnLayout {
                    id: field
                    required property var modelData
                    Layout.columnSpan: 2
                    Label { text: field.modelData.label; color: editor.foreground }
                    WheelSpinBox {
                        Layout.fillWidth: true
                        editable: true
                        from: field.modelData.min * field.modelData.scale
                        to: field.modelData.max * field.modelData.scale
                        value: Math.round(editor.value(field.modelData.key, field.modelData.defaultValue) * field.modelData.scale)
                        textFromValue: (value, locale) => Number((field.modelData.key === "opacity" || field.modelData.key === "textOpacity") ? value : value / field.modelData.scale).toLocaleString(locale, "f", field.modelData.scale === 100 && (field.modelData.key !== "opacity" && field.modelData.key !== "textOpacity") ? 2 : 0)
                        valueFromText: (text, locale) => Math.round(Number.fromLocaleString(locale, text) * ((field.modelData.key === "opacity" || field.modelData.key === "textOpacity") ? 1 : field.modelData.scale))
                        // Opacity displays percentages; position accepts fractional row boundaries.
                        onValueModified: editor.update(field.modelData.key, value / field.modelData.scale)
                    }
                }
            }
            CheckBox {
                Layout.columnSpan: 4; text: I18n.tr("Автоматичний колір теми")
                checked: editor.value("autoColor", !editor.value("color", ""))
                onToggled: {
                    if (!checked && !editor.value("color", "")) editor.update("color", editor.separatorForeground.toString());
                    editor.update("autoColor", checked);
                }
            }
            TextField { Layout.columnSpan: 4; Layout.fillWidth: true;Layout.minimumWidth:0; enabled: !editor.value("autoColor", !editor.value("color", "")); placeholderText: I18n.tr("Ручний колір #rrggbb"); text: editor.value("color", ""); onTextEdited: editor.update("color", text) }
        }
        Item {
            visible: editor.separator
            Layout.fillWidth: true;Layout.minimumWidth:0; Layout.preferredHeight: Math.max(32,editor.value("fontSize",14)+8); clip:true
            SeparatorLine { entry: editor.entry || ({}); areaWidth: parent.width; standalonePreview:true;pitch:24;gap:24;y:(parent.height-height)/2;foregroundColor:editor.foreground; themeColor: editor.separatorForeground; revision: editor.revision }
        }
    }
}
