pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Appearance.js" as Appearance

GroupBox {
    id:group
    required property var editor
    title:"Спільні розміри та відступи всіх режимів"
    label:Label{text:group.title;color:group.editor.controller.foreground;wrapMode:Text.WordWrap}
    contentItem:ColumnLayout {
        Repeater {
            model:[{key:"columns",label:"Стовпчики сітки / блока",min:1,max:12,fallback:3},{key:"rows",label:"Рядки канонічної сітки",min:1,max:40,fallback:12},{key:"iconSize",label:"Іконки, px",min:16,max:128,fallback:48},{key:"cellSize",label:"Комірка, px (0 = авто)",min:0,max:256,fallback:0},{key:"spacing",label:"Між комірками, px",min:0,max:48,fallback:12},{key:"blockSpacing",label:"Між блоками, px",min:0,max:128,fallback:48}]
            delegate:RowLayout {
                id:row;required property var modelData
                Label {text:row.modelData.label;color:group.editor.controller.foreground;Layout.fillWidth:true}
                WheelSpinBox {
                    objectName:"shared-"+row.modelData.key;editable:true;from:row.modelData.min;to:row.modelData.max
                    value:group.editor.revision>=0 && group.editor.draft?(group.editor.draft.appearance[row.modelData.key]===undefined?row.modelData.fallback:group.editor.draft.appearance[row.modelData.key]):row.modelData.fallback
                    onValueModified:{Appearance.set(group.editor.draft.appearance,row.modelData.key,value);group.editor.cell=Math.min(group.editor.cell,group.editor.draft.appearance.columns*group.editor.draft.appearance.rows-1);group.editor.cancelPlacement();group.editor.revision++;}
                }
            }
        }
        Label {Layout.fillWidth:true;wrapMode:Text.WordWrap;color:group.editor.controller.foreground;text:"Комірка не менша за іконку. Усі режими та шаблони використовують ці самі значення. Властивості перегородок спільні й редагуються в «Групи та перегородки»."}
    }
}
