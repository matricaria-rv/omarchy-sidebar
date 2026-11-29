import QtQuick
import Quickshell
import QtTest
import "../qml"

ShellRoot {
    id: test
    property int stage: 0
    ErrorStore { id: notices }
    QtObject {
        id: fakeController
        property var errors: notices
        property var behavior: ({errorMode:"indicator"})
        property color foreground: "#eeeeee"
        property color background: "#222222"
        property color accent: "#dd8844"
        function clearErrors() { notices.clear(); }
    }
    FloatingWindow {
        id: host; implicitWidth:300; implicitHeight:120; visible:true
        ErrorIndicator { id: badge; anchors.bottom:parent.bottom; width:parent.width; height:20; controller:fakeController }
    }
    TestCase { id: driver; when:false }
    function check(value,message) { if(!value) { console.error(message);Qt.exit(1);throw new Error(message); } }
    Timer {
        running:true;repeat:true;interval:150
        onTriggered: {
            if(test.stage===0) {
                notices.add("A /long/path #?% <literal>");notices.add("A /long/path #?% <literal>");
                notices.consumeEvents({events:[{error:"B"}]});
                for(let i=0;i<10;i++) notices.consumeEvents({action:"load",events:[]});
                test.check(notices.count===2 && notices.entries[0].repeats===2,"errors dedup or load persistence failed");
                driver.mouseMove(badge,badge.width/2,badge.height/2,1);
            } else if(test.stage===1) {
                test.check(badge.detailsWindow.visible,"error hover popup did not open");
                test.check(badge.detailsWindow.width<=host.screen.width && badge.detailsWindow.height<=host.screen.height,"popup exceeded screen size");
                driver.mouseClick(badge,badge.width/2,badge.height/2,Qt.RightButton,Qt.NoModifier,1);
            } else if(test.stage===2) {
                test.check(notices.count===0 && !badge.visible && !badge.detailsWindow.visible,"right click did not clear active errors");
                for(let i=0;i<60;i++) notices.add("unique-"+i);
                test.check(notices.count===50,"error capacity not bounded");
                fakeController.behavior={errorMode:"log"};
                test.check(!badge.visible,"log-only mode showed indicator");
                fakeController.behavior={errorMode:"full"};
            } else {
                test.check(badge.detailsWindow.visible,"full error mode did not show message");
                fakeController.clearErrors();
                test.check(notices.count===0,"clear action failed");
                console.log("ERRORS_SMOKE_OK");Qt.quit();
            }
            test.stage++;
        }
    }
}
