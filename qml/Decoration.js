.pragma library
function resolve(appearance,entry,state) {
    const global=appearance.decorations||{},local=entry && entry.decorations||{};
    if(local.enabled===true && local[state]!==undefined)return local[state];
    return global.enabled===false?null:global[state]||null;
}
function selectedState(running,hovered,selected,central){return central?"center":selected?"selected":hovered?"hovered":running?"running":"";}
function value(config,key,fallback){return config && config[key]!==undefined?config[key]:fallback;}
function source(image,root,home){
    if(!image || !/\.(png|svg)$/i.test(image))return "";
    if(image.startsWith("icons/"))return root?root+image:"";
    if(image.startsWith("file:"))return image;
    const path=image.startsWith("~/")?home+image.slice(1):image;
    return path.startsWith("/")?"file://"+path.split("/").map(encodeURIComponent).join("/"):"";
}

function fit(sourceWidth,sourceHeight,width,height){
    const ratio=sourceWidth>0 && sourceHeight>0?Math.min(width/sourceWidth,height/sourceHeight):1;
    const w=sourceWidth>0?sourceWidth*ratio:width,h=sourceHeight>0?sourceHeight*ratio:height;
    return {x:(width-w)/2,y:(height-h)/2,width:w,height:h};
}
