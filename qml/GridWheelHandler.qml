import QtQuick

WheelHandler {
    id: handler
    required property var scrollView
    property bool sideways: false
    property real step: 60
    signal pageStep(int delta)
    enabled: true
    target: null
    onWheel: event => {
        if(event.modifiers & Qt.ShiftModifier) { pageStep((event.angleDelta.y||event.pixelDelta.y||event.angleDelta.x||event.pixelDelta.x)>0 ? -1 : 1);event.accepted=true;return; }
        if(!sideways) { event.accepted=false;return; }
        const view = scrollView.contentItem as Flickable;
        if (!view) return;
        const delta = event.pixelDelta.x || event.pixelDelta.y || (event.angleDelta.x || event.angleDelta.y) / 120 * step;
        view.contentX = Math.max(0, Math.min(Math.max(0, view.contentWidth-view.width), view.contentX-delta));
        event.accepted = true;
    }
}
