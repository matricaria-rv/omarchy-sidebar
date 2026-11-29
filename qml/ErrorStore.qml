import QtQuick

QtObject {
    id: store
    property var entries: []
    readonly property int count: entries.length
    readonly property string latest: count ? entries[count-1].message : ""
    function add(message) {
        message=String(message || "Невідома помилка");
        const copy=entries.slice(), found=copy.findIndex(e=>e.message===message);
        if(found>=0) { copy[found]=Object.assign({},copy[found],{repeats:copy[found].repeats+1}); }
        else { copy.push({message:message,repeats:1,time:Date.now()}); if(copy.length>50) copy.shift(); }
        entries=copy;
        console.warn("sidebar error: "+message);
    }
    function clear() { entries=[]; console.info("sidebar active errors cleared; journal retained"); }
    function consumeEvents(result) { for(const event of (result.events || [])) { if(event.error) add(event.error); } }
}
