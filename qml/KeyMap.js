.pragma library
// Linux Wayland/XKB scan codes are layout-independent; QtTest uses key/text.
function direction(key,scan,text){
    if(key===0x01000012)return {x:-1,y:0};if(key===0x01000014)return {x:1,y:0};
    if(key===0x01000013)return {x:0,y:-1};if(key===0x01000015)return {x:0,y:1};
    const physical={25:"w",38:"a",39:"s",40:"d"};
    const logical=String.fromCharCode(key).toLowerCase();
    const letter=physical[scan]||("wasd".includes(logical)?logical:String(text||"").toLowerCase());
    return {x:letter==="a"?-1:letter==="d"?1:0,y:letter==="w"?-1:letter==="s"?1:0};
}
