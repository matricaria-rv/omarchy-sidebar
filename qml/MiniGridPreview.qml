pragma ComponentBehavior: Bound
import QtQuick
import "GridLayout.js" as GridLayout

Item {
    id: preview
    required property var config
    required property color foreground
    required property color accent
    property int revision: 0
    readonly property int n: revision >= 0 && config ? config.appearance.columns : 3
    readonly property int rows: revision >= 0 && config ? config.appearance.rows : 12
    readonly property bool sideways: revision >= 0 && config ? GridLayout.horizontal(config.appearance.side || "right") : false
    readonly property var dims: GridLayout.dimensions(n,rows,sideways)
    readonly property real pitch: Math.min(16,width/dims.columns,height/dims.rows)
    Repeater {
        model: preview.dims.columns*preview.dims.rows
        delegate: Rectangle {
            required property int index
            readonly property var base: GridLayout.unproject(Math.floor(index/preview.dims.columns),index%preview.dims.columns,preview.n,preview.sideways)
            readonly property bool occupied: preview.revision>=0 && preview.config ? preview.config.pages[0].items.some(i=>i.row===base.row && i.column===base.column) : false
            x: (index%preview.dims.columns)*preview.pitch; y: Math.floor(index/preview.dims.columns)*preview.pitch
            width: Math.max(1,preview.pitch-2); height: width
            color: occupied ? preview.foreground : preview.accent
            opacity: base.row>=preview.rows ? 0.06 : occupied ? 0.9 : Math.floor(base.row/preview.n)%2 ? 0.2 : 0.4
        }
    }
}
