pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

FloatingWindow {
    id: window
    required property var controller
    property var draft: null
    property int cell: 0
    property var dragged: null
    property int draggedIndex: -1
    property int revision: 0
    property int selectedSeparator: -1
    property string iconRoot: ""
    readonly property var separators: revision >= 0 && draft ? (draft.pages[0].separators || []) : []
    readonly property var editingEntry: selectedSeparator >= 0 ? (separators[selectedSeparator] || null) : itemAt(cell, revision)
    readonly property bool saving: controller.saveStatus === "Збереження…"
    function acceptSaved(config) {
        draft = JSON.parse(JSON.stringify(config));
        selectedSeparator = Math.min(selectedSeparator, (draft.pages[0].separators || []).length - 1);
        revision++;
    }
    visible: false
    title: "Omarchy Sidebar — Налаштування"
    implicitWidth: Math.min(980, screen ? screen.width - 40 : 980)
    implicitHeight: Math.min(760, screen ? screen.height - 40 : 760)
    color: window.controller.background
    function showSettings() {
        console.info("settings show requested visible=" + visible);
        if (!window.controller.config) {
            console.warn("settings show rejected: configuration not loaded");
            return {visible: false, reason: "configuration not loaded"};
        }
        window.controller.close();
        const reused = visible;
        if (!reused) {
            window.controller.saveStatus = "";
            cell = 0;
            selectedSeparator = -1;
            dragged = null;
            draggedIndex = -1;
            draft = JSON.parse(JSON.stringify(window.controller.config));
        }
        minimized = false;
        visible = true;
        console.info("settings show result visible=" + visible + " reused=" + reused);
        return {visible: visible, reused: reused};
    }
    onVisibleChanged: console.info("settings visibility=" + visible)
    onBackingWindowVisibleChanged: console.info("settings mapped=" + backingWindowVisible)
    function itemAt(index, currentRevision) {
        if (!draft || index < 0 || index >= draft.appearance.columns * draft.appearance.rows) return null;
        return draft.pages[0].items.find(i => i.row === Math.floor(index / draft.appearance.columns) && i.column === index % draft.appearance.columns) || null;
    }
    function put(index, item, sourceIndex) {
        if (!draft || !item || index < 0 || index >= draft.appearance.columns * draft.appearance.rows) return;
        var items = draft.pages[0].items;
        var target = itemAt(index);
        var source = sourceIndex >= 0 ? itemAt(sourceIndex) : null;
        if (source === target && source) return;
        if (source) {
            let oldRow = source.row, oldColumn = source.column;
            source.row = Math.floor(index / draft.appearance.columns); source.column = index % draft.appearance.columns;
            if (target) { target.row = oldRow; target.column = oldColumn; }
        } else {
            if (target) items.splice(items.indexOf(target), 1);
            let added = JSON.parse(JSON.stringify(item));
            added.row = Math.floor(index / draft.appearance.columns); added.column = index % draft.appearance.columns;
            items.push(added);
        }
        revision++;
    }
    function remove(index) {
        var item = itemAt(index);
        if (item) draft.pages[0].items.splice(draft.pages[0].items.indexOf(item), 1);
        revision++;
    }
    function addFolder(openDialog) {
        if (itemAt(cell)) {
            let empty = -1;
            for (let i = 0; i < draft.appearance.columns * draft.appearance.rows; ++i) {
                if (!itemAt(i)) { empty = i; break; }
            }
            if (empty < 0) { controller.error = "Немає вільної клітинки для папки. Збільште сітку або звільніть клітинку."; return; }
            cell = empty;
        }
        selectedSeparator = -1;
        put(cell, {kind:"folder", name:"Папка", path:Quickshell.env("HOME"), icon:"folder"}, -1);
        if (openDialog !== false) propertyEditor.chooseFolder();
    }
    function addSeparator() {
        if (!draft.pages[0].separators) draft.pages[0].separators = [];
        draft.pages[0].separators.push({kind:"separator", position:Math.floor(cell / draft.appearance.columns) + 1, length:70, thickness:1, opacity:0.4, color:"", offset:0});
        selectedSeparator = draft.pages[0].separators.length - 1;
        revision++;
    }
    function removeSelected() {
        if (selectedSeparator >= 0) { draft.pages[0].separators.splice(selectedSeparator, 1); selectedSeparator = -1; revision++; }
        else remove(cell);
    }
    ColumnLayout {
        anchors.fill: parent; anchors.margins: 16
        TabBar {
            id: tabs; Layout.fillWidth: true
            TabButton { text: "Програми" }
            TabButton { text: "Зовнішній вигляд" }
            TabButton { text: "Поведінка" }
        }
        StackLayout {
            enabled: !window.saving
            currentIndex: tabs.currentIndex; Layout.fillWidth: true; Layout.fillHeight: true
            RowLayout {
                ColumnLayout {
                    Layout.preferredWidth: 320; Layout.fillHeight: true
                    TextField { id: search; Layout.fillWidth: true; placeholderText: "Пошук програм…" }
                    ListView {
                        Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                        model: DesktopEntries.applications.values.filter(e => !e.noDisplay && e.name.toLowerCase().includes(search.text.toLowerCase())).sort((a,b) => a.name.localeCompare(b.name))
                        delegate: Rectangle {
                            id: appRow
                            required property var modelData
                            width: ListView.view.width; height: 48
                            color: rowMouse.containsMouse ? "#334455" : "transparent"
                            property var payload: ({kind: "desktop", desktopId: modelData.id, name: modelData.name, icon: modelData.icon})
                            Row { spacing: 10; anchors.verticalCenter: parent.verticalCenter
                                Image { width: 32; height: 32; source: Quickshell.iconPath(appRow.modelData.icon, "application-x-executable") }
                                Label { width: 260; text: appRow.modelData.name; elide: Text.ElideRight; color: window.controller.foreground }
                            }
                            MouseArea {
                                id: rowMouse; anchors.fill: parent; hoverEnabled: true
                                drag.target: ghost
                                onPressed: { window.dragged = appRow.payload; window.draggedIndex = -1; }
                                onReleased: { ghost.Drag.drop(); ghost.x = 0; ghost.y = 0; window.dragged = null; window.draggedIndex = -1; }
                                onCanceled: { ghost.Drag.cancel(); ghost.x = 0; ghost.y = 0; window.dragged = null; }
                                onDoubleClicked: window.put(window.cell, appRow.payload, -1)
                            }
                            Item { id: ghost; width: 32; height: 32; Drag.active: rowMouse.drag.active; Drag.hotSpot.x: 16; Drag.hotSpot.y: 16; Drag.keys: ["sidebar-item"] }
                        }
                    }
                    Label { text: "Власна команда / скрипт"; color: window.controller.foreground }
                    TextField { id: customName; placeholderText: "Назва"; Layout.fillWidth: true }
                    TextField { id: customCommand; placeholderText: "Команда sh або шлях до скрипту"; Layout.fillWidth: true }
                    TextField { id: customIcon; placeholderText: "Назва системної іконки (необов’язково)"; Layout.fillWidth: true }
                    Button {
                        text: "Додати у вибрану клітинку"; enabled: customName.text.trim() !== "" && customCommand.text.trim() !== ""
                        onClicked: window.put(window.cell, {kind: "command", name: customName.text, command: customCommand.text, icon: customIcon.text || "application-x-executable"}, -1)
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    RowLayout {
                        Button { text: "+ Папка"; onClicked: window.addFolder() }
                        Button { text: "+ Перегородка"; onClicked: window.addSeparator() }
                    }
                    Label { text: "Перетягніть програму. Подвійний клік — додати. ПКМ — видалити."; wrapMode: Text.WordWrap; Layout.fillWidth: true; color: window.controller.foreground }
                    ScrollView {
                        Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                        Item {
                            implicitWidth: editGrid.width
                            implicitHeight: editGrid.height
                            Grid {
                            id: editGrid
                            columns: window.revision >= 0 && window.draft ? window.draft.appearance.columns : 3; spacing: 8
                            Repeater {
                                model: window.revision >= 0 && window.draft ? window.draft.appearance.columns * window.draft.appearance.rows : 0
                                delegate: Rectangle {
                                    id: gridCell
                                    required property int index
                                    property var entry: { return window.itemAt(index, window.revision); }
                                    width: 72; height: 72; radius: 8
                                    color: "#223344"; border.color: window.cell === index ? window.controller.accent : "#556677"
                                    AppIcon { anchors.centerIn: parent; width: 40; height: 40; visible: !!gridCell.entry; entry: gridCell.entry; iconRoot: window.iconRoot; revision: window.revision }
                                    MouseArea {
                                        id: cellMouse; anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; hoverEnabled: true
                                        drag.target: cellGhost
                                        onPressed: mouse => {
                                            window.cell = gridCell.index;
                                            window.selectedSeparator = -1;
                                            window.dragged = mouse.button === Qt.LeftButton ? gridCell.entry : null; window.draggedIndex = gridCell.index;
                                            if (mouse.button === Qt.RightButton) window.remove(gridCell.index);
                                        }
                                        onReleased: { cellGhost.Drag.drop(); cellGhost.x = 0; cellGhost.y = 0; window.dragged = null; window.draggedIndex = -1; }
                                        onCanceled: { cellGhost.Drag.cancel(); cellGhost.x = 0; cellGhost.y = 0; window.dragged = null; }
                                    }
                                    Item { id: cellGhost; width: 40; height: 40; Drag.active: cellMouse.drag.active && !!window.dragged; Drag.keys: ["sidebar-item"]; Drag.hotSpot.x: 20; Drag.hotSpot.y: 20 }
                                    DropArea { anchors.fill: parent; keys: ["sidebar-item"]; onDropped: drop => { if (window.dragged) { window.put(gridCell.index, window.dragged, window.draggedIndex); drop.acceptProposedAction(); } } }
                                    ToolTip.visible: cellMouse.containsMouse && !!entry
                                    ToolTip.text: entry ? entry.name : ""
                                }
                            }
                            }
                            Repeater {
                                model: window.separators
                                delegate: SeparatorLine {
                                    required property var modelData
                                    entry: modelData; areaWidth: editGrid.width; pitch: 80; gap: 8
                                    themeColor: window.controller.foreground; revision: window.revision
                                }
                            }
                        }
                    }
                    RowLayout {
                        ComboBox {
                            Layout.fillWidth: true
                            model: ["Іконка у клітинці"].concat(window.separators.map((entry, index) => "Перегородка " + (index + 1)))
                            currentIndex: window.selectedSeparator + 1
                            onActivated: window.selectedSeparator = currentIndex - 1
                        }
                        Button { text: "Видалити"; onClicked: window.removeSelected() }
                    }
                    ScrollView {
                        Layout.fillWidth: true
                        Layout.preferredHeight: window.editingEntry ? Math.min(300, propertyEditor.implicitHeight) : 0
                        visible: !!window.editingEntry
                        clip: true
                        ItemEditor {
                            id: propertyEditor
                            objectName: "itemEditor"
                            width: parent.width
                            entry: window.editingEntry; foreground: window.controller.foreground; accent: window.controller.accent
                            iconRoot: window.iconRoot; revision: window.revision
                            onChanged: window.revision++
                        }
                    }
                    Label { text: "Зменшення сітки зберігає іконки поза її межами."; color: window.controller.foreground }
                }
            }
            ScrollView {
                clip: true
                ColumnLayout {
                    width: window.width - 60
                    Repeater {
                        model: [{key:"columns",label:"Стовпчики",min:1,max:12},{key:"rows",label:"Рядки",min:1,max:40},{key:"iconSize",label:"Розмір іконок",min:16,max:128},{key:"spacing",label:"Відступи",min:0,max:48},{key:"radius",label:"Заокруглення",min:0,max:64}]
                        delegate: RowLayout {
                            id: formRow1
                            required property var modelData
                            Label { text: formRow1.modelData.label; color: window.controller.foreground; Layout.preferredWidth: 210 }
                            SpinBox { from: formRow1.modelData.min; to: formRow1.modelData.max; editable: true; value: window.draft ? window.draft.appearance[formRow1.modelData.key] : from; onValueModified: { window.draft.appearance[formRow1.modelData.key] = value; if (formRow1.modelData.key === "radius") window.draft.appearance.followBarStyle = false; window.cell = Math.min(window.cell, window.draft.appearance.columns * window.draft.appearance.rows - 1); window.revision++; } }
                        }
                    }
                    CheckBox {
                        text: "Наслідувати оформлення верхньої панелі (alpha, рамка, заокруглення)"
                        checked: window.revision >= 0 && window.draft ? !!window.draft.appearance.followBarStyle : true
                        onToggled: { window.draft.appearance.followBarStyle = checked; window.revision++; }
                    }
                    RowLayout {
                        Label { text: "Непрозорість"; color: window.controller.foreground; Layout.preferredWidth: 210 }
                        Slider { from: 0.1; to: 1; value: window.draft ? window.draft.appearance.opacity : 0.95; onMoved: { window.draft.appearance.opacity = value; window.draft.appearance.followBarStyle = false; window.revision++; } }
                    }
                    CheckBox { text: "Кольори активної теми Omarchy"; checked: window.draft ? window.draft.appearance.autoTheme : true; onToggled: window.draft.appearance.autoTheme = checked }
                    Repeater {
                        model: [{key:"background",label:"Тло"},{key:"foreground",label:"Текст"},{key:"accent",label:"Акцент"}]
                        delegate: RowLayout {
                            id: formRow2
                            required property var modelData
                            Label { text: formRow2.modelData.label; color: window.controller.foreground; Layout.preferredWidth: 210 }
                            TextField { text: window.draft ? window.draft.appearance[formRow2.modelData.key] : ""; placeholderText: "#rrggbb"; onTextEdited: window.draft.appearance[formRow2.modelData.key] = text }
                        }
                    }
                }
            }
            ScrollView {
                clip: true
                ColumnLayout {
                    width: window.width - 60
                    Repeater {
                        model: [{key:"toggleKey",label:"Відкрити / закрити"},{key:"settingsKey",label:"Налаштування"}]
                        delegate: RowLayout {
                            id: formRow3
                            required property var modelData
                            Layout.fillWidth: true
                            Label { text: formRow3.modelData.label; color: window.controller.foreground; Layout.preferredWidth: 250 }
                            TextField {
                                Layout.fillWidth: true
                                Layout.preferredWidth: 480
                                text: window.draft ? window.draft.behavior[formRow3.modelData.key] : ""
                                onTextEdited: window.draft.behavior[formRow3.modelData.key] = text
                            }
                        }
                    }
                    Label { text: "Формат: SUPER + SHIFT + Z. Конфліктні комбінації відхиляються."; color: window.controller.foreground }
                    Repeater {
                        model: [{key:"edgeWidth",label:"Ширина зони, px",min:1,max:24},{key:"edgeStart",label:"Початок зони, % висоти",min:0,max:99},{key:"edgeEnd",label:"Кінець зони, % висоти",min:1,max:100},{key:"openDelay",label:"Затримка відкриття, мс",min:0,max:3000},{key:"hideDelay",label:"Затримка приховування, мс",min:0,max:3000},{key:"animationDuration",label:"Анімація, мс",min:0,max:2000}]
                        delegate: RowLayout {
                            id: formRow4
                            required property var modelData
                            Label { text: formRow4.modelData.label; color: window.controller.foreground; Layout.preferredWidth: 250 }
                            SpinBox { from: formRow4.modelData.min; to: formRow4.modelData.max; editable: true; value: window.draft ? window.draft.behavior[formRow4.modelData.key] : from; onValueModified: window.draft.behavior[formRow4.modelData.key] = value }
                        }
                    }
                    CheckBox { text: "Автозапуск"; checked: window.draft ? window.draft.behavior.autostart : true; onToggled: window.draft.behavior.autostart = checked }
                    CheckBox { text: "Блокувати у повноекранному режимі"; checked: window.draft ? window.draft.behavior.blockFullscreen : true; onToggled: window.draft.behavior.blockFullscreen = checked }
                }
            }
        }
        Label { text: window.controller.error || window.controller.saveStatus; visible: text !== ""; color: window.controller.error ? "#ff7777" : window.controller.foreground; wrapMode: Text.WordWrap; Layout.fillWidth: true }
        RowLayout {
            Item { Layout.fillWidth: true }
            Button { text: "Закрити"; onClicked: window.visible = false }
            Button { text: "Зберегти"; enabled: !!window.draft && !window.saving; onClicked: window.controller.save(window.draft) }
        }
    }
}
