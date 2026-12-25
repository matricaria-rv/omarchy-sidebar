pragma ComponentBehavior: Bound
import QtQuick
import "GridLayout.js" as GridLayout

Item {
    id: preview
    required property var config
    property var page: config ? config.pages[0] : null
    required property color foreground
    required property color accent
    property int revision: 0
    readonly property int n: revision >= 0 && config ? config.appearance.columns : 3
    readonly property int rows: revision >= 0 && config ? config.appearance.rows : 12
    readonly property bool sideways: revision >= 0 && config ? GridLayout.horizontal(config.appearance.side || "right") : false
    readonly property var dims: GridLayout.dimensions(n,rows,sideways)
    readonly property real unit: revision>=0 && config ? Math.max(config.appearance.iconSize,config.appearance.cellSize||0)+config.appearance.spacing : 60
    readonly property real gap: revision>=0 && config ? config.appearance.spacing : 12
    readonly property real blockSpacing: revision>=0 && config && config.appearance.blockSpacing!==undefined ? config.appearance.blockSpacing : 48
    readonly property var extent: GridLayout.extent(n,rows,sideways,unit,gap,blockSpacing,page ? page.separators||[] : [])
    readonly property real scaleFactor: Math.min(width/extent.width,height/extent.height)
    Repeater {
        model: preview.dims.columns*preview.dims.rows
        delegate: Rectangle {
            required property int index
            readonly property var base: GridLayout.unproject(Math.floor(index/preview.dims.columns),index%preview.dims.columns,preview.n,preview.sideways)
            readonly property bool occupied: preview.revision>=0 && preview.config ? (preview.page ? preview.page.items : []).some(i=>i.row===base.row && i.column===base.column) : false
            readonly property var pixel: GridLayout.pixel(base.row,base.column,preview.n,preview.sideways,preview.unit,preview.gap,preview.blockSpacing,preview.page ? preview.page.separators||[] : [])
            x: pixel.x*preview.scaleFactor; y: pixel.y*preview.scaleFactor
            width: Math.max(1,(preview.unit-preview.gap)*preview.scaleFactor); height: width
            color: occupied ? preview.foreground : preview.accent
            opacity: base.row>=preview.rows ? 0.06 : occupied ? 0.9 : Math.floor(base.row/preview.n)%2 ? 0.2 : 0.4
        }
    }
}
