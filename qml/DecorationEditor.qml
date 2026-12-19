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
    readonly property string currentState:["hovered","selected","running","center"][stateChoice.currentIndex]
    readonly property var currentConfig:settings[currentState]||globalSettings[currentState]||({})
    signal changed()
    title:perItem?"Індивідуальні декоративні фони":"Декоративні фони іконок"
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
    function closeDialogs(){fileDialog.close();dialog.close();}
    contentItem:ColumnLayout {
        CheckBox {
            visible:editor.perItem;text:"Власне оформлення ярлика"
            checked:editor.settings.enabled===true
            onToggled:{if(editor.target){editor.target.decorations=Object.assign({},editor.settings,{enabled:checked});editor.changed();}}
        }
        Button {text:"Налаштувати фони…";onClicked:dialog.open()}
    }
    Dialogs.FileDialog {
        id:fileDialog;title:"Декоративний фон PNG або SVG";fileMode:Dialogs.FileDialog.OpenFile
        nameFilters:["Прозорі зображення (*.png *.svg *.PNG *.SVG)"]
        onAccepted:editor.update("image",selectedFile.toString())
    }
    Dialog {
        id:dialog;title:editor.title;modal:true;popupType:Popup.Item
        implicitWidth:480;implicitHeight:620;standardButtons:Dialog.Close
        background:Rectangle{color:editor.backgroundColor;border.color:editor.accent;border.width:1;radius:6}
        contentItem:ScrollView {
            id:scroll;clip:true;contentWidth:availableWidth
            ColumnLayout {
                width:scroll.availableWidth
                ComboBox {id:stateChoice;Layout.fillWidth:true;model:["Наведення","Вибрана програма","Запущена програма","Центральна іконка каруселі"]}
                Label {Layout.fillWidth:true;wrapMode:Text.WordWrap;color:editor.foreground;text:editor.perItem?"Незадані стани наслідують загальні фони. Зміна стану вмикає власне оформлення. Скидання повертає наслідування.":"Порожнє зображення — стандартна підсвітка. Файл копіюється при збереженні; іконка програми не змінюється."}
                TextField {Layout.fillWidth:true;placeholderText:"Локальний PNG / SVG";text:editor.value("image","");onTextEdited:editor.update("image",text)}
                RowLayout {
                    Button {text:"Файл…";onClicked:fileDialog.open()}
                    Button {text:editor.perItem?"Наслідувати":"Стандартний";onClicked:editor.reset()}
                }
                Repeater {
                    model:[{key:"scale",label:"Масштаб, %",min:25,max:300,scale:100,fallback:1},{key:"opacity",label:"Непрозорість, %",min:0,max:100,scale:100,fallback:1},{key:"offsetX",label:"Зміщення X, px",min:-256,max:256,scale:1,fallback:0},{key:"offsetY",label:"Зміщення Y, px",min:-256,max:256,scale:1,fallback:0},{key:"rotation",label:"Поворот, °",min:-360,max:360,scale:1,fallback:0},{key:"spinSpeed",label:"Обертання, °/с",min:-360,max:360,scale:1,fallback:30}]
                    delegate:RowLayout {
                        id:row;required property var modelData
                        Label {text:row.modelData.label;color:editor.foreground;Layout.fillWidth:true}
                        WheelSpinBox {editable:true;from:row.modelData.min;to:row.modelData.max;value:Math.round(editor.value(row.modelData.key,row.modelData.fallback)*row.modelData.scale);onValueModified:editor.update(row.modelData.key,value/row.modelData.scale)}
                    }
                }
                ComboBox {Layout.fillWidth:true;model:["Оригінальні кольори","Accent активної теми"];currentIndex:editor.value("colorMode","original")==="accent"?1:0;onActivated:editor.update("colorMode",currentIndex?"accent":"original")}
                CheckBox {text:"Плавне обертання фону";checked:editor.value("spin",false);onToggled:editor.update("spin",checked)}
                Item {
                    Layout.fillWidth:true;Layout.preferredHeight:150
                    Loader {
                        anchors.centerIn:parent;width:80*editor.value("scale",1);height:width;active:dialog.visible && !!editor.value("image","")
                        sourceComponent:DecorativeImage {config:editor.currentConfig;themeAccent:editor.accent;iconRoot:editor.iconRoot}
                    }
                    Rectangle {anchors.centerIn:parent;width:48;height:48;radius:6;color:"transparent";border.color:editor.foreground;Label{anchors.centerIn:parent;text:"Іконка";color:editor.foreground}}
                }
            }
        }
    }
}
