.pragma library
const modeKeys={
    linear:["carouselUnit","carouselIconSize","carouselSpacing","carouselDuration","carouselLoop","carouselBackground"],
    circular:["carouselIconSize","carouselSpacing","carouselDuration","carouselLoop","carouselBackground","carouselRadius","circularPosition","circularBackgroundShape","carouselRotateIcons","circularRows","arcBoundarySeparators","heroOffsetX","heroOffsetY"]
};
function effective(appearance,mode){const key=mode||appearance.displayMode||"grid";return Object.assign({},appearance,(appearance.modeStyles||{})[key]||{});}
function set(appearance,key,value){
    const mode=appearance.displayMode||"grid";
    if((modeKeys[mode]||[]).includes(key)){
        const styles=Object.assign({},appearance.modeStyles||{});styles[mode]=Object.assign({},styles[mode]||{},{[key]:value});appearance.modeStyles=styles;
    }else appearance[key]=value;
}
