pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import "GridLayout.js" as GridLayout

FocusScope {
    id: canvas
    required property var editor
    readonly property color background:editor.previewColor("background")
    readonly property color foreground:editor.previewColor("foreground")
    readonly property color accent:editor.previewColor("accent")
    readonly property color separatorColor:editor.draft && editor.draft.appearance.autoTheme===false ? accent : editor.separatorForeground
    readonly property int canonicalColumns: editor.revision >= 0 && editor.draft ? editor.draft.appearance.columns : 3
    readonly property int canonicalRows: editor.revision >= 0 && editor.draft ? editor.draft.appearance.rows : 12
    readonly property bool sideways: editor.revision >= 0 && !!editor.draft && GridLayout.horizontal(editor.draft.appearance.side || "right")
    readonly property var viewSize: GridLayout.dimensions(canonicalColumns,canonicalRows,sideways)
    readonly property int columns: viewSize.columns
    readonly property int rows: viewSize.rows
    readonly property real cellSize: editor.revision >= 0 && editor.draft ? Math.max(editor.draft.appearance.iconSize,editor.draft.appearance.cellSize||editor.draft.appearance.iconSize) : 72
    readonly property real gapSize: editor.revision>=0 && editor.draft ? editor.draft.appearance.spacing : 12
    readonly property real blockSpacing: editor.revision>=0 && editor.draft && editor.draft.appearance.blockSpacing!==undefined ? editor.draft.appearance.blockSpacing : 48
    readonly property var gridExtent: GridLayout.extent(canonicalColumns,canonicalRows,sideways,pitch,gapSize,blockSpacing,editor.separators)
    readonly property real pitch: cellSize + gapSize
    property int hoverGap: -1
    property var activeMenu: null
    readonly property bool previewVisible: editor.placing && hoverGap > 0
    property alias scroll: scroll
    property alias contentSurface: content
    function gapAt(x, y) {
        const gaps=GridLayout.gaps(canonicalColumns,canonicalRows,sideways,pitch,gapSize,blockSpacing,editor.separators);
        const hit=gaps.find(g=>x>=g.x && x<g.x+g.width && y>=g.y && y<g.y+g.height);
        return hit ? hit.position : -1;
    }
    Keys.onPressed: event => {if(event.key===Qt.Key_PageUp) canvas.editor.nextDraftPage(-1);else if(event.key===Qt.Key_PageDown) canvas.editor.nextDraftPage(1);else event.accepted=false;}
    Keys.onEscapePressed: event => { if (canvas.editor.placing) canvas.editor.cancelPlacement(); else event.accepted = false; }
    Connections {
        target: canvas.editor
        function onPlacingChanged() { canvas.hoverGap = -1; if (canvas.editor.placing) canvas.forceActiveFocus(); }
    }
    ScrollView {
        id: scroll
        anchors.fill: parent; clip: true
        contentWidth: content.implicitWidth; contentHeight: content.implicitHeight
        Flickable {
            id:gridViewport;clip:true;boundsBehavior:Flickable.StopAtBounds
            contentWidth:scroll.contentWidth;contentHeight:scroll.contentHeight
            GridWheelHandler { viewport:gridViewport; scrollView: scroll; sideways: canvas.sideways; step: canvas.pitch; onPageStep: delta => canvas.editor.nextDraftPage(delta) }
            Item {
                id: content
                implicitWidth: canvas.gridExtent.width
                implicitHeight: canvas.gridExtent.height
                Repeater {
                    model: canvas.columns * canvas.rows
                    delegate: Rectangle {
                        id: cell
                        required property int index
                        readonly property var canonical: GridLayout.unproject(Math.floor(index/canvas.columns),index%canvas.columns,canvas.canonicalColumns,canvas.sideways)
                        readonly property int canonicalIndex: canonical.row*canvas.canonicalColumns+canonical.column
                        property var entry: canvas.editor.itemAt(canonicalIndex, canvas.editor.revision)
                        visible: canonical.row<canvas.canonicalRows
                        readonly property var pixel: GridLayout.pixel(canonical.row,canonical.column,canvas.canonicalColumns,canvas.sideways,canvas.pitch,canvas.gapSize,canvas.blockSpacing,canvas.editor.separators)
                        x: pixel.x; y: pixel.y
                        width: canvas.cellSize; height: canvas.cellSize; radius: 8
                        color: canvas.background
                        border.color: canvas.editor.cell === canonicalIndex && !canvas.editor.selectedSeparatorId ? canvas.accent : Qt.rgba(canvas.foreground.r,canvas.foreground.g,canvas.foreground.b,0.35)
                        AppIcon { anchors.centerIn: parent; width:canvas.editor.draft?canvas.editor.draft.appearance.iconSize:48;height:width; visible: !!cell.entry; entry: cell.entry; iconRoot: canvas.editor.iconRoot; revision: canvas.editor.revision }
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
                        readonly property var geometry: GridLayout.separatorFrame(modelData,canvas.canonicalColumns,canvas.canonicalRows,canvas.sideways,canvas.pitch,canvas.gapSize,content.width,canvas.blockSpacing,canvas.editor.separators)
                        x: geometry.x-6; y: geometry.y-6
                        width: geometry.width+12; height: geometry.height+12
                        opacity: canvas.editor.movingSeparatorId === modelData.id ? 0.25 : 1
                        z: 2
                        SeparatorLine {
                            id: line
                            entry: decoration.modelData; areaWidth: content.width; pitch: canvas.pitch; gap: canvas.gapSize
                            x: 6; y: 6
                            columns: canvas.canonicalColumns; rows: canvas.canonicalRows; sideways: canvas.sideways; blockSpacing: canvas.blockSpacing; foregroundColor: canvas.foreground
                            allowHover:!canvas.editor.placing;layoutSeparators:canvas.editor.separators; themeColor: canvas.separatorColor; revision: canvas.editor.revision
                        }
                        Rectangle {
                            anchors.fill: parent
                            visible: canvas.editor.selectedSeparatorId === decoration.modelData.id
                            color: "transparent"; border.color: canvas.accent; radius: 3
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
                            MenuItem { objectName: "moveSeparatorAction-" + decoration.modelData.id; text: I18n.tr("Перемістити між рядами"); onTriggered: canvas.editor.beginMove(decoration.modelData.id) }
                            MenuItem { objectName: "deleteSeparatorAction-" + decoration.modelData.id; text: I18n.tr("Видалити перегородку"); onTriggered: canvas.editor.removeSeparator(decoration.modelData.id) }
                        }
                    }
                }
                Repeater {
                    model: GridLayout.gaps(canvas.canonicalColumns,canvas.canonicalRows,canvas.sideways,canvas.pitch,canvas.gapSize,canvas.blockSpacing,canvas.editor.separators)
                    delegate: Rectangle {
                        id: gap
                        required property var modelData
                        x: modelData.x; y: modelData.y
                        width: modelData.width; height: modelData.height; z: 3
                        visible: canvas.editor.placing
                        color: Qt.rgba(canvas.accent.r,canvas.accent.g,canvas.accent.b,hit.containsMouse ? 0.18 : 0.05)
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
                    delegate: SeparatorLine { required property var modelData; entry: modelData; areaWidth: content.width; pitch: canvas.pitch; gap: canvas.gapSize; columns: canvas.canonicalColumns; rows: canvas.canonicalRows; sideways: canvas.sideways; blockSpacing: canvas.blockSpacing; foregroundColor: canvas.foreground; layoutSeparators:canvas.editor.separators; themeColor: canvas.separatorColor }
                }
                SeparatorLine {
                    columns: canvas.canonicalColumns; rows: canvas.canonicalRows; sideways: canvas.sideways; blockSpacing: canvas.blockSpacing; foregroundColor: canvas.foreground
                    objectName: "placementPreview"
                    allowHover:false
                    visible: canvas.previewVisible; z: 4
                    entry: canvas.editor.previewSeparator(canvas.hoverGap)
                    areaWidth: content.width; pitch: canvas.pitch; gap: canvas.gapSize
                    layoutSeparators:canvas.editor.separators; themeColor: canvas.separatorColor; revision: canvas.editor.revision
                }
            }
        }
    }
}
