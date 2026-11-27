pragma ComponentBehavior: Bound
import QtQuick
import Quickshell

Image {
    id: image
    property var entry: null
    property string iconRoot: ""
    property int revision: 0
    readonly property string overrideIcon: revision >= 0 && entry ? (entry.customIcon || "") : ""
    readonly property string defaultIcon: entry ? (entry.icon || (entry.kind === "folder" ? "folder" : "application-x-executable")) : "application-x-executable"
    readonly property url requestedSource: {
        if (overrideIcon.startsWith("icons/")) return iconRoot ? iconRoot + overrideIcon : Quickshell.iconPath(defaultIcon, "application-x-executable");
        if (overrideIcon.startsWith("file:")) return overrideIcon;
        if (overrideIcon.startsWith("/") || overrideIcon.startsWith("~/")) {
            const path = String(overrideIcon.startsWith("~/") ? Quickshell.env("HOME") + overrideIcon.substring(1) : overrideIcon);
            return "file://" + path.split("/").map(part => encodeURIComponent(part)).join("/");
        }
        return Quickshell.iconPath(overrideIcon || defaultIcon, "application-x-executable");
    }
    property bool failed: false
    onRequestedSourceChanged: failed = false
    source: failed ? Quickshell.iconPath(defaultIcon, "application-x-executable") : requestedSource
    onStatusChanged: { if (status === Image.Error && !failed) failed = true; }
    fillMode: Image.PreserveAspectFit
}
