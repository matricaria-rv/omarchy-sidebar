.pragma library
// Shared geometry is independent of screen edge and presentation history.
function effective(appearance){
    const a=Object.assign({},appearance);
    a.cellSize=Math.max(a.iconSize||48,a.cellSize||a.iconSize||48);
    return a;
}
function set(appearance,key,value){appearance[key]=value;}
