.pragma library
function copy(value){return JSON.parse(JSON.stringify(value));}
function list(config){return config.stylePresets||[];}
function name(config,value,except){
    const n=String(value||"").trim();
    if(!n || n.length>100)throw new Error("Назва шаблону: від 1 до 100 символів.");
    if(list(config).some(p=>p.id!==except && p.name.toLowerCase()===n.toLowerCase()))throw new Error("Шаблон із такою назвою вже існує.");
    return n;
}
function create(config,value){
    if(list(config).length>=32)throw new Error("Максимум 32 шаблони.");
    const preset={id:"style-"+Date.now().toString(36)+"-"+Math.random().toString(36).slice(2),name:name(config,value),appearance:copy(config.appearance)};
    config.stylePresets=list(config).concat([preset]);return preset.id;
}
function find(config,id){const p=list(config).find(p=>p.id===id);if(!p)throw new Error("Шаблон не знайдено.");return p;}
function save(config,id){find(config,id).appearance=copy(config.appearance);}
function load(config,id){config.appearance=copy(find(config,id).appearance);}
function rename(config,id,value){find(config,id).name=name(config,value,id);}
function remove(config,id){find(config,id);config.stylePresets=list(config).filter(p=>p.id!==id);}
