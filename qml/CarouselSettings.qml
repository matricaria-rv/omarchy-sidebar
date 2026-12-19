pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Appearance.js" as Appearance

ColumnLayout {
    id:settings
    objectName:"carouselSettings"
    required property var editor
    readonly property string mode:editor.revision>=0 && editor.draft?(editor.draft.appearance.displayMode||"grid"):"grid"
    function value(key,fallback){return editor.revision>=0 && editor.draft && Appearance.effective(editor.draft.appearance)[key]!==undefined?Appearance.effective(editor.draft.appearance)[key]:fallback;}
    function update(key,value){if(editor.draft){Appearance.set(editor.draft.appearance,key,value);editor.revision++;}}
        Label {text:"Представлення панелі";font.bold:true;color:settings.editor.controller.foreground}
        Repeater {
            model:[{key:"circularBackgroundShape",label:"Круглий фон",values:["disc","ring"],labels:["Суцільне коло","Кільце"]},{key:"carouselUnit",label:"Центрувати в лінійній",values:["icon","row"],labels:["Іконку","Ряд"]},{key:"circularPosition",label:"Положення кругової",values:["center","left","right","top","bottom"],labels:["По центру (300°)","Ліворуч (180°)","Праворуч (180°)","Зверху (180°)","Знизу (180°)"]}]
            delegate:RowLayout {
                id:option;required property var modelData
                visible:modelData.key==="carouselUnit"?settings.mode==="linear":settings.mode==="circular"
                Label {text:option.modelData.label;color:settings.editor.controller.foreground;Layout.preferredWidth:200}
                ComboBox {objectName:option.modelData.key;Layout.fillWidth:true;model:option.modelData.labels;currentIndex:Math.max(0,option.modelData.values.indexOf(settings.value(option.modelData.key,option.modelData.values[0])));onActivated:settings.update(option.modelData.key,option.modelData.values[currentIndex])}
            }
        }
        CheckBox {palette.windowText:settings.editor.controller.foreground;visible:settings.mode==="circular";text:"Обертати самі іконки на дузі";checked:settings.value("carouselRotateIcons",false);onToggled:settings.update("carouselRotateIcons",checked)}
        CheckBox {palette.windowText:settings.editor.controller.foreground;text:"Закільцьоване прокручування";checked:settings.value("carouselLoop",false);onToggled:settings.update("carouselLoop",checked)}
        CheckBox {palette.windowText:settings.editor.controller.foreground;text:"Показувати фон каруселі";checked:settings.value("carouselBackground",true);onToggled:settings.update("carouselBackground",checked)}
        CheckBox {palette.windowText:settings.editor.controller.foreground;objectName:"arcBoundarySeparators";visible:settings.mode==="circular";text:"Нерухомі перегородки на краях дуги";checked:settings.value("arcBoundarySeparators",false);onToggled:settings.update("arcBoundarySeparators",checked)}
        Repeater {
            model:[{key:"circularRows",label:"Концентричні ряди",min:1,max:6,fallback:1},{key:"heroOffsetX",label:"Зміщення центральної X, px",min:-600,max:600,fallback:0},{key:"heroOffsetY",label:"Зміщення центральної Y, px",min:-600,max:600,fallback:0},{key:"carouselRadius",label:"Радіус, px",min:80,max:600,fallback:180},{key:"carouselIconSize",label:"Іконки, px",min:16,max:128,fallback:48},{key:"carouselSpacing",label:"Відступи, px",min:0,max:128,fallback:16},{key:"carouselDuration",label:"Анімація, мс",min:0,max:2000,fallback:180}]
            delegate:RowLayout {
                id:row;required property var modelData
                visible:settings.mode==="circular" || ["carouselIconSize","carouselSpacing","carouselDuration"].includes(modelData.key)
                Label {text:row.modelData.label;color:settings.editor.controller.foreground;Layout.preferredWidth:200}
                WheelSpinBox {objectName:row.modelData.key;editable:true;from:row.modelData.min;to:row.modelData.max;value:settings.value(row.modelData.key,row.modelData.fallback);onValueModified:settings.update(row.modelData.key,value)}
            }
        }
        Label {Layout.fillWidth:true;wrapMode:Text.WordWrap;color:settings.editor.controller.foreground;text:"ЛКМ вибирає і центрує іконку; повторний ЛКМ запускає. Shift+ЛКМ запускає повторно одразу. WASD / стрілки — вибір, пробіл / Enter — запуск. Порожні комірки та заголовки залишаються у стрічці; навігація пропускає їх. Редагування координат і груп — у канонічній сітці."}
        Loader {
            Layout.fillWidth:true;Layout.preferredHeight:360
            active:settings.visible && !!settings.editor.draft
            sourceComponent:Rectangle {
                color:settings.editor.previewColor("background");border.width:1;border.color:settings.editor.previewColor("foreground")
                QtObject {
                    id:preview
                    readonly property var appearance:settings.editor.revision>=0?Appearance.effective(settings.editor.draft.appearance):({})
                    readonly property var items:settings.editor.revision>=0 && settings.editor.draftPage?settings.editor.draftPage.items.slice():[]
                    readonly property var separators:settings.editor.separators
                    readonly property color background:settings.editor.previewColor("background")
                    readonly property color foreground:settings.editor.previewColor("foreground")
                    readonly property color accent:settings.editor.previewColor("accent")
                    readonly property real surfaceOpacity:appearance.followBarStyle && settings.editor.controller.theme && settings.editor.controller.theme.opacity!==undefined?settings.editor.controller.theme.opacity:appearance.opacity===undefined?0.95:appearance.opacity
                    readonly property string iconRoot:settings.editor.iconRoot
                    property int selected:0
                    function isRunning(item){return settings.editor.controller.isRunning?settings.editor.controller.isRunning(item):false;}
                    function launch(index,forceNew){selected=index;}
                    function nextPage(delta){settings.editor.nextDraftPage(delta);}
                }
                CarouselView {anchors.fill:parent;controller:preview;autoFocus:false;circular:preview.appearance.displayMode==="circular";sideways:["top","bottom"].includes(preview.appearance.side)}
            }
        }
}
