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
            if(action==="new") next=Pages.create(config);
            else if(action==="duplicate") next=Pages.duplicate(config,id);
            else if(action==="remove") { Pages.remove(config,id);next=config.pages[0].id; }
            else if(action==="up") Pages.reorder(config,id,-1);
            else if(action==="down") Pages.reorder(config,id,1);
            editor.revision++;editor.selectDraftPage(next);
        } catch(error) { editor.controller.error=String(error); }
    }
    Label { text: "Сторінка"; color: manager.editor.controller.foreground }
    ComboBox {
        Layout.fillWidth: true
        textRole: "name"; valueRole: "id"
        model: manager.editor.revision>=0 && manager.editor.draft ? manager.editor.draft.pages.map(p=>({id:p.id,name:Pages.name(p)})) : []
        currentIndex: manager.editor.revision>=0 && manager.editor.draft ? Math.max(0,manager.editor.draft.pages.findIndex(p=>p.id===manager.editor.editPageId)) : 0
        onActivated: manager.editor.selectDraftPage(currentValue)
    }
    Button { text: "Сторінки…"; onClicked: pagesDialog.open() }
    Dialog {
        id: pagesDialog
        title: "Керування сторінками"; modal:true; popupType:Popup.Item
        implicitWidth: Math.min(560,manager.editor.width-40)
        standardButtons: Dialog.Close
        contentItem: ColumnLayout {
            Label { text:"Параметри сітки спільні. Зміни застосовуються кнопкою «Зберегти»."; wrapMode:Text.WordWrap; Layout.fillWidth:true }
            TextField {
                Layout.fillWidth:true; placeholderText:"Назва сторінки"; maximumLength:100
                text: manager.editor.draftPage ? Pages.name(manager.editor.draftPage) : ""
                onEditingFinished: { try { Pages.rename(manager.editor.draft,manager.editor.editPageId,text);manager.editor.revision++; } catch(error) { manager.editor.controller.error=String(error); } }
            }
            RowLayout {
                Button { text:"+ Сторінка"; onClicked:manager.perform("new") }
                Button { text:"Дублювати"; onClicked:manager.perform("duplicate") }
                Button { text:"↑"; onClicked:manager.perform("up") }
                Button { text:"↓"; onClicked:manager.perform("down") }
            }
            Button { text:"Видалити сторінку…"; enabled:manager.editor.draft && manager.editor.draft.pages.length>1; onClicked:deleteConfirm.open() }
            Label { text:"Початкова сторінка" }
            ComboBox {
                Layout.fillWidth:true; textRole:"name";valueRole:"id"
                model:manager.editor.revision>=0 && manager.editor.draft ? manager.editor.draft.pages.map(p=>({id:p.id,name:Pages.name(p)})) : []
                currentIndex:manager.editor.revision>=0 && manager.editor.draft ? Math.max(0,manager.editor.draft.pages.findIndex(p=>p.id===manager.editor.draft.behavior.startPageId)) : 0
                onActivated:{ manager.editor.draft.behavior.startPageId=currentValue;manager.editor.revision++; }
            }
            CheckBox { text:"Запам’ятовувати останню активну сторінку"; checked:manager.editor.revision>=0 && manager.editor.draft ? manager.editor.draft.behavior.rememberPage!==false : true; onToggled:{manager.editor.draft.behavior.rememberPage=checked;manager.editor.revision++;} }
        }
    }
    Dialog {
        id:deleteConfirm;title:"Видалити сторінку?";modal:true;popupType:Popup.Item
        standardButtons:Dialog.Yes|Dialog.No
        Label { width:340;wrapMode:Text.WordWrap;text:"Усі ярлики й перегородки цієї сторінки буде видалено з чернетки. Останню сторінку видалити не можна." }
        onAccepted:manager.perform("remove")
    }
}
