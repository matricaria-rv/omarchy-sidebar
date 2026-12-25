pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

GroupBox {
    id:group
    required property var editor
    title:I18n.tr("Автоматичні межі блоків")
    function value(key,fallback){return editor.revision>=0 && editor.draft && editor.draft.appearance[key]!==undefined?editor.draft.appearance[key]:fallback;}
    function update(key,value){if(editor.draft){editor.draft.appearance[key]=value;editor.revision++;}}
    label:Label{text:group.title;color:group.editor.controller.foreground}
    contentItem:ColumnLayout {
        CheckBox {text:I18n.tr("Показувати");checked:group.value("autoSeparators",true);onToggled:group.update("autoSeparators",checked)}
        Repeater {
            model:[{key:"autoSeparatorLength",label:I18n.tr("Довжина, %"),min:1,max:100,scale:1,fallback:70},{key:"autoSeparatorThickness",label:I18n.tr("Товщина, px"),min:1,max:16,scale:1,fallback:1},{key:"autoSeparatorOpacity",label:I18n.tr("Непрозорість, %"),min:0,max:100,scale:100,fallback:0.4}]
            delegate:RowLayout {
                id:row;required property var modelData
                Label {text:row.modelData.label;color:group.editor.controller.foreground;Layout.fillWidth:true}
                WheelSpinBox {editable:true;from:row.modelData.min;to:row.modelData.max;value:Math.round(group.value(row.modelData.key,row.modelData.fallback)*row.modelData.scale);onValueModified:group.update(row.modelData.key,value/row.modelData.scale)}
            }
        }
        TextField {Layout.fillWidth:true;placeholderText:I18n.tr("#rrggbb; порожній = accent");text:group.value("autoSeparatorColor","");onTextEdited:group.update("autoSeparatorColor",text)}
    }
}
