.pragma library

// Presentation only: canonical cells, including holes, are never rewritten.
function slots(items,separators,columns,rows,unit,lanes) {
    if(unit==="rings")return ringSlots(slots(items,separators,columns,rows,"icon"),Math.max(1,lanes||1));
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
    const x=position==="right"?width:position==="left"?0:width/2;
    const y=position==="top"?0:position==="bottom"?height:height/2;
    const maxX=(position==="left"||position==="right"?width:width/2)-padding;
    const maxY=(position==="top"||position==="bottom"?height:height/2)-padding;
    return {x:x,y:y,radius:Math.max(1,Math.min(radius,maxX,maxY))};
}
function ringSlots(single,lanes){
    const result=[];let pending=[];
    function flush(){
        for(let i=0;i<pending.length;i+=lanes){
            const cells=pending.slice(i,i+lanes).map((c,lane)=>Object.assign({},c,{lane:lane}));
            while(cells.length<lanes)cells.push({row:-1,column:-1,sourceIndex:-1,entry:null,lane:cells.length});
            result.push({kind:"rings",cells:cells});
        }
        pending=[];
    }
    for(const slot of single){if(slot.kind==="separator"){flush();result.push(slot);}else pending=pending.concat(slot.cells);}
    flush();return result;
}
function shiftSlot(slots,current,delta,loop){
    const origin=slotFor(slots,current),source=origin<0?null:slots[origin].cells.find(c=>c.sourceIndex===current);
    if(origin<0)return step(slots,-1,1,false);
    const lane=source?(source.lane===undefined?source.column:source.lane):0;
    for(let i=1;i<=slots.length;i++){
        const raw=origin+i*(delta>0?1:-1);
        if(!loop && (raw<0||raw>=slots.length))break;
        const index=(raw%slots.length+slots.length)%slots.length;
        const cells=slots[index].cells.filter(c=>c.entry);
        if(cells.length){cells.sort((a,b)=>Math.abs((a.lane===undefined?a.column:a.lane)-lane)-Math.abs((b.lane===undefined?b.column:b.lane)-lane));return cells[0].sourceIndex;}
    }
    return current;
}
function move(slots,current,dx,dy,grouped,sideways,loop){
    if(!grouped)return step(slots,current,dx||dy,loop);
    const along=sideways?dx:dy,across=sideways?dy:dx;
    if(along)return shiftSlot(slots,current,along,loop);
    const index=slotFor(slots,current);if(index<0)return step(slots,current,1,loop);
    const cells=slots[index].cells.filter(c=>c.entry),offset=cells.findIndex(c=>c.sourceIndex===current);
    const next=offset+(across>0?1:-1);
    if(loop && cells.length)return cells[(next+cells.length)%cells.length].sourceIndex;
    return next>=0&&next<cells.length?cells[next].sourceIndex:current;
}
function hero(position,orbit,size,dx,dy){
    const inset=size/2+20;
    return {x:orbit.x+(position==="right"?-inset:position==="left"?inset:0)+(dx||0),y:orbit.y+(position==="top"?inset:position==="bottom"?-inset-24:0)+(dy||0)};
}
function rings(radius,size,gap,requested,hero){
    const available=Math.max(0,radius-hero*0.85-size*Math.SQRT1_2-12);
    const count=Math.max(1,Math.min(requested,Math.floor(available/(size+2))+1));
    const pitch=count>1?Math.min(size+gap,available/(count-1)):0;
    return {count:count,pitch:pitch,inner:radius-(count-1)*pitch};
}
