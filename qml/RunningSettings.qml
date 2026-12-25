pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

GroupBox {
    id: group
    required property var editor
    title:I18n.tr("Фон відкритих програм")
    label:Label{text:group.title;color:group.editor.controller.foreground}
    function value(key,fallback) {return editor.revision>=0 && editor.draft && editor.draft.appearance[key]!==undefined ? editor.draft.appearance[key] : fallback;}
    function update(key,value) {if(editor.draft){editor.draft.appearance[key]=value;editor.revision++;}}
    contentItem:ColumnLayout {
        CheckBox {text:I18n.tr("Показувати відкриті програми");checked:group.value("showRunning",true);onToggled:group.update("showRunning",checked)}
        Repeater {
            model:[{key:"runningOpacity",label:I18n.tr("Інтенсивність фону, %"),min:0,max:100,scale:100,fallback:1}]
            delegate:RowLayout {
                id:row;required property var modelData
                Label {text:row.modelData.label;color:group.editor.controller.foreground;Layout.preferredWidth:260}
                WheelSpinBox {editable:true;from:row.modelData.min;to:row.modelData.max;value:Math.round(group.value(row.modelData.key,row.modelData.fallback)*row.modelData.scale);onValueModified:group.update(row.modelData.key,value/row.modelData.scale)}
            }
        }
        CheckBox {text:I18n.tr("Автоматичний accent теми");checked:group.value("runningAutoColor",true);onToggled:{if(!checked && !group.value("runningColor","")) group.update("runningColor",group.editor.separatorForeground.toString());group.update("runningAutoColor",checked);}}
        TextField {Layout.fillWidth:true;placeholderText:I18n.tr("Власний колір #rrggbb");enabled:!group.value("runningAutoColor",true);text:group.value("runningColor","");onTextEdited:group.update("runningColor",text)}
    }
}
