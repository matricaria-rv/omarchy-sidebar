pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import "GridLayout.js" as GridLayout

FocusScope {
    id: canvas
    required property var editor
    readonly property int canonicalColumns: editor.revision >= 0 && editor.draft ? editor.draft.appearance.columns : 3
    readonly property int canonicalRows: editor.revision >= 0 && editor.draft ? editor.draft.appearance.rows : 12
    readonly property bool sideways: editor.revision >= 0 && !!editor.draft && GridLayout.horizontal(editor.draft.appearance.side || "right")
    readonly property var viewSize: GridLayout.dimensions(canonicalColumns,canonicalRows,sideways)
    readonly property int columns: viewSize.columns
    readonly property int rows: viewSize.rows
    readonly property real cellSize: editor.revision >= 0 && editor.draft ? Math.max(56, editor.draft.appearance.iconSize + 24) : 72
    readonly property real gapSize: 12
    readonly property real pitch: cellSize + gapSize
    property int hoverGap: -1
    property var activeMenu: null
    readonly property bool previewVisible: editor.placing && hoverGap > 0
    property alias scroll: scroll
    property alias contentSurface: content
    function gapAt(x, y) {
        const gaps=GridLayout.gaps(canonicalColumns,canonicalRows,sideways,pitch,gapSize);
        const hit=gaps.find(g=>x>=g.x && x<g.x+g.width && y>=g.y && y<g.y+g.height);
        return hit ? hit.position : -1;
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
        GridWheelHandler { scrollView: scroll; sideways: canvas.sideways; step: canvas.pitch }
        Item {
            id: content
            implicitWidth: canvas.columns * canvas.pitch - canvas.gapSize
            implicitHeight: canvas.rows * canvas.pitch - canvas.gapSize
            Repeater {
                model: canvas.columns * canvas.rows
                delegate: Rectangle {
                    id: cell
                    required property int index
                    readonly property var canonical: GridLayout.unproject(Math.floor(index/canvas.columns),index%canvas.columns,canvas.canonicalColumns,canvas.sideways)
                    readonly property int canonicalIndex: canonical.row*canvas.canonicalColumns+canonical.column
                    property var entry: canvas.editor.itemAt(canonicalIndex, canvas.editor.revision)
                    visible: canonical.row<canvas.canonicalRows
                    x: (index % canvas.columns) * canvas.pitch; y: Math.floor(index / canvas.columns) * canvas.pitch
                    width: canvas.cellSize; height: canvas.cellSize; radius: 8
                    color: canvas.editor.controller.background
                    border.color: canvas.editor.cell === canonicalIndex && !canvas.editor.selectedSeparatorId ? canvas.editor.controller.accent : Qt.rgba(canvas.editor.controller.foreground.r,canvas.editor.controller.foreground.g,canvas.editor.controller.foreground.b,0.35)
                    AppIcon { anchors.centerIn: parent; width: parent.width - 16; height: parent.height - 16; visible: !!cell.entry; entry: cell.entry; iconRoot: canvas.editor.iconRoot; revision: canvas.editor.revision }
                    MouseArea {
                        id: cellMouse
                        anchors.fill: parent; acceptedButtons: Qt.LeftButton | Qt.RightButton; hoverEnabled: true
                        enabled: !canvas.editor.placing
                        drag.target: ghost
                        onPressed: mouse => {
                            canvas.editor.selectCell(cell.canonicalIndex);
                            canvas.editor.dragged = mouse.button === Qt.LeftButton ? cell.entry : null;
                            canvas.editor.draggedIndex = cell.canonicalIndex;
                            if (mouse.button === Qt.RightButton) canvas.editor.remove(cell.canonicalIndex);
                        }
                        onReleased: { ghost.Drag.drop(); ghost.x = 0; ghost.y = 0; canvas.editor.dragged = null; canvas.editor.draggedIndex = -1; }
                        onCanceled: { ghost.Drag.cancel(); ghost.x = 0; ghost.y = 0; canvas.editor.dragged = null; }
                    }
                    Item { id: ghost; width: 40; height: 40; Drag.active: cellMouse.drag.active && !!canvas.editor.dragged; Drag.keys: ["sidebar-item"]; Drag.hotSpot.x: 20; Drag.hotSpot.y: 20 }
                    DropArea { anchors.fill: parent; enabled: !canvas.editor.placing; keys: ["sidebar-item"]; onDropped: drop => { if (canvas.editor.dragged) { canvas.editor.put(cell.canonicalIndex, canvas.editor.dragged, canvas.editor.draggedIndex); drop.acceptProposedAction(); } } }
                    ToolTip.visible: cellMouse.containsMouse && !!entry
                    ToolTip.text: entry ? entry.name : ""
                }
            }
            Repeater {
                model: canvas.editor.separators
                delegate: Item {
                    id: decoration
                    required property var modelData
                    readonly property var geometry: GridLayout.separator(modelData,canvas.canonicalColumns,canvas.canonicalRows,canvas.sideways,canvas.pitch,canvas.gapSize,content.width)
                    x: geometry.x-6; y: geometry.y-6
                    width: geometry.width+12; height: geometry.height+12
                    opacity: canvas.editor.movingSeparatorId === modelData.id ? 0.25 : 1
                    z: 2
                    SeparatorLine {
                        id: line
                        entry: decoration.modelData; areaWidth: content.width; pitch: canvas.pitch; gap: canvas.gapSize
                        x: 6; y: 6
                        columns: canvas.canonicalColumns; rows: canvas.canonicalRows; sideways: canvas.sideways
                        themeColor: canvas.editor.separatorForeground; revision: canvas.editor.revision
                    }
                    Rectangle {
                        anchors.fill: parent
                        visible: canvas.editor.selectedSeparatorId === decoration.modelData.id
                        color: "transparent"; border.color: canvas.editor.controller.accent; radius: 3
                    }
                    MouseArea {
                        anchors.fill: parent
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
                model: GridLayout.gaps(canvas.canonicalColumns,canvas.canonicalRows,canvas.sideways,canvas.pitch,canvas.gapSize)
                delegate: Rectangle {
                    id: gap
                    required property var modelData
                    x: modelData.x; y: modelData.y
                    width: modelData.width; height: modelData.height; z: 3
                    visible: canvas.editor.placing
                    color: Qt.rgba(canvas.editor.controller.accent.r,canvas.editor.controller.accent.g,canvas.editor.controller.accent.b,hit.containsMouse ? 0.18 : 0.05)
                    MouseArea {
                        id: hit; anchors.fill: parent; hoverEnabled: true
                        onEntered: canvas.hoverGap = gap.modelData.position
                        onExited: { if (canvas.hoverGap === gap.modelData.position) canvas.hoverGap = -1; }
                        onClicked: mouse => { if (mouse.button === Qt.LeftButton) canvas.editor.confirmPlacement(gap.modelData.position); }
                    }
                }
            }
            Repeater {
                model: GridLayout.automatic(canvas.editor.separators,canvas.canonicalColumns,canvas.canonicalRows,canvas.sideways,canvas.editor.draft ? canvas.editor.draft.appearance : ({})).filter(e=>!canvas.previewVisible || e.position!==canvas.hoverGap)
                delegate: SeparatorLine { required property var modelData; entry: modelData; areaWidth: content.width; pitch: canvas.pitch; gap: canvas.gapSize; columns: canvas.canonicalColumns; rows: canvas.canonicalRows; sideways: canvas.sideways; themeColor: canvas.editor.separatorForeground }
            }
            SeparatorLine {
                columns: canvas.canonicalColumns; rows: canvas.canonicalRows; sideways: canvas.sideways
                objectName: "placementPreview"
                visible: canvas.previewVisible; z: 4
                entry: canvas.editor.previewSeparator(canvas.hoverGap)
                areaWidth: content.width; pitch: canvas.pitch; gap: canvas.gapSize
                themeColor: canvas.editor.separatorForeground; revision: canvas.editor.revision
            }
        }
    }
}
