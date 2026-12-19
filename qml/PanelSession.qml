import QtQuick

QtObject {
    // One lifecycle for every input device; the opening source is not retained.
    property string mode:"hidden"
    property string activeScreen:""
    readonly property bool opened:mode!=="hidden"
    function open(screenName){activeScreen=screenName;mode="open";}
    function close(){mode="hidden";}
}
