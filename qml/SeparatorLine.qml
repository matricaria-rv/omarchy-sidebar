pragma ComponentBehavior: Bound
import QtQuick

Rectangle {
    required property var entry
    required property real areaWidth
    required property real pitch
    property real gap: 0
    required property color themeColor
    property int revision: 0
    function value(key, fallback) { return revision >= 0 && entry[key] !== undefined ? entry[key] : fallback; }
    width: areaWidth * value("length", 70) / 100
    height: value("thickness", 1)
    x: (areaWidth - width) / 2 + value("offset", 0)
    y: value("position", 1) * pitch - gap / 2 - height / 2
    opacity: value("opacity", 0.4)
    color: value("autoColor", !value("color", "")) ? themeColor : (value("color", "") || themeColor)
    // No pointer handler, MouseArea, focus or layout participation.
}
