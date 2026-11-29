pragma ComponentBehavior: Bound
import QtQuick
import "GridLayout.js" as GridLayout

Rectangle {
    required property var entry
    required property real areaWidth
    required property real pitch
    property real gap: 0
    required property color themeColor
    property int revision: 0
    property int columns: 3
    property int rows: 12
    property bool sideways: false
    readonly property var geometry: revision >= 0 ? GridLayout.separator(entry,columns,rows,sideways,pitch,gap,areaWidth) : ({})
    function value(key, fallback) { return revision >= 0 && entry[key] !== undefined ? entry[key] : fallback; }
    width: geometry.width
    height: geometry.height
    x: geometry.x
    y: geometry.y
    opacity: value("opacity", 0.4)
    color: value("autoColor", !value("color", "")) ? themeColor : (value("color", "") || themeColor)
    // No pointer handler, MouseArea, focus or layout participation.
}
