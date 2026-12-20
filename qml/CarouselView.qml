pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import "CarouselLayout.js" as Carousel
import "GridLayout.js" as GridLayout
import "BlockCarousel.js" as Blocks

LauncherKeyScope {
    id: view
    required property var controller
    property bool autoFocus:true
    focus:autoFocus
    onMoveRequested:(dx,dy)=>move(dx,dy)
    onLaunchRequested:forceNew=>controller.launch(controller.selected,forceNew)
    onPageRequested:delta=>controller.nextPage(delta)
    onCloseRequested:controller.close?controller.close():null
    onVisibleChanged:if(visible && autoFocus)Qt.callLater(forceActiveFocus)
    property bool circular:false
    property bool sideways:false
    readonly property var a:controller.appearance
    readonly property bool rowUnit:!circular && a.carouselUnit==="row"
    readonly property bool blockMode:circular && (a.circularRows||1)>1
    readonly property real iconSize:a.iconSize||48
    readonly property real cellSize:Math.max(iconSize,a.cellSize||iconSize)
    readonly property real gap:a.spacing===undefined?12:a.spacing
    readonly property real cellPitch:cellSize+gap
    readonly property real pitch:Math.max(cellSize,controller.separators.reduce((size,s)=>s.displayMode && s.displayMode!=="line" && s.text?Math.max(size,(s.fontSize||14)+8):size,0))+gap+(rowUnit?(a.blockSpacing===undefined?48:a.blockSpacing):0)
    readonly property bool loop:!!a.carouselLoop
    readonly property int duration:a.carouselDuration===undefined?180:a.carouselDuration
    readonly property string position:a.circularPosition||"center"
    readonly property var arc:Carousel.arc(position)
    readonly property real angularOffset:a.circularAngularOffset||0
    readonly property real heroSize:iconSize*1.35
    readonly property var blockMetrics:Blocks.metrics(a,controller.separators)
    readonly property var circleGeometry:Blocks.geometry(a,width,height,controller.separators,blockMode)
    readonly property var orbit:circleGeometry
    readonly property bool grouped:rowUnit || blockMode
    readonly property var heroCenter:Carousel.hero(position,orbit,heroSize,a.heroOffsetX||0,a.heroOffsetY||0)
    readonly property real angleStep:Blocks.angleStep(orbit.radius,blockMode?blockMetrics.halfDiagonal*2:cellSize,blockMode?(a.blockSpacing===undefined?48:a.blockSpacing):gap)
    readonly property var allSeparators:controller.separators.concat(GridLayout.automatic(controller.separators,a.columns||3,a.rows||12,false,a))
    readonly property var slots:blockMode?Blocks.blocks(controller.items,allSeparators,a.columns||3,a.rows||12,a.circularRows||1):Carousel.slots(controller.items,allSeparators,a.columns||3,a.rows||12,rowUnit?"row":"icon")
    readonly property var blockBoundaries:blockMode?slots.reduce((all,block,index)=>all.concat((block.before||[]).map(entry=>({entry:entry,index:index-0.5})),(block.after||[]).map(entry=>({entry:entry,index:index+0.5}))),[]):[]
    readonly property int selectedSlot:Carousel.slotFor(slots,controller.selected)
    property real cursor:0
    property bool initialized:false
    property int shownSlot:-1
    readonly property var selectedEntry:controller.items[controller.selected]||null
    readonly property real outerRadius:circleGeometry.outer
    readonly property real innerRadius:circleGeometry.inner
    readonly property var boundaryAngles:circular && a.arcBoundarySeparators?[arc.center-arc.sweep/2,arc.center+arc.sweep/2]:[]
    signal hoveredChanged(bool hovered)
    clip:true
    function unavailable(entry){return !!entry && !!controller.isUnavailable && controller.isUnavailable(entry);}
    function sync() {
        const next=Math.max(0,selectedSlot);
        if(!initialized){cursor=next;initialized=true;}
        else cursor+=Carousel.distance(next,cursor,slots.length,loop);
        shownSlot=next;
    }
    function step(delta) {
        for(let i=0;i<Math.min(Math.abs(delta),slots.length);i++) controller.selected=blockMode?Blocks.advance(slots,controller.selected,delta,loop):grouped?Carousel.shiftSlot(slots,controller.selected,delta,loop):Carousel.step(slots,controller.selected,delta,loop);
    }
    function move(dx,dy) {
        const angle=arc.center+angularOffset+Carousel.distance(selectedSlot,cursor,slots.length,loop)*angleStep+90;
        controller.selected=blockMode?Blocks.move(slots,controller.selected,dx,dy,angle,loop):Carousel.move(slots,controller.selected,dx,dy,grouped,sideways,loop);
    }
    function pick(index,forceNew) {
        if(index<0)return;
        forceActiveFocus();
        const selected=controller.selected===index;controller.selected=index;
        if(forceNew || selected)controller.launch(index,forceNew);
    }
    onSelectedSlotChanged:sync()
    onSlotsChanged:{initialized=false;sync();}
    Component.onCompleted:{sync();if(autoFocus)Qt.callLater(forceActiveFocus);}
    Behavior on cursor {enabled:view.initialized;NumberAnimation{duration:view.duration;easing.type:Easing.OutCubic}}
    CarouselWheelHandler {onStepped:delta=>view.step(delta);onPageStep:delta=>view.controller.nextPage(delta)}
    CircularBackdrop {
        anchors.fill:parent;visible:view.circular && view.a.carouselBackground!==false
        orbit:view.orbit;outerRadius:view.outerRadius;innerRadius:view.innerRadius
        ring:view.a.circularBackgroundShape==="ring"
        fillColor:Qt.rgba(view.controller.background.r,view.controller.background.g,view.controller.background.b,view.controller.surfaceOpacity===undefined?0.95:view.controller.surfaceOpacity)
        borderColor:view.a.borderColor||view.controller.foreground;borderWidth:view.a.borderVisible===false?0:view.a.borderWidth===undefined?1:view.a.borderWidth
    }
    Repeater {
        model:view.slots
        delegate:Loader {
            id:slot
            required property var modelData
            required property int index
            readonly property real distance:Carousel.distance(index,view.cursor,view.slots.length,view.loop)
            readonly property real phase:distance+(view.circular?view.angularOffset/view.angleStep:0)
            readonly property real angle:view.arc.center+phase*view.angleStep
            readonly property real viewportLimit:view.circular?view.arc.sweep/2/view.angleStep:(view.sideways?view.width:view.height)/2/view.pitch+1
            readonly property real limit:view.loop?Math.min(viewportLimit,view.slots.length/2):viewportLimit
            active:Math.abs(phase)<=limit+1
            visible:active && (!view.circular || Math.abs(phase)<=limit)
            width:view.blockMode?view.blockMetrics.width:view.circular || !view.rowUnit ? view.cellSize : view.sideways?view.cellSize:view.width
            height:view.blockMode?view.blockMetrics.height:view.circular || !view.rowUnit ? view.cellSize : view.sideways?view.height:view.cellSize
            x:view.circular ? view.orbit.x+Math.cos(angle*Math.PI/180)*view.orbit.radius-width/2 : view.sideways?view.width/2+distance*view.pitch-width/2:(view.width-width)/2
            y:view.circular ? view.orbit.y+Math.sin(angle*Math.PI/180)*view.orbit.radius-height/2 : view.sideways?(view.height-height)/2:view.height/2+distance*view.pitch-height/2
            opacity:view.circular || view.loop ? Math.min(1,Math.max(0,(limit-Math.abs(phase))*2)) : 1
            rotation:view.blockMode?angle+90:0
            sourceComponent:Item {
                Repeater {
                    model:slot.modelData.cells
                    delegate:Item {
                        id:cell
                        required property var modelData
                        required property int index
                        objectName:"carousel-cell-"+modelData.sourceIndex
                        width:view.iconSize;height:width
                        x:slot.modelData.kind==="block"?modelData.localColumn*view.blockMetrics.pitch+(view.cellSize-width)/2:view.rowUnit && !view.sideways?(slot.width-(view.a.columns||3)*view.cellPitch+view.gap)/2+index*view.cellPitch+(view.cellSize-width)/2:(slot.width-width)/2
                        y:slot.modelData.kind==="block"?modelData.localRow*view.blockMetrics.ypitch+(view.cellSize-height)/2:view.rowUnit && view.sideways?(slot.height-(view.a.columns||3)*view.cellPitch+view.gap)/2+index*view.cellPitch+(view.cellSize-height)/2:(slot.height-height)/2
                        visible:!!modelData.entry
                        RunningIndicator {anchors.fill:parent;iconSize:cell.width;appearance:view.a;themeAccent:view.controller.accent;entry:cell.modelData.entry;iconRoot:view.controller.iconRoot;running:!!cell.modelData.entry && view.a.showRunning!==false && view.controller.isRunning(cell.modelData.entry);hovered:hit.containsMouse;selected:view.controller.selected===cell.modelData.sourceIndex}
                        AppIcon {objectName:"carousel-icon-"+cell.modelData.sourceIndex;anchors.fill:parent;anchors.margins:2;entry:cell.modelData.entry;iconRoot:view.controller.iconRoot;rotation:view.blockMode?(view.a.carouselRotateIcons?0:-slot.rotation):view.circular && !!view.a.carouselRotateIcons?slot.angle+90:0}
                        Text {anchors.right:parent.right;anchors.top:parent.top;text:"!";color:"#bd7777";visible:view.unavailable(cell.modelData.entry)}
                        LauncherMouseArea {id:hit;anchors.fill:parent;onLaunchRequested:forceNew=>view.pick(cell.modelData.sourceIndex,forceNew)}
                        ToolTip.visible:hit.containsMouse;ToolTip.text:cell.modelData.entry?cell.modelData.entry.name+(view.unavailable(cell.modelData.entry)?" — недоступно":"")+" — ЛКМ: вибрати; повторний ЛКМ: запустити":""
                    }
                }
                RadialSeparator {
                    objectName:"rotating-separator-"+(slot.modelData.entry?slot.modelData.entry.id:"")
                    width:view.outerRadius-view.innerRadius;height:width;labelLimit:view.iconSize
                    readonly property real radialOffset:(view.outerRadius+view.innerRadius)/2-view.orbit.radius
                    x:(parent.width-width)/2+Math.cos(slot.angle*Math.PI/180)*radialOffset
                    y:(parent.height-height)/2+Math.sin(slot.angle*Math.PI/180)*radialOffset
                    visible:view.circular && !view.blockMode && slot.modelData.kind==="separator"
                    entry:slot.modelData.entry||({});angle:slot.angle;accent:view.controller.accent;foreground:view.controller.foreground
                }
                Repeater {
                    model:view.blockMode?(slot.modelData.separators||[]):[]
                    delegate:SeparatorLine {
                        required property var modelData
                        entry:modelData;areaWidth:view.blockMetrics.width;columns:view.a.columns||3;rows:view.a.circularRows||1
                        pitch:view.cellPitch;gap:view.gap;blockSpacing:view.gap;layoutSeparators:view.controller.separators
                        themeColor:view.controller.accent;foregroundColor:view.controller.foreground
                    }
                }
                SeparatorLine {
                    visible:slot.modelData.kind==="separator" && !view.circular
                    entry:slot.modelData.entry||({});standalonePreview:true;allowHover:true
                    areaWidth:slot.width;themeColor:view.controller.accent;foregroundColor:view.controller.foreground
                    anchors.verticalCenter:parent.verticalCenter
                }
            }
        }
    }
    Repeater {
        model:view.blockBoundaries
        delegate:RadialSeparator {
            required property var modelData
            readonly property real phase:Carousel.distance(modelData.index,view.cursor,view.slots.length,view.loop)+view.angularOffset/view.angleStep
            readonly property real projectedAngle:view.arc.center+phase*view.angleStep
            objectName:"block-boundary-"+modelData.entry.id
            visible:Math.abs(phase*view.angleStep)<=view.arc.sweep/2
            width:view.outerRadius-view.innerRadius;height:width;labelLimit:view.iconSize
            x:view.orbit.x+Math.cos(projectedAngle*Math.PI/180)*(view.innerRadius+view.outerRadius)/2-width/2
            y:view.orbit.y+Math.sin(projectedAngle*Math.PI/180)*(view.innerRadius+view.outerRadius)/2-height/2
            angle:projectedAngle;entry:modelData.entry;accent:view.controller.accent;foreground:view.controller.foreground
        }
    }
    Repeater {
        model:view.boundaryAngles
        delegate:RadialSeparator {
            required property real modelData
            objectName:"arcBoundary-"+modelData
            width:view.outerRadius-view.innerRadius;height:width
            x:view.orbit.x+Math.cos(modelData*Math.PI/180)*(view.innerRadius+view.outerRadius)/2-width/2
            y:view.orbit.y+Math.sin(modelData*Math.PI/180)*(view.innerRadius+view.outerRadius)/2-height/2
            angle:modelData;entry:({length:100,thickness:view.a.autoSeparatorThickness||1,opacity:view.a.autoSeparatorOpacity===undefined?0.4:view.a.autoSeparatorOpacity,color:view.a.autoSeparatorColor||"",autoColor:!view.a.autoSeparatorColor})
            accent:view.controller.accent;foreground:view.controller.foreground
        }
    }
    Column {
        visible:view.circular && !!view.selectedEntry
        x:view.heroCenter.x-width/2;y:view.heroCenter.y-view.heroSize/2
        width:Math.min(view.heroSize+40,view.width);spacing:4
        Item {
            width:view.heroSize;height:width;anchors.horizontalCenter:parent.horizontalCenter
            RunningIndicator {anchors.fill:parent;iconSize:parent.width;appearance:view.a;themeAccent:view.controller.accent;entry:view.selectedEntry;iconRoot:view.controller.iconRoot;central:true;running:!!view.selectedEntry && view.a.showRunning!==false && view.controller.isRunning(view.selectedEntry);selected:true;hovered:heroHit.containsMouse}
            AppIcon {anchors.fill:parent;anchors.margins:2;entry:view.selectedEntry;iconRoot:view.controller.iconRoot}
            Text {anchors.right:parent.right;anchors.top:parent.top;text:"!";color:"#bd7777";visible:view.unavailable(view.selectedEntry)}
            LauncherMouseArea {id:heroHit;anchors.fill:parent;onLaunchRequested:forceNew=>view.controller.launch(view.controller.selected,forceNew)}
        }
        ToolTip.visible:heroHit.containsMouse;ToolTip.text:view.selectedEntry?view.selectedEntry.name:""
        Label {width:parent.width;text:view.selectedEntry?view.selectedEntry.name:"";color:view.controller.foreground;textFormat:Text.PlainText;wrapMode:Text.WordWrap;maximumLineCount:2;elide:Text.ElideRight;horizontalAlignment:Text.AlignHCenter}
    }
}
