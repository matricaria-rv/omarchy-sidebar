import QtQuick

WheelHandler {
    id: handler
    required property var scrollView
    property bool sideways: false
    property real step: 60
    enabled: sideways
    target: null
    onWheel: event => {
        const view = scrollView.contentItem as Flickable;
        if (!view) return;
        const delta = event.pixelDelta.x || event.pixelDelta.y || (event.angleDelta.x || event.angleDelta.y) / 120 * step;
        view.contentX = Math.max(0, Math.min(Math.max(0, view.contentWidth-view.width), view.contentX-delta));
        event.accepted = true;
    }
}
