pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "StylePresets.js" as Presets

GroupBox {
    id:manager
    required property var editor
    property string selectedId:""
    title:I18n.tr("Іменовані шаблони оформлення")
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
        TextField {id:presetName;objectName:"presetName";Layout.fillWidth:true;placeholderText:I18n.tr("Назва шаблону");maximumLength:100}
        Flow {
            Layout.fillWidth:true;spacing:4
            Button {objectName:"createPreset";text:I18n.tr("Створити");onClicked:manager.perform("create")}
            Button {text:I18n.tr("Зберегти");enabled:!!manager.selectedId;onClicked:manager.perform("save")}
            Button {text:I18n.tr("Завантажити");enabled:!!manager.selectedId;onClicked:manager.perform("load")}
            Button {text:I18n.tr("Перейменувати");enabled:!!manager.selectedId;onClicked:manager.perform("rename")}
            Button {text:I18n.tr("Видалити…");enabled:!!manager.selectedId;onClicked:confirmDelete.open()}
        }
        Label {Layout.fillWidth:true;wrapMode:Text.WordWrap;color:manager.editor.controller.foreground;text:I18n.tr("Шаблони містять лише оформлення. Сторінки, програми, команди, їх координати та гарячі клавіші не змінюються. Для запису на диск натисніть нижню кнопку «Зберегти».")}
    }
    Dialog {
        id:confirmDelete;title:I18n.tr("Видалити шаблон?");modal:true;popupType:Popup.Item;footer:DialogButtonBox { Button { text:I18n.tr("Так"); DialogButtonBox.buttonRole:DialogButtonBox.AcceptRole } Button { text:I18n.tr("Скасувати"); DialogButtonBox.buttonRole:DialogButtonBox.RejectRole } onAccepted:(parent as Dialog).accept(); onRejected:(parent as Dialog).reject() }
        onAccepted:manager.perform("remove")
    }
}
