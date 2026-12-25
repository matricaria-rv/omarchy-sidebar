import QtQuick
import QtQuick.Controls

Control {
    id:surface
    required property color backgroundColor
    required property color foreground
    required property color accent
    palette.window:backgroundColor
    palette.windowText:foreground
    palette.base:backgroundColor
    palette.alternateBase:backgroundColor
    palette.text:foreground
    palette.placeholderText:Qt.rgba(foreground.r,foreground.g,foreground.b,0.65)
    palette.button:backgroundColor
    palette.buttonText:foreground
    palette.highlight:accent
    palette.highlightedText:backgroundColor
    background:Rectangle {color:surface.backgroundColor}
}
