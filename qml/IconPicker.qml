pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs as Dialogs
import Quickshell
import Quickshell.Io

FloatingWindow {
    id: picker
    property color foreground: "#c0caf5"
    property color background: "#1a1b26"
    property color accent: "#7aa2f7"
    property var targetEntry: null
    property var icons: []
    property var filtered: []
    property var selectedIcon: null
    property string error: ""
    property string themeName: ""
    property bool busy: false
    property bool catalogLoaded:false
    property string cacheKey:""
    property string scanKey:""
    onCacheKeyChanged:{catalogLoaded=false;if(visible && !worker.running) reloadCatalog();}
    function reloadCatalog(){if(worker.running)return;icons=[];filtered=[];error="";catalogLoaded=false;busy=true;scanKey=cacheKey;worker.running=true;}
    property var catalogCommand: ["python3", Quickshell.shellPath("../scripts/icon_catalog.py")]
    signal chosen(string value)
    title: I18n.tr("Omarchy Sidebar — Icon Picker")
    implicitWidth: Math.min(760, screen ? screen.width - 40 : 760)
    implicitHeight: Math.min(600, screen ? screen.height - 40 : 600)
    color: background
    visible: false
    function openFor(entry) {
        targetEntry = entry; selectedIcon = null; error = ""; minimized = false; visible = true;
        search.forceActiveFocus();
        if (!catalogLoaded && !worker.running) reloadCatalog(); else filterIcons();
    }
    function applySelection() {
        if (!selectedIcon || !targetEntry) return;
        chosen(/^[A-Za-z0-9_.+-]+$/.test(selectedIcon.name) && Quickshell.hasThemeIcon(selectedIcon.name) ? selectedIcon.name : selectedIcon.path);
        visible = false;
    }
    function filterIcons() {
        const needle = search.text.trim().toLocaleLowerCase();
        const key = categories.currentValue || "all";
        filtered = icons.filter(icon => (key === "all" || icon.category === key) && icon.name.toLocaleLowerCase().includes(needle));
    }
    function displaySource(icon) { return icon ? (Quickshell.hasThemeIcon(icon.name) ? Quickshell.iconPath(icon.name) : icon.path) : ""; }
    Process {
        id: worker
        command: picker.catalogCommand
        stdout: SplitParser {
            onRead: data => {
                try {
                    const result = JSON.parse(data);
                    if (result.error) picker.error = result.error;
                    picker.icons = picker.icons.concat(result.icons || []);
                    picker.themeName = result.theme || picker.themeName;
                    picker.busy = !result.done;
                    filterTimer.restart();
                } catch (error) { picker.error = String(error); }
            }
        }
        onExited: (code, status) => { picker.busy = false;picker.catalogLoaded=code===0 && !picker.error && picker.scanKey===picker.cacheKey; if (code !== 0 && !picker.error) picker.error = "Не вдалося прочитати каталог іконок (" + code + ")."; }
        stderr: SplitParser { onRead: data => console.warn("icon catalog: " + data) }
    }
    onVisibleChanged: {
        if (!visible) {
            fileDialog.close();
            if (worker.running) worker.running = false;
            busy = false;
        }
    }
    Timer { id: filterTimer; interval: 100; onTriggered: picker.filterIcons() }
    Dialogs.FileDialog {
        acceptLabel:I18n.tr("Застосувати"); rejectLabel:I18n.tr("Скасувати");
        id: fileDialog
        title: I18n.tr("Виберіть власну іконку")
        fileMode: Dialogs.FileDialog.OpenFile
        nameFilters: [I18n.tr("Іконки (*.png *.svg *.jpg *.jpeg *.PNG *.SVG *.JPG *.JPEG)")]
        onAccepted: { if (picker.targetEntry) picker.chosen(selectedFile.toString()); picker.visible = false; }
    }
    ThemeSurface {
        anchors.fill:parent;padding:12
        backgroundColor:picker.background;foreground:picker.foreground;accent:picker.accent
        contentItem:ColumnLayout {
        Keys.onEscapePressed: picker.visible = false
        RowLayout {
            Button {text:"↻";enabled:!picker.busy;onClicked:picker.reloadCatalog();ToolTip.visible:hovered;ToolTip.text:I18n.tr("Оновити каталог іконок")}
            TextField { id: search; objectName: "iconSearch"; Layout.fillWidth: true; placeholderText: I18n.tr("Пошук іконки за назвою…"); onTextChanged: filterTimer.restart() }
            ComboBox {
                id: categories; objectName: "iconCategory"; textRole: "label"; valueRole: "key"
                model: [{key:"all",label:I18n.tr("Усі")},{key:"folders",label:I18n.tr("Папки")},{key:"applications",label:I18n.tr("Програми")},{key:"devices",label:I18n.tr("Пристрої")},{key:"documents",label:I18n.tr("Документи")},{key:"actions",label:I18n.tr("Дії")},{key:"other",label:I18n.tr("Інші")}]
                onActivated: filterTimer.restart()
            }
        }
        Label { text: picker.busy ? I18n.tr("Пошук установлених іконок…") : picker.filtered.length + I18n.tr(" іконок · ") + picker.themeName; color: picker.foreground }
        GridView {
            id: grid
            objectName: "iconGrid"
            Layout.fillWidth: true; Layout.fillHeight: true; clip: true
            cellWidth: 104; cellHeight: 94; cacheBuffer: 100; reuseItems: true
            model: picker.filtered
            ScrollBar.vertical: ScrollBar {}
            delegate: Rectangle {
                id: tile
                objectName: "iconTile"
                required property var modelData
                width: grid.cellWidth - 4; height: grid.cellHeight - 4; radius: 6
                color: picker.selectedIcon && picker.selectedIcon.name === modelData.name ? picker.accent : "transparent"
                Column {
                    anchors.fill: parent; anchors.margins: 4; spacing: 4
                    Image { anchors.horizontalCenter: parent.horizontalCenter; width: 48; height: 48; sourceSize: Qt.size(48,48); asynchronous: true; source: picker.displaySource(tile.modelData); fillMode: Image.PreserveAspectFit }
                    Label { width: parent.width; text: tile.modelData.name; elide: Text.ElideRight; color: picker.foreground; horizontalAlignment: Text.AlignHCenter }
                }
                MouseArea { anchors.fill: parent; onClicked: picker.selectedIcon = tile.modelData; onDoubleClicked: { picker.selectedIcon = tile.modelData; picker.applySelection(); } }
                ToolTip.visible: hover.hovered; ToolTip.text: modelData.name
                HoverHandler { id: hover }
            }
        }
        RowLayout {
            Image { Layout.preferredWidth: 56; Layout.preferredHeight: 56; sourceSize: Qt.size(56,56); asynchronous: true; source: picker.displaySource(picker.selectedIcon); fillMode: Image.PreserveAspectFit }
            Label { Layout.fillWidth: true; text: picker.selectedIcon ? picker.selectedIcon.name : I18n.tr("Оберіть іконку"); color: picker.foreground; elide: Text.ElideMiddle }
        }
        Label { visible: picker.error !== ""; text: I18n.message(picker.error); color: picker.foreground; wrapMode: Text.WordWrap; Layout.fillWidth: true }
        RowLayout {
            Button { text: I18n.tr("Власний файл…"); onClicked: fileDialog.open() }
            Button { text: I18n.tr("Стандартна"); onClicked: { if (picker.targetEntry) picker.chosen(""); picker.visible = false; } }
            Item { Layout.fillWidth: true }
            Button { text: I18n.tr("Скасувати"); onClicked: picker.visible = false }
            Button { objectName: "applyIcon"; text: I18n.tr("Застосувати"); enabled: !!picker.selectedIcon; onClicked: picker.applySelection() }
        }
    }
    }
}
