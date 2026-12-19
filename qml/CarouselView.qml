pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import "CarouselLayout.js" as Carousel
import "GridLayout.js" as GridLayout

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
    readonly property real iconSize:circular?Math.max(12,Math.min(a.carouselIconSize||48,(a.carouselRadius||180)/(((a.circularRows||1)-1)*1.6+2),width/5,height/5)):a.carouselIconSize||48
    readonly property real gap:a.carouselSpacing===undefined?16:a.carouselSpacing
    readonly property real cellPitch:iconSize+gap
    readonly property real pitch:Math.max(iconSize,controller.separators.reduce((size,s)=>s.displayMode && s.displayMode!=="line" && s.text?Math.max(size,(s.fontSize||14)+8):size,0))+gap
    readonly property bool loop:!!a.carouselLoop
    readonly property int duration:a.carouselDuration===undefined?180:a.carouselDuration
    readonly property string position:a.circularPosition||"center"
    readonly property var arc:Carousel.arc(position)
    readonly property real heroSize:iconSize*1.35
    readonly property var orbit:Carousel.orbit(position,width,height,a.carouselRadius||180,heroSize,iconSize*Math.SQRT1_2+12)
    readonly property var ringLayout:Carousel.rings(orbit.radius,iconSize,gap,a.circularRows||1,heroSize)
    readonly property bool grouped:rowUnit || (circular && ringLayout.count>1)
    readonly property var heroCenter:Carousel.hero(position,orbit,heroSize,a.heroOffsetX||0,a.heroOffsetY||0)
    readonly property real angleStep:Math.max(1,2*Math.asin(Math.min(1,pitch/(2*Math.max(1,circular?ringLayout.inner:orbit.radius))))*180/Math.PI)
    readonly property var slots:Carousel.slots(controller.items,controller.separators.concat(GridLayout.automatic(controller.separators,a.columns||3,a.rows||12,false,a)),a.columns||3,a.rows||12,circular && ringLayout.count>1?"rings":rowUnit?"row":"icon",ringLayout.count)
    readonly property int selectedSlot:Carousel.slotFor(slots,controller.selected)
    property real cursor:0
    property bool initialized:false
    property int shownSlot:-1
    readonly property var selectedEntry:controller.items[controller.selected]||null
    readonly property real outerRadius:orbit.radius+iconSize*Math.SQRT1_2+6
    readonly property real innerRadius:Math.max(heroSize*0.8,ringLayout.inner-iconSize*Math.SQRT1_2-6)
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
        for(let i=0;i<Math.min(Math.abs(delta),slots.length);i++) controller.selected=grouped?Carousel.shiftSlot(slots,controller.selected,delta,loop):Carousel.step(slots,controller.selected,delta,loop);
    }
    function move(dx,dy) {controller.selected=Carousel.move(slots,controller.selected,dx,dy,grouped,circular?true:sideways,loop);}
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
            readonly property real angle:view.arc.center+distance*view.angleStep
            readonly property real viewportLimit:view.circular?view.arc.sweep/2/view.angleStep:(view.sideways?view.width:view.height)/2/view.pitch+1
            readonly property real limit:view.loop?Math.min(viewportLimit,view.slots.length/2):viewportLimit
            active:Math.abs(distance)<=limit+1
            visible:active && (!view.circular || Math.abs(distance)<=limit)
            width:view.circular || !view.rowUnit ? view.iconSize : view.sideways?view.iconSize:view.width
            height:view.circular || !view.rowUnit ? view.iconSize : view.sideways?view.height:view.iconSize
            x:view.circular ? view.orbit.x+Math.cos(angle*Math.PI/180)*view.orbit.radius-width/2 : view.sideways?view.width/2+distance*view.pitch-width/2:(view.width-width)/2
            y:view.circular ? view.orbit.y+Math.sin(angle*Math.PI/180)*view.orbit.radius-height/2 : view.sideways?(view.height-height)/2:view.height/2+distance*view.pitch-height/2
            opacity:view.circular || view.loop ? Math.min(1,Math.max(0,(limit-Math.abs(distance))*2)) : 1
            sourceComponent:Item {
                Repeater {
                    model:slot.modelData.cells
                    delegate:Item {
                        id:cell
                        required property var modelData
                        required property int index
                        objectName:"carousel-cell-"+modelData.sourceIndex
                        width:view.iconSize;height:width
                        readonly property real radialDelta:view.circular?view.ringLayout.inner+(modelData.lane||0)*view.ringLayout.pitch-view.orbit.radius:0
                        x:view.circular?Math.cos(slot.angle*Math.PI/180)*radialDelta:view.rowUnit && !view.sideways ? (slot.width-(view.a.columns||3)*view.cellPitch+view.gap)/2+index*view.cellPitch:0
                        y:view.circular?Math.sin(slot.angle*Math.PI/180)*radialDelta:view.rowUnit && view.sideways ? (slot.height-(view.a.columns||3)*view.cellPitch+view.gap)/2+index*view.cellPitch:0
                        visible:!!modelData.entry
                        RunningIndicator {anchors.fill:parent;iconSize:cell.width;appearance:view.a;themeAccent:view.controller.accent;entry:cell.modelData.entry;iconRoot:view.controller.iconRoot;running:!!cell.modelData.entry && view.a.showRunning!==false && view.controller.isRunning(cell.modelData.entry);hovered:hit.containsMouse;selected:view.controller.selected===cell.modelData.sourceIndex}
                        AppIcon {anchors.fill:parent;anchors.margins:2;entry:cell.modelData.entry;iconRoot:view.controller.iconRoot;rotation:view.circular && !!view.a.carouselRotateIcons?slot.angle+90:0}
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
                    visible:view.circular && slot.modelData.kind==="separator"
                    entry:slot.modelData.entry||({});angle:slot.angle;accent:view.controller.accent;foreground:view.controller.foreground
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
