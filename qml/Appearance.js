.pragma library
const modeKeys={
    linear:["carouselUnit","carouselIconSize","carouselSpacing","carouselDuration","carouselLoop","carouselBackground"],
    circular:["carouselIconSize","carouselSpacing","carouselDuration","carouselLoop","carouselBackground","carouselRadius","circularPosition","circularBackgroundShape","carouselRotateIcons","circularRows","arcBoundarySeparators","heroOffsetX","heroOffsetY","circularOuterDiameter","circularInnerDiameter","circularRadialPosition","circularAngularOffset"]
};
function effective(appearance,mode){
    const key=mode||appearance.displayMode||"grid",a=Object.assign({},appearance,(appearance.modeStyles||{})[key]||{});
    // Legacy per-mode sizes remain stored, but canonical shared dimensions win.
    a.iconSize=appearance.iconSize===undefined?48:appearance.iconSize;
    a.cellSize=Math.max(a.iconSize,appearance.cellSize||a.iconSize);
    a.spacing=appearance.spacing===undefined?12:appearance.spacing;
    a.blockSpacing=appearance.blockSpacing===undefined?48:appearance.blockSpacing;
    a.carouselIconSize=a.iconSize;a.carouselSpacing=a.spacing;
    return a;
}
function set(appearance,key,value){
    if(key==="carouselIconSize")key="iconSize";if(key==="carouselSpacing")key="spacing";
    const mode=appearance.displayMode||"grid";
    if((modeKeys[mode]||[]).includes(key)){
        const styles=Object.assign({},appearance.modeStyles||{});styles[mode]=Object.assign({},styles[mode]||{},{[key]:value});appearance.modeStyles=styles;
    }else appearance[key]=value;
}
