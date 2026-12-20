.pragma library
function position(separator,rows){
    const p=separator.position===undefined?1:separator.position;
    return separator.displayMode && separator.displayMode!=="line" && separator.text?Math.max(1,Math.min(Math.max(1,rows-1),Math.round(p))):p;
}
function blocks(items,separators,columns,rows,blockRows){
    const result=[];
    for(let start=0;start<rows;start+=blockRows){
        const cells=[];
        for(let r=0;r<blockRows;r++)for(let c=0;c<columns;c++){
            const row=start+r,index=row<rows?items.findIndex(i=>i.row===row && i.column===c):-1;
            cells.push({row:row,column:c,localRow:r,localColumn:c,sourceIndex:index,entry:index>=0?items[index]:null});
        }
        const internal=separators.filter(s=>position(s,rows)>start && position(s,rows)<start+blockRows && position(s,rows)<rows)
            .map(s=>Object.assign({},s,{position:position(s,rows)-start}));
        const before=start===0?separators.filter(s=>position(s,rows)===0):[];
        const after=separators.filter(s=>position(s,rows)===Math.min(rows,start+blockRows));
        result.push({kind:"block",startRow:start,cells:cells,separators:internal,before:before,after:after});
    }
    return result;
}
function metrics(a,separators){
    const icon=a.iconSize||48,cell=Math.max(icon,a.cellSize||icon),gap=a.spacing||0;
    let rowGap=gap;
    for(const s of separators||[])if(s.displayMode && s.displayMode!=="line" && s.text)rowGap=Math.max(rowGap,(s.fontSize||14)+8);
    const columns=a.columns||3,rows=a.circularRows||1;
    const width=columns*cell+(columns-1)*gap,height=rows*cell+(rows-1)*rowGap;
    return {icon:icon,cell:cell,gap:gap,rowGap:rowGap,pitch:cell+gap,ypitch:cell+rowGap,width:width,height:height,halfDiagonal:Math.hypot(width,height)/2};
}
function geometry(a,width,height,separators,blockMode){
    const m=metrics(a,separators),half=blockMode?m.halfDiagonal:m.cell*Math.SQRT1_2;
    const position=a.circularPosition||"center",legacy=a.carouselRadius||180;
    const x=position==="right"?width:position==="left"?0:width/2;
    const y=position==="bottom"?height:position==="top"?0:height/2;
    const requestedOuter=a.circularOuterDiameter>0?a.circularOuterDiameter/2:legacy+half+12;
    const maxX=(position==="left"||position==="right"?width:width/2)-4;
    const maxY=(position==="top"||position==="bottom"?height:height/2)-4;
    const outer=Math.max(1,Math.min(requestedOuter,maxX,maxY));
    const desiredInner=a.circularInnerDiameter>=0?a.circularInnerDiameter/2:Math.max(m.icon*1.08,legacy-half-12);
    const inner=Math.max(0,Math.min(outer-1,desiredInner));
    const radius=inner+(outer-inner)*(a.circularRadialPosition===undefined?50:a.circularRadialPosition)/100;
    return {x:x,y:y,radius:radius,outer:outer,inner:inner,maskOuter:Math.max(outer,radius+half),maskInner:Math.max(0,Math.min(inner,radius-half)),half:half};
}
function preferredSize(a,separators){
    const m=metrics(a,separators),half=(a.circularRows||1)>1?m.halfDiagonal:m.cell*Math.SQRT1_2;
    const outer=a.circularOuterDiameter>0?a.circularOuterDiameter/2:(a.carouselRadius||180)+half+12;
    return Math.ceil((outer+half+12)*2);
}
function angleStep(radius,extent,gap){return Math.max(1,2*Math.asin(Math.min(1,(extent+gap)/(2*Math.max(1,radius))))*180/Math.PI);}
function move(blocks,current,dx,dy,rotation,loop){
    const slot=blocks.findIndex(b=>b.cells.some(c=>c.sourceIndex===current && current>=0));
    if(slot<0){for(const b of blocks)for(const c of b.cells)if(c.entry)return c.sourceIndex;return -1;}
    const origin=blocks[slot].cells.find(c=>c.sourceIndex===current),r=rotation*Math.PI/180;
    const vx=dx*Math.cos(r)+dy*Math.sin(r),vy=-dx*Math.sin(r)+dy*Math.cos(r);
    const localX=Math.abs(vx)>Math.abs(vy)?Math.sign(vx):0,localY=localX?0:Math.sign(vy);
    let best=null,score=Infinity;
    for(const c of blocks[slot].cells){
        if(!c.entry)continue;
        const x=c.localColumn-origin.localColumn,y=c.localRow-origin.localRow;
        if(x*localX+y*localY<=0)continue;
        const cost=Math.abs(localX?y:x)*1000+Math.abs(localX?x:y);
        if(cost<score){best=c;score=cost;}
    }
    if(best)return best.sourceIndex;
    return advance(blocks,current,dx||dy,loop);
}
function advance(blocks,current,delta,loop){
    const index=blocks.findIndex(b=>b.cells.some(c=>c.sourceIndex===current && current>=0));
    const source=index<0?null:blocks[index].cells.find(c=>c.sourceIndex===current);
    for(let i=1;i<=blocks.length;i++){
        const raw=index+i*(delta>0?1:-1);
        if(!loop && (raw<0||raw>=blocks.length))break;
        const block=blocks[(raw%blocks.length+blocks.length)%blocks.length];
        const cells=block.cells.filter(c=>c.entry);
        if(cells.length){cells.sort((a,b)=>source?(Math.abs(a.localRow-source.localRow)+Math.abs(a.localColumn-source.localColumn))-(Math.abs(b.localRow-source.localRow)+Math.abs(b.localColumn-source.localColumn)):a.localRow-b.localRow||a.localColumn-b.localColumn);return cells[0].sourceIndex;}
    }
    if(index<0){for(const block of blocks)for(const c of block.cells)if(c.entry)return c.sourceIndex;return -1;}
    return current;
}
