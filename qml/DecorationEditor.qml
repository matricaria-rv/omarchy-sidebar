pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs as Dialogs
import "Decoration.js" as Decoration

GroupBox {
    id:editor
    required property var target
    required property color foreground
    required property color backgroundColor
    required property color accent
    property string iconRoot:""
    property int revision:0
    property bool perItem:false
    property var globalSettings:({})
    readonly property var settings:revision>=0 && target?(target.decorations||{}):({})
    readonly property string currentState:["hovered","selected","running"][stateChoice.currentIndex]
    readonly property var currentConfig:settings[currentState]||globalSettings[currentState]||({})
    property alias stateTabs:stateChoice
    property alias imageField:imageField
    property alias tintSwitch:tintSwitch
    property alias formScroll:scroll
    palette.windowText:foreground
    palette.placeholderText:Qt.rgba(foreground.r,foreground.g,foreground.b,0.65)
    palette.text:foreground
    palette.buttonText:foreground
    palette.base:backgroundColor
    palette.button:backgroundColor
    palette.highlight:accent
    signal changed()
    title:perItem?I18n.tr("Індивідуальні декоративні фони"):I18n.tr("Декоративні фони іконок")
    label:Label{text:editor.title;color:editor.foreground;wrapMode:Text.WordWrap}
    function value(key,fallback){return Decoration.value(currentConfig,key,fallback);}
    function update(key,value){
        if(!target)return;
        const next=Object.assign({},settings),entry=Object.assign({},currentConfig);entry[key]=value;
        next[currentState]=entry;
        if(perItem)next.enabled=true;
        target.decorations=next;changed();
    }
    function reset(){
        if(!target)return;
        const next=Object.assign({},settings);delete next[currentState];target.decorations=next;changed();
    }
    function openEditor(){dialog.open();}
    function chooseState(index){stateChoice.currentIndex=index;}
    function closeDialogs(){fileDialog.close();dialog.close();}
    contentItem:ColumnLayout {
        CheckBox {
            id:customToggle;Layout.fillWidth:true;Layout.minimumWidth:0
            contentItem:Label {text:customToggle.text;wrapMode:Text.WordWrap;color:editor.foreground;leftPadding:customToggle.indicator.width+customToggle.spacing}
            visible:editor.perItem;text:I18n.tr("Власне оформлення ярлика")
            checked:editor.settings.enabled===true
            onToggled:{if(editor.target){editor.target.decorations=Object.assign({},editor.settings,{enabled:checked});editor.changed();}}
        }
        Button {objectName:"editDecorationButton";text:I18n.tr("Налаштувати стани…");onClicked:editor.openEditor()}
    }
    Dialogs.FileDialog {
        acceptLabel:I18n.tr("Застосувати"); rejectLabel:I18n.tr("Скасувати");
        id:fileDialog;title:I18n.tr("Декоративний фон PNG або SVG");fileMode:Dialogs.FileDialog.OpenFile
        nameFilters:[I18n.tr("Прозорі зображення (*.png *.svg *.PNG *.SVG)")]
        onAccepted:editor.update("image",selectedFile.toString())
    }
    Dialog {
        id:dialog;title:editor.title;modal:true;popupType:Popup.Item
        implicitWidth:480;implicitHeight:620;footer:DialogButtonBox { Button { text:I18n.tr("Закрити"); DialogButtonBox.buttonRole:DialogButtonBox.RejectRole } onAccepted:(parent as Dialog).accept(); onRejected:(parent as Dialog).reject() }
        background:Rectangle{color:editor.backgroundColor;border.color:editor.accent;border.width:1;radius:6}
        contentItem:ScrollView {
            id:scroll;clip:true;contentWidth:availableWidth
            ColumnLayout {
                width:scroll.availableWidth
                TabBar {
                    id:stateChoice;objectName:"decorationStates";Layout.fillWidth:true
                    TabButton {text:I18n.tr("Наведення")}
                    TabButton {text:I18n.tr("Вибрана")}
                    TabButton {text:I18n.tr("Запущена")}
                }
                Label {Layout.fillWidth:true;wrapMode:Text.WordWrap;color:editor.foreground;text:editor.perItem?I18n.tr("Незадані стани наслідують загальні фони. Зміна стану вмикає власне оформлення. Скидання повертає наслідування."):I18n.tr("Порожнє зображення — стандартна підсвітка. Файл копіюється при збереженні; іконка програми не змінюється.")}
                TextField {id:imageField;objectName:"decorationImageField";Layout.fillWidth:true;placeholderText:I18n.tr("Локальний PNG / SVG");text:editor.value("image","");onTextEdited:editor.update("image",text)}
                RowLayout {
                    Button {text:I18n.tr("Файл…");onClicked:fileDialog.open()}
                    Button {text:editor.perItem?I18n.tr("Наслідувати"):I18n.tr("Стандартний");onClicked:editor.reset()}
                }
                Repeater {
                    model:[{key:"scale",label:I18n.tr("Масштаб, %"),min:25,max:300,scale:100,fallback:1},{key:"opacity",label:I18n.tr("Непрозорість, %"),min:0,max:100,scale:100,fallback:1},{key:"offsetX",label:I18n.tr("Зміщення X, px"),min:-256,max:256,scale:1,fallback:0},{key:"offsetY",label:I18n.tr("Зміщення Y, px"),min:-256,max:256,scale:1,fallback:0},{key:"rotation",label:I18n.tr("Поворот, °"),min:-360,max:360,scale:1,fallback:0},{key:"spinSpeed",label:I18n.tr("Обертання, °/с"),min:-360,max:360,scale:1,fallback:30}]
                    delegate:RowLayout {
                        id:row;required property var modelData
                        Label {text:row.modelData.label;color:editor.foreground;Layout.fillWidth:true}
                        WheelSpinBox {objectName:"decoration-"+row.modelData.key;editable:true;from:row.modelData.min;to:row.modelData.max;value:Math.round(editor.value(row.modelData.key,row.modelData.fallback)*row.modelData.scale);onValueModified:editor.update(row.modelData.key,value/row.modelData.scale)}
                    }
                }
                CheckBox {id:tintSwitch;objectName:"decorationTint";text:I18n.tr("Перефарбувати SVG/PNG в accent теми");checked:editor.value("colorMode","original")==="accent";onToggled:editor.update("colorMode",checked?"accent":"original")}
                CheckBox {text:I18n.tr("Плавне обертання фону");checked:editor.value("spin",false);onToggled:editor.update("spin",checked)}
                Item {
                    Layout.fillWidth:true;Layout.preferredHeight:150
                    Loader {
                        width:48*editor.value("scale",1);height:width;x:(parent.width-width)/2+editor.value("offsetX",0);y:(parent.height-height)/2+editor.value("offsetY",0);active:dialog.visible && !!editor.value("image","")
                        sourceComponent:DecorativeImage {config:editor.currentConfig;themeAccent:editor.accent;iconRoot:editor.iconRoot}
                    }
                    Rectangle {anchors.centerIn:parent;width:48;height:48;radius:6;color:"transparent";border.color:editor.foreground;Label{anchors.centerIn:parent;text:I18n.tr("Іконка");color:editor.foreground}}
                }
            }
        }
    }
}
