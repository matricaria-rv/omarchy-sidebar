pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "StylePresets.js" as Presets

GroupBox {
    id:manager
    required property var editor
    property string selectedId:""
    title:"Іменовані шаблони оформлення"
    label:Label{text:manager.title;color:manager.editor.controller.foreground}
    function perform(action){
        if(!editor.draft)return;
        try{
            if(action==="create")selectedId=Presets.create(editor.draft,presetName.text);
            else if(action==="save")Presets.save(editor.draft,selectedId);
            else if(action==="load")Presets.load(editor.draft,selectedId);
            else if(action==="rename")Presets.rename(editor.draft,selectedId,presetName.text);
            else if(action==="remove"){Presets.remove(editor.draft,selectedId);selectedId="";}
            editor.revision++;
        }catch(error){editor.controller.error=String(error);}
    }
    Connections {
        target:manager.editor
        function onRevisionChanged(){if(manager.selectedId && !Presets.list(manager.editor.draft||{}).some(p=>p.id===manager.selectedId))manager.selectedId="";}
    }
    contentItem:ColumnLayout {
        ComboBox {
            id:presetChoice;Layout.fillWidth:true;textRole:"name";valueRole:"id"
            model:manager.editor.revision>=0 && manager.editor.draft?Presets.list(manager.editor.draft).map(p=>({id:p.id,name:p.name})):[]
            currentIndex:model.findIndex(p=>p.id===manager.selectedId)
            onActivated:{manager.selectedId=currentValue;presetName.text=currentText;}
        }
        TextField {id:presetName;objectName:"presetName";Layout.fillWidth:true;placeholderText:"Назва шаблону";maximumLength:100}
        Flow {
            Layout.fillWidth:true;spacing:4
            Button {objectName:"createPreset";text:"Створити";onClicked:manager.perform("create")}
            Button {text:"Зберегти";enabled:!!manager.selectedId;onClicked:manager.perform("save")}
            Button {text:"Завантажити";enabled:!!manager.selectedId;onClicked:manager.perform("load")}
            Button {text:"Перейменувати";enabled:!!manager.selectedId;onClicked:manager.perform("rename")}
            Button {text:"Видалити…";enabled:!!manager.selectedId;onClicked:confirmDelete.open()}
        }
        Label {Layout.fillWidth:true;wrapMode:Text.WordWrap;color:manager.editor.controller.foreground;text:"Шаблони містять лише оформлення. Сторінки, програми, команди, їх координати та гарячі клавіші не змінюються. Для запису на диск натисніть нижню кнопку «Зберегти»."}
    }
    Dialog {
        id:confirmDelete;title:"Видалити шаблон?";modal:true;popupType:Popup.Item;standardButtons:Dialog.Yes|Dialog.No
        onAccepted:manager.perform("remove")
    }
}
