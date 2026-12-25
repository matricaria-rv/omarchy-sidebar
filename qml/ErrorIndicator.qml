pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell

Rectangle {
    id: badge
    required property var controller
    property string side: "right"
    property bool active: true
    property int selected: 0
    property alias detailsWindow: details
    readonly property bool hovered: pointer.hovered || detailHover.hovered
    visible: controller.errors.count > 0 && (controller.behavior.errorMode || "indicator") !== "log"
    color: "#854f54"; radius: 3
    Label { anchors.fill: parent; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; text: I18n.tr("ПОМИЛКА") + (badge.controller.errors.count>1 ? " ("+badge.controller.errors.count+")" : ""); color: badge.controller.foreground; font.pixelSize: 11 }
    HoverHandler { id: pointer }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.RightButton; onClicked: badge.controller.clearErrors() }
    onHoveredChanged: { if (hovered) closeTimer.stop(); else closeTimer.restart(); }
    property bool closing: false
    function popupEdges() { return side === "left" ? Edges.Right|Edges.Top : side === "top" ? Edges.Bottom|Edges.Right : Edges.Top|Edges.Left; }
    function popupGravity() { return side === "left" ? Edges.Right|Edges.Top : side === "top" ? Edges.Bottom|Edges.Left : Edges.Top|Edges.Left; }
    function popupAdjustment() { return PopupAdjustment.All; }
    Timer { id: closeTimer; interval: 120; onTriggered: badge.closing = true }
    Connections { target: pointer; function onHoveredChanged() { if(pointer.hovered) badge.closing=false; } }
    Connections { target: badge.controller.errors; function onCountChanged() { badge.selected=Math.max(0,Math.min(badge.selected,badge.controller.errors.count-1)); } }
    PopupWindow {
        id: details
        anchor.item: badge
        anchor.edges: badge.popupEdges()
        anchor.gravity: badge.popupGravity()
        anchor.adjustment: badge.popupAdjustment()
        implicitWidth: Math.max(1,Math.min(440,screen ? screen.width-24 : 440))
        implicitHeight: Math.max(1,Math.min(320,screen ? screen.height-24 : 320))
        color: "transparent"
        grabFocus: false
        visible: badge.active && badge.visible && ((badge.controller.behavior.errorMode === "full") || (!badge.closing && badge.hovered))
        Rectangle {
            anchors.fill: parent; color: badge.controller.background; radius: 8; border.width: 1; border.color: badge.controller.accent
            HoverHandler { id: detailHover }
            ColumnLayout {
                anchors.fill: parent; anchors.margins: 12
                RowLayout {
                    Button { text: "‹"; enabled: badge.selected>0; onClicked: badge.selected-- }
                    Label { Layout.fillWidth: true; color: badge.controller.foreground; text: Math.min(badge.selected+1,badge.controller.errors.count)+" / "+badge.controller.errors.count }
                    Button { text: "›"; enabled: badge.selected<badge.controller.errors.count-1; onClicked: badge.selected++ }
                    Button { text: I18n.tr("Очистити"); onClicked: badge.controller.clearErrors() }
                }
                ScrollView {
                    id: errorScroll
                    Layout.fillWidth: true; Layout.fillHeight: true; clip: true
                    contentWidth: availableWidth
                    Label {
                        width: errorScroll.availableWidth; color: badge.controller.foreground; wrapMode: Text.WrapAnywhere; textFormat: Text.PlainText
                        text: { const entry=badge.controller.errors.entries[Math.min(badge.selected,badge.controller.errors.count-1)]; return entry ? I18n.message(entry.message)+(entry.repeats>1 ? I18n.tr("\nПовторів: ")+entry.repeats : "") : ""; }
                    }
                }
            }
        }
    }
}
