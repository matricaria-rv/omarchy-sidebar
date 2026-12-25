pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls
import Quickshell
import QtTest
import "../qml"
import "../qml/Appearance.js" as Appearance

ShellRoot {
    id:probe
    QtObject {
        id:control
        property var config:({version:1,appearance:{columns:3,rows:12,iconSize:48,cellSize:64,spacing:12,blockSpacing:48,side:"right",opacity:0.95,radius:0,autoTheme:true,background:"#202830",foreground:"#eeeeee",accent:"#dd8844"},behavior:{language:"en",toggleKey:"SUPER + ALT + Z",settingsKey:"SUPER + ALT + F10",edgeWidth:2,edgeStart:0,edgeEnd:100,openDelay:150,hideDelay:300,animationDuration:180,autostart:true,blockFullscreen:true},pages:[{id:"main",name:"Головна — user name",items:[{kind:"folder",name:"Моя папка",path:"/tmp",row:3,column:2}],separators:[{kind:"separator",id:"line",position:2,autoColor:true,text:"ПРОЄКТИ",displayMode:"lineText"}]}]})
        property color background:"#202830"
        property color foreground:"#eeeeee"
        property color accent:"#dd8844"
        property string saveStatus:""
        property string error:""
        readonly property var behavior:config.behavior
        function close(){}
        function save(value){}
        function request(action,value){return true;}
    }
    Settings {id:settings;controller:control}
    Label {id:liveText;text:I18n.tr("Налаштування")}
    Label {id:liveError;text:I18n.message("Папка недоступна або немає дозволу на читання: /tmp/Папка #?%")}
    TestCase {id:driver;when:false}
    function find(item,name){if(item.objectName===name)return item;for(const child of(item.children||[])){const r=find(child,name);if(r)return r;}return null;}
    function check(value,message){if(!value){console.error(message);Qt.exit(1);throw new Error(message);}}
    Timer {
        running:true;interval:200
        onTriggered:{
            settings.showSettings();
            const kept=JSON.stringify(settings.draft.pages),keys=JSON.stringify(settings.draft.behavior);
            probe.check(I18n.effectiveLanguage==="en" && liveText.text==="Settings","English catalog not loaded");
            probe.check(liveError.text==="Folder unavailable or permission denied: /tmp/Папка #?%","error template changed user path or remained untranslated");
            probe.check(I18n.message("[ТЕСТОВА ПОМИЛКА 3] Безпечна перевірка індикатора.")==="[TEST ERROR 3] Safe indicator test.","test error untranslated");
            const nav=probe.find(settings.contentItem,"mainTabs");
            probe.check(nav.count===7 && !probe.find(settings.contentItem,"displayModeSelector"),"experimental controls remain");
            nav.currentIndex=3;driver.wait(10);
            const manager=probe.find(settings.contentItem,"stylePresetEditor"),name=probe.find(manager,"presetName");
            name.text="Day";manager.perform("create");name.text="Night";manager.perform("rename");
            probe.check(settings.draft.stylePresets[0].name==="Night","preset CRUD failed");
            settings.draft.appearance.iconSize=60;manager.perform("save");settings.draft.appearance.iconSize=32;manager.perform("load");
            probe.check(Appearance.effective(settings.draft.appearance).iconSize===60,"preset load disconnected");manager.perform("remove");
            probe.check(JSON.stringify(settings.draft.pages)===kept && JSON.stringify(settings.draft.behavior)===keys,"preset changed pins or keys");
            nav.currentIndex=0;driver.wait(10);
            const language=probe.find(settings.contentItem,"languageSelector");language.currentIndex=2;language.activated(2);
            probe.check(liveText.text==="Налаштування" && liveError.text.startsWith("Папка недоступна"),"live language did not update existing labels/errors");
            probe.check(settings.title==="Omarchy Sidebar — Налаштування" && JSON.stringify(settings.draft.pages)===kept,"localization changed user names");
            settings.visible=false;probe.check(I18n.effectiveLanguage==="en","closing discarded draft language did not restore persisted locale");
            settings.showSettings();settings.closed();probe.check(!settings.visible,"native close did not hide reusable window");
            settings.showSettings();probe.check(settings.visible && settings.title==="Omarchy Sidebar — Settings","repeat settings open failed");
            nav.currentIndex=1;settings.selectCell(11);driver.wait(25);
            probe.find(settings.contentItem,"settingsSurface").grabToImage(result=>{probe.check(result.saveToFile("/tmp/sidebar-stable-settings.png"),"snapshot failed");console.log("APPEARANCE_SMOKE_OK");Qt.quit();});
        }
    }
}
