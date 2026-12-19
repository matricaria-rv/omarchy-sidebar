.pragma library
function delta(event) {
    const p=event.pixelDelta,a=event.angleDelta;
    const x=p.x || a.x/120, y=p.y || a.y/120;
    return {horizontal:Math.abs(x)>Math.abs(y),value:Math.abs(x)>Math.abs(y)?x:y,pixels:!!(p.x||p.y)};
}
