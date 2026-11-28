pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls

FocusScope {
    id: canvas
    required property var editor
    readonly property int columns: editor.draft ? editor.draft.appearance.columns : 3
    readonly property int rows: editor.draft ? editor.draft.appearance.rows : 12
    readonly property real cellSize: editor.draft ? Math.max(56, editor.draft.appearance.iconSize + 24) : 72
    readonly property real gapSize: 12
    readonly property real pitch: cellSize + gapSize
    property int hoverGap: -1
    property var activeMenu: null
    readonly property bool previewVisible: editor.placing && hoverGap > 0
    property alias scroll: scroll
    property alias contentSurface: content
    function gapAt(x, y) {
        if (x < 0 || x > content.width || y < 0) return -1;
        const row = Math.floor(y / pitch);
        return row < rows - 1 && y - row * pitch >= cellSize ? row + 1 : -1;
    }
    Keys.onEscapePressed: event => { if (canvas.editor.placing) canvas.editor.cancelPlacement(); else event.accepted = false; }
    Connections {
        target: canvas.editor
        function onPlacingChanged() { canvas.hoverGap = -1; if (canvas.editor.placing) canvas.forceActiveFocus(); }
    }
    ScrollView {
        id: scroll
        anchors.fill: parent; clip: true
        contentWidth: content.implicitWidth; contentHeight: content.implicitHeight
        Item {
            id: content
            implicitWidth: canvas.columns * canvas.pitch - canvas.gapSize
            implicitHeight: canvas.rows * canvas.pitch - canvas.gapSize
            Repeater {
                model: canvas.columns * canvas.rows
                delegate: Rectangle {
                    id: cell
                    required property int index
                    property var entry: canvas.editor.itemAt(index, canvas.editor.revision)
                    x: (index % canvas.columns) * canvas.pitch; y: Math.floor(index / canvas.columns) * canvas.pitch
                    width: canvas.cellSize; height: canvas.cellSize; radius: 8
                    color: "#223344"
                    border.color: canvas.editor.cell === index && !canvas.editor.selectedSeparatorId ? canvas.editor.controller.accent : "#556677"
                    AppIcon { anchors.centerIn: parent; width: parent.width - 16; height: parent.height - 16; visible: !!cell.entry; entry: cell.entry; iconRoot: canvas.editor.iconRoot; revision: canvas.editor.revision }
                    MouseArea {
                        id: cellMouse
                        anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; hoverEnabled: true
                        enabled: !canvas.editor.placing
                        drag.target: ghost
                        onPressed: mouse => {
                            canvas.editor.selectCell(cell.index);
                            canvas.editor.dragged = mouse.button === Qt.LeftButton ? cell.entry : null;
                            canvas.editor.draggedIndex = cell.index;
                            if (mouse.button === Qt.RightButton) canvas.editor.remove(cell.index);
                        }
                        onReleased: { ghost.Drag.drop(); ghost.x = 0; ghost.y = 0; canvas.editor.dragged = null; canvas.editor.draggedIndex = -1; }
                        onCanceled: { ghost.Drag.cancel(); ghost.x = 0; ghost.y = 0; canvas.editor.dragged = null; }
                    }
                    Item { id: ghost; width: 40; height: 40; Drag.active: cellMouse.drag.active && !!canvas.editor.dragged; Drag.keys: ["sidebar-item"]; Drag.hotSpot.x: 20; Drag.hotSpot.y: 20 }
                    DropArea { anchors.fill: parent; enabled: !canvas.editor.placing; keys: ["sidebar-item"]; onDropped: drop => { if (canvas.editor.dragged) { canvas.editor.put(cell.index, canvas.editor.dragged, canvas.editor.draggedIndex); drop.acceptProposedAction(); } } }
                    ToolTip.visible: cellMouse.containsMouse && !!entry
                    ToolTip.text: entry ? entry.name : ""
                }
            }
            Repeater {
                model: canvas.editor.separators
                delegate: Item {
                    id: decoration
                    required property var modelData
                    width: content.width; height: Math.max(16, (modelData.thickness || 1) + 10)
                    y: (modelData.position === undefined ? 1 : modelData.position) * canvas.pitch - canvas.gapSize / 2 - height / 2
                    opacity: canvas.editor.movingSeparatorId === modelData.id ? 0.25 : 1
                    z: 2
                    SeparatorLine {
                        id: line
                        entry: decoration.modelData; areaWidth: content.width; pitch: canvas.pitch; gap: canvas.gapSize
                        y: (decoration.height - height) / 2
                        themeColor: canvas.editor.separatorForeground; revision: canvas.editor.revision
                    }
                    Rectangle {
                        x: line.x - 4; y: 0; width: line.width + 8; height: parent.height
                        visible: canvas.editor.selectedSeparatorId === decoration.modelData.id
                        color: "transparent"; border.color: canvas.editor.controller.accent; radius: 3
                    }
                    MouseArea {
                        x: line.x - 6; width: line.width + 12; height: parent.height
                        enabled: !canvas.editor.placing
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: mouse => { canvas.editor.selectSeparator(decoration.modelData.id); if (mouse.button === Qt.RightButton) { canvas.activeMenu = menu; menu.popup(); } }
                    }
                    Menu {
                        id: menu
                        popupType: Popup.Item
                        MenuItem { objectName: "moveSeparatorAction-" + decoration.modelData.id; text: "Перемістити між рядами"; onTriggered: canvas.editor.beginMove(decoration.modelData.id) }
                        MenuItem { objectName: "deleteSeparatorAction-" + decoration.modelData.id; text: "Видалити перегородку"; onTriggered: canvas.editor.removeSeparator(decoration.modelData.id) }
                    }
                }
            }
            Repeater {
                model: Math.max(0, canvas.rows - 1)
                delegate: Rectangle {
                    id: gap
                    required property int index
                    x: 0; y: (index + 1) * canvas.pitch - canvas.gapSize
                    width: content.width; height: canvas.gapSize; z: 3
                    visible: canvas.editor.placing
                    color: Qt.rgba(0.5, 0.6, 0.8, hit.containsMouse ? 0.18 : 0.05)
                    MouseArea {
                        id: hit; anchors.fill: parent; hoverEnabled: true
                        onEntered: canvas.hoverGap = gap.index + 1
                        onExited: { if (canvas.hoverGap === gap.index + 1) canvas.hoverGap = -1; }
                        onClicked: mouse => { if (mouse.button === Qt.LeftButton) canvas.editor.confirmPlacement(gap.index + 1); }
                    }
                }
            }
            SeparatorLine {
                objectName: "placementPreview"
                visible: canvas.previewVisible; z: 4
                entry: canvas.editor.previewSeparator(canvas.hoverGap)
                areaWidth: content.width; pitch: canvas.pitch; gap: canvas.gapSize
                themeColor: canvas.editor.separatorForeground; revision: canvas.editor.revision
            }
        }
    }
}
