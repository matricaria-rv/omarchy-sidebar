import QtQuick
import "Navigation.js" as Navigation
import "GridLayout.js" as GridLayout

QtObject {
    id: state
    property var config: null
    property string restoredId: ""
    property string activeId: ""
    property int selected: -1
    property bool reconciling:false
    property var selections: Object.create(null)
    readonly property var pages: config ? config.pages : []
    readonly property var page: pages.find(p=>p.id===activeId) || (pages[0]||null)
    signal changed(string pageId)
    function choose(id) {
        if(!pages.some(p=>p.id===id)) return false;
        const current=page ? page.items[selected] : null;
        if(current && pages.some(p=>p.id===activeId)) {const remembered=Object.assign(Object.create(null),selections);remembered[activeId]={row:current.row,column:current.column};selections=remembered;}
        const different=activeId!==id;activeId=id;
        const candidate=selections[id];
        selected=candidate && page ? page.items.findIndex(i=>i.row===candidate.row && i.column===candidate.column) : -1;
        ensureSelection();
        if(different) changed(id);
        return true;
    }
    function ensureSelection() {
        if(!config || !page) { selected=-1;return; }
        const a=config.appearance,sideways=GridLayout.horizontal(a.side||"right"),dims=GridLayout.dimensions(a.columns,a.rows,sideways);
        const item=page.items[selected];
        if(!item || item.row>=a.rows || item.column>=a.columns) selected=Navigation.next(GridLayout.items(page.items,a.columns,sideways,a.rows),-1,1,0,dims.columns,dims.rows);
    }
    function step(delta) {
        if(pages.length<2) return;
        const current=Math.max(0,pages.findIndex(p=>p.id===activeId));
        choose(pages[(current+delta%pages.length+pages.length)%pages.length].id);
    }
    function initial() {
        if(!config || !pages.length) return;
        const preferred=config.behavior.rememberPage ? restoredId : config.behavior.startPageId;
        choose(pages.some(p=>p.id===preferred) ? preferred : (pages.find(p=>p.id===config.behavior.startPageId)||pages[0]).id);
    }
    function rememberSelection() {
        if(reconciling) return;
        const item=page ? page.items[selected] : null;
        if(item) {const next=Object.assign(Object.create(null),selections);next[activeId]={row:item.row,column:item.column};selections=next;}
    }
    function reconcile() {
        // Derived page bindings settle after configChanged; don't inspect the old
        // page model synchronously or an old array index can select another icon.
        if(!config || !pages.length) {activeId="";selected=-1;reconciling=false;return;}
        const keep=Object.create(null);
        for(const entry of pages) if(selections[entry.id]) keep[entry.id]=selections[entry.id];
        selections=keep;
        if(!pages.some(p=>p.id===activeId)) initial();
        else {const old=selections[activeId];selected=old && page ? page.items.findIndex(i=>i.row===old.row && i.column===old.column) : -1;ensureSelection();}
        reconciling=false;rememberSelection();
    }
    onSelectedChanged: rememberSelection()
    onConfigChanged: {reconciling=true;Qt.callLater(state.reconcile);}
}
