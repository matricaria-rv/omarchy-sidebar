.pragma library
function identifier(prefix) { return prefix+"-"+Date.now().toString(36)+"-"+Math.random().toString(36).slice(2)+Math.random().toString(36).slice(2); }
function name(page,mainTitle) { return page.name || (page.id==="main" ? mainTitle||"Головна" : page.id); }
function create(config,title) {
    if(config.pages.length>=24) throw new Error("Дозволено не більше 24 сторінок.");
    const page={id:identifier("page"),name:title||"Нова сторінка",items:[],separators:[]};
    config.pages=config.pages.concat([page]);return page.id;
}
function rename(config,id,title) {
    if(!title.trim() || title.length>100) throw new Error("Назва сторінки: 1–100 символів.");
    const page=config.pages.find(p=>p.id===id);if(!page) return false;
    page.name=title.trim();return true;
}
function remove(config,id) {
    if(config.pages.length<=1) throw new Error("Не можна видалити останню сторінку.");
    if(!config.pages.some(p=>p.id===id)) return false;
    config.pages=config.pages.filter(p=>p.id!==id);
    if(config.behavior.startPageId===id) config.behavior.startPageId=config.pages[0].id;
    return true;
}
function duplicate(config,id,suffix) {
    suffix=suffix===undefined?" (копія)":suffix;
    const page=config.pages.find(p=>p.id===id);if(!page) return "";
    const nextId=create(config,name(page).slice(0,90)+suffix);
    const copy=JSON.parse(JSON.stringify(page));copy.id=nextId;copy.name=name(page).slice(0,90)+suffix;
    for(const sep of (copy.separators||[])) sep.id=identifier("sep");
    config.pages[config.pages.length-1]=copy;return nextId;
}
function reorder(config,id,delta) {
    const from=config.pages.findIndex(p=>p.id===id),to=from+delta;
    if(from<0 || to<0 || to>=config.pages.length) return false;
    const pages=config.pages.slice();const p=pages.splice(from,1)[0];pages.splice(to,0,p);config.pages=pages;return true;
}
function transfer(config,sourceId,targetId,entry,copy) {
    const source=config.pages.find(p=>p.id===sourceId),target=config.pages.find(p=>p.id===targetId);
    if(!source || !target || source===target || !entry) return false;
    const decoration=entry.kind==="separator",key=decoration ? "separators" : "items";
    if(!(source[key]||[]).includes(entry)) return false;
    const added=JSON.parse(JSON.stringify(entry));
    if(decoration) {
        if(copy || (target.separators||[]).some(s=>s.id===added.id)) added.id=identifier("sep");
    } else if(target.items.some(i=>i.row===added.row && i.column===added.column)) {
        let free=-1;
        for(let i=0;i<config.appearance.rows*config.appearance.columns;i++) if(!target.items.some(e=>e.row===Math.floor(i/config.appearance.columns) && e.column===i%config.appearance.columns)) { free=i;break; }
        if(free<0) throw new Error("На цільовій сторінці немає вільної клітинки.");
        added.row=Math.floor(free/config.appearance.columns);added.column=free%config.appearance.columns;
    }
    target[key]=(target[key]||[]).concat([added]);
    if(!copy) source[key]=source[key].filter(e=>e!==entry);
    return true;
}
