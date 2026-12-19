pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs as Dialogs
import Quickshell
import "WindowMatch.js" as WindowMatch

Item {
    id: panel
    required property var controller
    property bool archiveOnly:false
    property bool active: false
    property bool dirty: false
    property bool busy: false
    property var report: ({})
    property var archive: null
    property string exportPath:""
    property string archivePath: ""
    property int testSerial: 0
    readonly property var uiState: ({main:!!controller.runtimeReady,backend:!!controller.backendRunning,backendRestarts:controller.backendRestarts||0,errors:controller.errors ? controller.errors.count : 0})
    function send(action,value) { busy=true;if(!controller.request(action,value)) busy=false; }
    function testError(longMessage) {
        testSerial++;
        controller.reportError("[ТЕСТОВА ПОМИЛКА "+testSerial+"] Безпечна перевірка індикатора."+(longMessage ? "\nДовгий шлях: /"+"тестова-папка-з-пробілами #?%/".repeat(35)+"файл.txt\nЦе штучне повідомлення; система та конфігурація не змінювалися." : ""));
    }
    function diagnosticText() {
        return JSON.stringify({system:report,state:uiState},null,2);
    }
    onActiveChanged: { if(active && !busy) send("diagnostics",null); }
    Connections {
        target:panel.controller;ignoreUnknownSignals:true
        function onAuxiliaryResponse(result) {
            if(result.action==="backend-failure"){panel.busy=false;return;}
            if(!["diagnostics","archive-preview","archive-export","archive-import","save-log","restart-runtime"].includes(result.action)) return;
            panel.busy=false;
            if(result.error) return;
            if(result.action==="diagnostics") panel.report=result.diagnostics;
            if(result.action==="archive-preview") {panel.archive=result.archive;importConfirm.open();}
            if(result.action==="archive-export") panel.controller.saveStatus="Архів збережено (лише збережена конфігурація).";
            if(result.action==="save-log") panel.controller.saveStatus="Очищений діагностичний журнал збережено.";
        }
    }
    ScrollView {
        id:pageScroll;anchors.fill:parent;clip:true;contentWidth:availableWidth
        contentHeight:body.implicitHeight
        ColumnLayout {
            id:body;width:pageScroll.availableWidth
    RowLayout {
        visible:!panel.archiveOnly
        Button { text:"Оновити";enabled:!panel.busy;onClicked:panel.send("diagnostics",null) }
        Button { text:"Копіювати звіт";onClicked:Quickshell.clipboardText=panel.diagnosticText() }
        Button { text:"Перезапустити…";enabled:!panel.busy;onClicked:restartConfirm.open() }
        BusyIndicator { running:panel.busy;Layout.preferredWidth:28;Layout.preferredHeight:28 }
    }
    ScrollView {
        id:infoScroll;visible:!panel.archiveOnly;Layout.fillWidth:true;Layout.preferredHeight:190;clip:true
        contentWidth:availableWidth
        TextArea {
            width:infoScroll.availableWidth;readOnly:true;wrapMode:TextEdit.WrapAnywhere;selectByMouse:true
            color:panel.controller.foreground
            text: {
                const r=panel.report,u=panel.uiState;
                return "Sidebar: "+(r.version||"…")+"  Quickshell: "+(r.quickshell||"…")+"  Python: "+(r.python||"…")+"  Hyprland: "+(r.hyprland||"…")+"\n"+
                    "Основний процес: працює ("+(u.main?"готовий":"очікує backend")+")"+"; backend: "+(u.backend?"працює":"зупинений")+"; systemd: "+(r.service||"…")+"\n"+
                    "Uptime: "+(r.uptimeSeconds===null?"невідомо":r.uptimeSeconds||0)+" s; відновлення backend: "+u.backendRestarts+"; активні помилки: "+u.errors+"\n"+
                    "Інтеграція: "+(r.integration||"…")+"\nКлавіші: "+(r.toggleKey||"")+" / "+(r.settingsKey||"")+"\n"+
                    "Тема: "+(r.themeSource||"…")+"\nbackground "+(r.background||"")+"; accent "+(r.accent||"")+"; foreground "+(r.foreground||"");
            }
        }
    }
    GroupBox {
        id:backupGroup;visible:panel.archiveOnly;title:"Переносна резервна копія";Layout.fillWidth:true
        label:Label{text:backupGroup.title;color:panel.controller.foreground}
        RowLayout {
            anchors.fill:parent
            Button { text:"Експорт ZIP…";enabled:!panel.busy;onClicked:exportDialog.open() }
            Button { text:"Імпорт ZIP…";enabled:!panel.busy;onClicked:importDialog.open() }
            Label { text:"Збережені налаштування + іконки";wrapMode:Text.WordWrap;Layout.fillWidth:true;color:panel.controller.foreground }
        }
    }
    RowLayout {
        visible:!panel.archiveOnly
        Button { objectName:"testErrorButton";text:"Створити тестову помилку";onClicked:panel.testError(false) }
        Button { objectName:"longErrorButton";text:"Довге повідомлення";onClicked:panel.testError(true) }
        Button { objectName:"clearErrorsButton";text:"Очистити помилки";onClicked:panel.controller.clearErrors() }
    }
    RowLayout {
        visible:!panel.archiveOnly
        Label { text:"Журнал (очищений)";color:panel.controller.foreground }
        ComboBox { id:level;model:["Усі","ERROR","WARN","INFO","DEBUG"] }
        Button { text:"Зберегти журнал…";enabled:!panel.busy;onClicked:logDialog.open() }
    }
    ScrollView {
        id:logScroll;visible:!panel.archiveOnly;Layout.fillWidth:true;Layout.preferredHeight:180;Layout.minimumHeight:80;clip:true
        contentWidth:availableWidth
        TextArea {
            width:logScroll.availableWidth;readOnly:true;selectByMouse:true;wrapMode:TextEdit.WrapAnywhere
            color:panel.controller.foreground
            text:(panel.report.logs||[]).filter(row=>level.currentIndex===0 || row.level===level.currentText).map(row=>row.text).join("\n")
        }
    }
    Label { visible:!panel.archiveOnly;text:panel.report.logPolicy||"Журнал обмежений 128 KiB/500 записами; довільний текст, команди та stderr приховані.";wrapMode:Text.WordWrap;Layout.fillWidth:true;color:panel.controller.foreground }
        }
    }
    Dialogs.FileDialog { id:exportDialog;title:"Експортувати збережену конфігурацію";fileMode:Dialogs.FileDialog.SaveFile;defaultSuffix:"zip";nameFilters:["ZIP (*.zip)"];onAccepted:{panel.exportPath=selectedFile.toString();if(panel.controller.config.pages.some(p=>p.items.some(i=>WindowMatch.hasCustomCommand(i)))) exportConfirm.open();else panel.send("archive-export",{path:panel.exportPath,includeCommands:false});} }
    Dialogs.FileDialog { id:importDialog;title:"Виберіть резервну копію";fileMode:Dialogs.FileDialog.OpenFile;nameFilters:["ZIP (*.zip)"];onAccepted:{panel.archivePath=selectedFile.toString();panel.send("archive-preview",{path:panel.archivePath});} }
    Dialogs.FileDialog { id:logDialog;title:"Зберегти очищений журнал";fileMode:Dialogs.FileDialog.SaveFile;defaultSuffix:"txt";onAccepted:panel.send("save-log",{path:selectedFile.toString()}) }
    Dialog {
        id:exportConfirm;title:"Експортувати власні команди?";modal:true;popupType:Popup.Item
        implicitWidth:Math.max(280,Math.min(540,panel.width||540));standardButtons:Dialog.Yes|Dialog.No
        background:Rectangle{color:panel.controller.background;radius:6;border.width:1;border.color:panel.controller.accent}
        contentItem:Label {wrapMode:Text.WordWrap;color:panel.controller.foreground;text:"Архів міститиме точний текст збережених власних команд. Якщо ви вписали в них паролі чи токени, вони також увійдуть до копії. Архів не шифрується. Підтверджуєте експорт цих даних? Системні облікові дані, змінні середовища та журнали не додаються."}
        onAccepted:panel.send("archive-export",{path:panel.exportPath,includeCommands:true})
    }
    Dialog {
        id:importConfirm;title:"Імпортувати резервну копію?";modal:true;popupType:Popup.Item
        background:Rectangle{color:panel.controller.background;radius:6;border.width:1;border.color:panel.controller.accent}
        implicitWidth:Math.max(280,Math.min(540,panel.width||540));standardButtons:Dialog.Ok|Dialog.Cancel
        contentItem:Label {
            wrapMode:Text.WordWrap;color:panel.controller.foreground;textFormat:Text.PlainText
            text:panel.archive ? "Формат "+panel.archive.metadata.formatVersion+", Sidebar "+panel.archive.metadata.appVersion+", "+panel.archive.metadata.createdAt+"\nСторінок: "+panel.archive.pages+"; ярликів: "+panel.archive.items+"; іконок: "+panel.archive.icons+"\n"+
                (panel.archive.commands ? "УВАГА: власних команд запуску: "+panel.archive.commands+". Вони не виконуються під час імпорту. Перевірте їх до запуску ярликів.\n" : "")+
                "Поточна конфігурація буде зарезервована й замінена. Конфліктні клавіші не застосовуються."+(panel.dirty ? "\nНезбережені зміни чернетки буде втрачено." : "") : "";
        }
        onAccepted:panel.send("archive-import",{path:panel.archivePath,fingerprint:panel.archive.fingerprint})
    }
    Dialog {
        id:restartConfirm;title:"Перезапустити Sidebar?";modal:true;popupType:Popup.Item
        background:Rectangle{color:panel.controller.background;radius:6;border.width:1;border.color:panel.controller.accent}
        implicitWidth:Math.max(280,Math.min(460,panel.width||460));standardButtons:Dialog.Yes|Dialog.No
        contentItem:Label {wrapMode:Text.WordWrap;color:panel.controller.foreground;text:"Буде використано чинний runtime і захист від дублів."+(panel.dirty ? "\nУВАГА: незбережені зміни налаштувань буде втрачено." : "")}
        onAccepted:panel.send("restart-runtime",null)
    }
}
