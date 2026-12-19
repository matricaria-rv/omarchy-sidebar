.pragma library

// Presentation only: canonical cells, including holes, are never rewritten.
function slots(items,separators,columns,rows,unit) {
    const result=[];
    for(let row=0;row<=rows;row++) {
        const boundary=s=>s.displayMode && s.displayMode!=="line" && s.text ? Math.max(1,Math.min(Math.max(1,rows-1),Math.round(s.position===undefined?1:s.position))) : Math.ceil(s.position===undefined?1:s.position);
        for(const entry of separators.filter(s=>boundary(s)===row)) result.push({kind:"separator",entry:entry,cells:[]});
        if(row===rows)break;
        const cells=[];
        for(let column=0;column<columns;column++) {
            const sourceIndex=items.findIndex(i=>i.row===row && i.column===column);
            const cell={row:row,column:column,sourceIndex:sourceIndex,entry:sourceIndex<0?null:items[sourceIndex]};
            if(unit==="row") cells.push(cell);
            else result.push({kind:"cell",cells:[cell]});
        }
        if(unit==="row") result.push({kind:"row",cells:cells});
    }
    return result;
}
function slotFor(slots,index) {return slots.findIndex(s=>s.cells.some(c=>c.sourceIndex===index && index>=0));}
function distance(index,cursor,count,loop) {
    let d=index-cursor;
    if(loop && count>1) d=((d+count/2)%count+count)%count-count/2;
    return d;
}
function step(slots,current,delta,loop) {
    const candidates=slots.reduce((cells,s)=>cells.concat(s.cells),[]).filter(c=>c.entry).map(c=>c.sourceIndex);
    if(!candidates.length) return -1;
    const index=candidates.indexOf(current);
    if(index<0) return candidates[0];
    const next=index+(delta>0?1:-1);
    return candidates[loop ? (next+candidates.length)%candidates.length : Math.max(0,Math.min(candidates.length-1,next))];
}
function arc(position) {
    return position==="right" ? {center:180,sweep:180} : position==="left" ? {center:0,sweep:180} : position==="top" ? {center:90,sweep:180} : position==="bottom" ? {center:270,sweep:180} : {center:270,sweep:300};
}
function orbit(position,width,height,radius,hero,padding) {
    const x=position==="right" ? width-padding-hero/2 : position==="left" ? padding+hero/2 : width/2;
    const y=position==="top" ? padding+hero/2 : position==="bottom" ? height-padding-hero/2 : height/2;
    // Fit on small/scaled outputs without assuming any physical pixels.
    const maxX=position==="left" || position==="right" ? width-hero-padding*2 : width/2-padding;
    const maxY=position==="top" || position==="bottom" ? height-hero-padding*2 : height/2-padding;
    return {x:x,y:y,radius:Math.max(1,Math.min(radius,maxX,maxY))};
}
