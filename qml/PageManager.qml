pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "Pages.js" as Pages

RowLayout {
    id: manager
    required property var editor
    function perform(action) {
        try {
            const config=editor.draft,id=editor.editPageId;
            let next=id;
            if(action==="new") next=Pages.create(config,I18n.tr("Нова сторінка"));
            else if(action==="duplicate") next=Pages.duplicate(config,id,I18n.tr(" (копія)"));
            else if(action==="remove") { Pages.remove(config,id);next=config.pages[0].id; }
            else if(action==="up") Pages.reorder(config,id,-1);
            else if(action==="down") Pages.reorder(config,id,1);
            editor.revision++;editor.selectDraftPage(next);
        } catch(error) { editor.controller.error=String(error); }
    }
    Label { text: I18n.tr("Сторінка"); color: manager.editor.controller.foreground }
    ComboBox {
        Layout.fillWidth: true
        textRole: "name"; valueRole: "id"
        model: manager.editor.revision>=0 && manager.editor.draft ? manager.editor.draft.pages.map(p=>({id:p.id,name:Pages.name(p,I18n.tr("Головна"))})) : []
        currentIndex: manager.editor.revision>=0 && manager.editor.draft ? Math.max(0,manager.editor.draft.pages.findIndex(p=>p.id===manager.editor.editPageId)) : 0
        onActivated: manager.editor.selectDraftPage(currentValue)
    }
    Button { text: I18n.tr("Сторінки…"); onClicked: pagesDialog.open() }
    Dialog {
        id: pagesDialog
        title: I18n.tr("Керування сторінками"); modal:true; popupType:Popup.Item
        implicitWidth: Math.min(560,manager.editor.width-40)
        footer:DialogButtonBox { Button { text:I18n.tr("Закрити"); DialogButtonBox.buttonRole:DialogButtonBox.RejectRole } onAccepted:(parent as Dialog).accept(); onRejected:(parent as Dialog).reject() }
        contentItem: ColumnLayout {
            Label { text:I18n.tr("Параметри сітки спільні. Зміни застосовуються кнопкою «Зберегти»."); wrapMode:Text.WordWrap; Layout.fillWidth:true }
            TextField {
                Layout.fillWidth:true; placeholderText:I18n.tr("Назва сторінки"); maximumLength:100
                text: manager.editor.draftPage ? Pages.name(manager.editor.draftPage,I18n.tr("Головна")) : ""
                onEditingFinished: { try { Pages.rename(manager.editor.draft,manager.editor.editPageId,text);manager.editor.revision++; } catch(error) { manager.editor.controller.error=String(error); } }
            }
            RowLayout {
                Button { text:I18n.tr("+ Сторінка"); onClicked:manager.perform("new") }
                Button { text:I18n.tr("Дублювати"); onClicked:manager.perform("duplicate") }
                Button { text:"↑"; onClicked:manager.perform("up") }
                Button { text:"↓"; onClicked:manager.perform("down") }
            }
            Button { text:I18n.tr("Видалити сторінку…"); enabled:manager.editor.draft && manager.editor.draft.pages.length>1; onClicked:deleteConfirm.open() }
            Label { text:I18n.tr("Початкова сторінка") }
            ComboBox {
                Layout.fillWidth:true; textRole:"name";valueRole:"id"
                model:manager.editor.revision>=0 && manager.editor.draft ? manager.editor.draft.pages.map(p=>({id:p.id,name:Pages.name(p,I18n.tr("Головна"))})) : []
                currentIndex:manager.editor.revision>=0 && manager.editor.draft ? Math.max(0,manager.editor.draft.pages.findIndex(p=>p.id===manager.editor.draft.behavior.startPageId)) : 0
                onActivated:{ manager.editor.draft.behavior.startPageId=currentValue;manager.editor.revision++; }
            }
            CheckBox { text:I18n.tr("Запам’ятовувати останню активну сторінку"); checked:manager.editor.revision>=0 && manager.editor.draft ? manager.editor.draft.behavior.rememberPage!==false : true; onToggled:{manager.editor.draft.behavior.rememberPage=checked;manager.editor.revision++;} }
        }
    }
    Dialog {
        id:deleteConfirm;implicitWidth:380;title:I18n.tr("Видалити сторінку?");modal:true;popupType:Popup.Item
        footer:DialogButtonBox { Button { text:I18n.tr("Так"); DialogButtonBox.buttonRole:DialogButtonBox.AcceptRole } Button { text:I18n.tr("Скасувати"); DialogButtonBox.buttonRole:DialogButtonBox.RejectRole } onAccepted:(parent as Dialog).accept(); onRejected:(parent as Dialog).reject() }
        Label { width:340;wrapMode:Text.WordWrap;text:I18n.tr("Усі ярлики й перегородки цієї сторінки буде видалено з чернетки. Останню сторінку видалити не можна.") }
        onAccepted:manager.perform("remove")
    }
}
