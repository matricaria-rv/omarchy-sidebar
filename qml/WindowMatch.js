.pragma library
function token(value) { return String(value||"").trim().toLowerCase().replace(/\.desktop$/,""); }
function address(value) { const v=String(value||"").replace(/^0x/,"");return /^[0-9a-f]+$/i.test(v) ? "0x"+v.toLowerCase() : ""; }
function catalogIndex(catalog) {
    const ids=Object.create(null),tokens=Object.create(null);
    for(const d of catalog) {
        const id=token(d.id);ids[id]=true;
        for(const key of [id,token(d.startupClass)].filter(Boolean)) {
            if(!tokens[key]) tokens[key]=[];
            if(!tokens[key].includes(id)) tokens[key].push(id);
        }
    }
    return {ids:ids,tokens:tokens};
}
function matches(entry,catalog,windows) {
    const index=Array.isArray(catalog) ? catalogIndex(catalog) : catalog;
    const manual=token(entry.windowClass);
    const id=token(entry.desktopId);
    if(!manual && (entry.kind!=="desktop" || !index.ids[id])) return [];
    return windows.filter(w=> {
        if(!address(w.address) || w.mapped===false) return false;
        const tokens=[w.appId,w.class,w.initialClass].map(token).filter(Boolean);
        if(manual) return tokens.includes(manual);
        const owners=new Set();
        for(const key of tokens) for(const owner of (index.tokens[key]||[])) owners.add(owner);
        return owners.size===1 && owners.has(id);
    });
}
function ordered(windows,history) {
    return windows.slice().sort((a,b)=> (history[address(b.address)]||0)-(history[address(a.address)]||0) ||
        (Number.isInteger(a.focusHistoryID)&&a.focusHistoryID>=0 ? a.focusHistoryID : Infinity)-(Number.isInteger(b.focusHistoryID)&&b.focusHistoryID>=0 ? b.focusHistoryID : Infinity) || address(a.address).localeCompare(address(b.address)));
}
function focusRequest(value,lua) {
    const addr=address(value); if(!addr) throw new Error("Invalid window address");
    return lua ? 'hl.dsp.focus({ window = "address:'+addr+'" })' : "focuswindow address:"+addr;
}
function shouldFocus(mode,shift) { return !shift && mode!=="always"; }

// Construct a transient launch payload. Never modify the pinned item/model:
// presence indicators and future ordinary clicks must keep its Desktop Entry ID.
function launchItem(entry,forceNew) {
    if(forceNew && typeof entry.repeatCommand==="string" && entry.repeatCommand.trim())
        return {kind:"command",name:entry.name,command:entry.repeatCommand};
    return entry;
}
function hasCustomCommand(entry) {
    return entry.kind==="command" || (typeof entry.repeatCommand==="string" && entry.repeatCommand.trim().length>0);
}
