.pragma library
function horizontal(side) { return side === "top" || side === "bottom"; }
function project(row, column, n, sideways) {
    return sideways ? {row: row % n, column: Math.floor(row / n) * n + column} : {row:row,column:column};
}
function unproject(row, column, n, sideways) {
    return sideways ? {row:Math.floor(column/n)*n+row,column:column%n} : {row:row,column:column};
}
function dimensions(n, rows, sideways) { return sideways ? {columns:Math.ceil(rows/n)*n,rows:n} : {columns:n,rows:rows}; }
function items(entries,n,sideways,rows,pitch,gap,blockSpacing,separators) {
    return entries.map(e=> {
        const visible=e.row<(rows===undefined?Infinity:rows) && e.column<n;
        const result=Object.assign({},e,visible ? project(e.row,e.column,n,sideways) : {row:999999,column:999999});
        if(pitch!==undefined){const p=pixel(e.row,e.column,n,sideways,pitch,gap,blockSpacing,separators);result.visualX=p.x;result.visualY=p.y;}
        return result;
    });
}
// Visual metrics never change canonical cells. Reserve readable row gaps when
// headers exist, including during moving previews, to avoid hover/layout feedback.
function blockGap(value,gap) { return value===undefined ? gap : value; }
function measure(n,pitch,gap,blockSpacing,separators) {
    let font=0;
    for(const e of (separators||[])) if(e.displayMode && e.displayMode!=="line" && e.text) font=Math.max(font,e.fontSize||14);
    const cell=pitch-gap, rowGap=Math.max(gap,font ? font+8 : 0), bs=blockGap(blockSpacing,gap);
    return {cell:cell,xpitch:pitch,ypitch:cell+rowGap,rowGap:rowGap,
            blockWidth:n*pitch-gap,blockHeight:Math.max(n*cell+(n-1)*rowGap,font?font+8:0),
            horizontalGap:Math.max(bs,font ? font*3+8 : 0),verticalGap:Math.max(bs,font ? font+8 : 0)};
}
function pixel(row,column,n,sideways,pitch,gap,blockSpacing,separators) {
    const m=measure(n,pitch,gap,blockSpacing,separators),block=Math.floor(row/n),local=row%n;
    return {x:(sideways ? block*(m.blockWidth+m.horizontalGap) : 0)+column*m.xpitch,
            y:(sideways ? 0 : block*(m.blockHeight+m.verticalGap))+local*m.ypitch};
}
function extent(n,rows,sideways,pitch,gap,blockSpacing,separators) {
    const m=measure(n,pitch,gap,blockSpacing,separators),blocks=Math.ceil(rows/n);
    return {width:sideways ? blocks*m.blockWidth+(blocks-1)*m.horizontalGap : m.blockWidth,
            height:sideways ? Math.max(m.blockHeight,rows===1 && (separators||[]).some(e=>e.displayMode && e.displayMode!=="line" && e.text)?m.cell+m.rowGap:0) : pixel(rows-1,0,n,false,pitch,gap,blockSpacing,separators).y+m.cell+(rows===1 && (separators||[]).some(e=>e.displayMode && e.displayMode!=="line" && e.text)?m.rowGap:0)};
}
function textPosition(entry,rows) {
    const pos=entry.position===undefined ? 1 : entry.position;
    return entry.displayMode && entry.displayMode!=="line" && entry.text ? Math.max(1,Math.min(Math.max(1,rows-1),Math.round(pos))) : pos;
}
function separator(entry,n,rows,sideways,pitch,gap,areaWidth,blockSpacing,separators) {
    const all=separators || [entry],m=measure(n,pitch,gap,blockSpacing,all),pos=textPosition(entry,rows);
    const blocks=Math.ceil(rows/n),boundary=pos>0 && pos<n*blocks && Math.abs(pos-Math.round(pos/n)*n)<0.000001;
    const length=entry.length===undefined?70:entry.length,t=entry.thickness===undefined?1:entry.thickness;
    if(boundary && sideways) {
        const h=m.blockHeight*length/100;
        return {x:(pos/n)*(m.blockWidth+m.horizontalGap)-m.horizontalGap/2-t/2+(entry.offset||0),y:(m.blockHeight-h)/2,width:t,height:h,vertical:true};
    }
    const block=Math.min(Math.floor(pos/n),blocks-1),w=m.blockWidth*length/100;
    const cy=boundary ? (pos/n)*(m.blockHeight+m.verticalGap)-m.verticalGap/2 :
        (sideways?0:block*(m.blockHeight+m.verticalGap))+(pos-block*n)*m.ypitch-m.rowGap/2;
    return {x:(sideways?block*(m.blockWidth+m.horizontalGap):0)+(m.blockWidth-w)/2+(entry.offset||0),y:cy-t/2,width:w,height:t,vertical:false};
}
function automatic(entries,n,rows,sideways,settings) {
    if(settings.autoSeparators===false) return [];
    const out=[];
    for(let b=1;b<Math.ceil(rows/n);b++) {
        if(entries.some(e=>Math.abs(textPosition(e,rows)-b*n)<0.000001)) continue;
        out.push({id:"automatic-"+b,kind:"separator",position:b*n,automatic:true,
                  length:settings.autoSeparatorLength===undefined?70:settings.autoSeparatorLength,
                  thickness:settings.autoSeparatorThickness===undefined?1:settings.autoSeparatorThickness,
                  opacity:settings.autoSeparatorOpacity===undefined?0.4:settings.autoSeparatorOpacity,
                  color:settings.autoSeparatorColor||"",autoColor:!settings.autoSeparatorColor});
    }
    return out;
}
function gaps(n,rows,sideways,pitch,gap,blockSpacing,separators) {
    const m=measure(n,pitch,gap,blockSpacing,separators),out=[];
    for(let pos=1;pos<rows;pos++) {
        const block=Math.floor(pos/n),local=pos%n;
        if(local===0 && sideways) out.push({position:pos,x:block*(m.blockWidth+m.horizontalGap)-m.horizontalGap,y:0,width:Math.max(2,m.horizontalGap),height:m.blockHeight});
        else if(local===0) out.push({position:pos,x:0,y:block*(m.blockHeight+m.verticalGap)-m.verticalGap,width:m.blockWidth,height:Math.max(2,m.verticalGap)});
        else out.push({position:pos,x:sideways?block*(m.blockWidth+m.horizontalGap):0,y:(sideways?0:block*(m.blockHeight+m.verticalGap))+local*m.ypitch-m.rowGap,width:m.blockWidth,height:Math.max(2,m.rowGap)});
    }
    return out;
}
function length(available,grid,mode,percent) { return Math.max(1,Math.min(available,mode==="grid"?grid:mode==="custom"?available*percent/100:available)); }
function offset(available,length,alignment) { return alignment==="start"?0:alignment==="end"?available-length:(available-length)/2; }

// A text frame fits only the actual clear gap; fractional legacy positions and
// offsets that reach icons retain their data but cannot paint over those icons.
function separatorFrame(entry,n,rows,sideways,pitch,gap,areaWidth,blockSpacing,separators) {
    const all=separators || [entry],g=separator(entry,n,rows,sideways,pitch,gap,areaWidth,blockSpacing,all);
    if(!entry.displayMode || entry.displayMode==="line" || !entry.text) return g;
    const m=measure(n,pitch,gap,blockSpacing,all),pos=textPosition(entry,rows);
    if(g.vertical) {
        const w=Math.max(1,m.horizontalGap-2*Math.abs(entry.offset||0));
        const h=Math.max(g.height,Math.min(m.blockHeight,(entry.fontSize||14)+8));
        return {x:g.x+g.width/2-w/2,y:g.y+g.height/2-h/2,width:w,height:h,vertical:true};
    }
    const boundary=pos>0 && pos% n===0;
    const h=Math.max(entry.fontSize||14,Math.min((entry.fontSize||14)+8,boundary?m.verticalGap:m.rowGap));
    return {x:g.x,y:g.y+g.height/2-h/2,width:g.width,height:h,vertical:false};
}
