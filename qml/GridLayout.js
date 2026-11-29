.pragma library
function horizontal(side) { return side === "top" || side === "bottom"; }
function project(row, column, n, sideways) {
    return sideways ? {row: row % n, column: Math.floor(row / n) * n + column} : {row:row,column:column};
}
function unproject(row, column, n, sideways) {
    return sideways ? {row:Math.floor(column/n)*n+row,column:column%n} : {row:row,column:column};
}
function dimensions(n, rows, sideways) { return sideways ? {columns:Math.ceil(rows/n)*n,rows:n} : {columns:n,rows:rows}; }
function items(entries,n,sideways,rows,pitch,gap,blockSpacing) {
    return entries.map(e=> {
        const visible=e.row<(rows===undefined?Infinity:rows) && e.column<n;
        const result=Object.assign({},e,visible ? project(e.row,e.column,n,sideways) : {row:999999,column:999999});
        if(pitch!==undefined){const p=pixel(e.row,e.column,n,sideways,pitch,gap,blockSpacing);result.visualX=p.x;result.visualY=p.y;}
        return result;
    });
}
// Pixel geometry is separate from logical block projection. blockSpacing replaces
// the ordinary cell gap at block boundaries; it never changes row/column.
function blockGap(value,gap) { return value===undefined ? gap : value; }
function pixel(row,column,n,sideways,pitch,gap,blockSpacing) {
    const pos=project(row,column,n,sideways), block=sideways ? Math.floor(row/n) : 0;
    return {x:pos.column*pitch+block*(blockGap(blockSpacing,gap)-gap),y:pos.row*pitch};
}
function extent(n,rows,sideways,pitch,gap,blockSpacing) {
    const dims=dimensions(n,rows,sideways);
    return {width:dims.columns*pitch-gap+(sideways ? (Math.ceil(rows/n)-1)*(blockGap(blockSpacing,gap)-gap) : 0),height:dims.rows*pitch-gap};
}
function separator(entry,n,rows,sideways,pitch,gap,areaWidth,blockSpacing) {
    const pos=entry.position === undefined ? 1 : entry.position;
    const blocks=Math.ceil(rows/n), boundary=sideways && pos>0 && pos<n*blocks && Math.abs(pos-Math.round(pos/n)*n)<0.000001;
    const length=entry.length === undefined ? 70 : entry.length, thickness=entry.thickness === undefined ? 1 : entry.thickness;
    if (boundary) {
        const h=(n*pitch-gap)*length/100;
        return {x:(pos/n)*(n*pitch-gap+blockGap(blockSpacing,gap))-blockGap(blockSpacing,gap)/2-thickness/2+(entry.offset||0),y:(n*pitch-gap-h)/2,width:thickness,height:h,vertical:true};
    }
    const block=sideways ? Math.min(Math.floor(pos/n),blocks-1) : 0;
    const width=sideways ? n*pitch-gap : areaWidth;
    const w=width*length/100;
    return {x:block*(n*pitch-gap+blockGap(blockSpacing,gap))+(width-w)/2+(entry.offset||0),y:(pos-block*n)*pitch-gap/2-thickness/2,width:w,height:thickness,vertical:false};
}
function automatic(entries,n,rows,sideways,settings) {
    if (!sideways || settings.autoSeparators === false) return [];
    const out=[];
    for(let b=1;b<Math.ceil(rows/n);b++) {
        if(entries.some(e=>Math.abs((e.position||0)-b*n)<0.000001)) continue;
        out.push({id:"automatic-"+b,kind:"separator",position:b*n,automatic:true,
                  length:settings.autoSeparatorLength===undefined?70:settings.autoSeparatorLength,
                  thickness:settings.autoSeparatorThickness===undefined?1:settings.autoSeparatorThickness,
                  opacity:settings.autoSeparatorOpacity===undefined?0.4:settings.autoSeparatorOpacity,
                  color:settings.autoSeparatorColor||"",autoColor:!settings.autoSeparatorColor});
    }
    return out;
}
function gaps(n,rows,sideways,pitch,gap,blockSpacing) {
    const out=[];
    for(let pos=1;pos<rows;pos++) {
        if(sideways && pos%n===0) out.push({position:pos,x:(pos/n)*(n*pitch-gap+blockGap(blockSpacing,gap))-blockGap(blockSpacing,gap),y:0,width:Math.max(2,blockGap(blockSpacing,gap)),height:n*pitch-gap});
        else out.push({position:pos,x:sideways?Math.floor(pos/n)*(n*pitch-gap+blockGap(blockSpacing,gap)):0,y:(sideways?pos%n:pos)*pitch-gap,width:n*pitch-gap,height:Math.max(2,gap)});
    }
    return out;
}
function length(available,grid,mode,percent) { return Math.max(1,Math.min(available,mode==="grid"?grid:mode==="custom"?available*percent/100:available)); }
function offset(available,length,alignment) { return alignment==="start"?0:alignment==="end"?available-length:(available-length)/2; }

// A text frame fits only the actual clear gap; fractional legacy positions and
// offsets that reach icons retain their data but cannot paint over those icons.
function separatorFrame(entry,n,rows,sideways,pitch,gap,areaWidth,blockSpacing) {
    const g=separator(entry,n,rows,sideways,pitch,gap,areaWidth,blockSpacing);
    const mode=entry.displayMode||"line", pos=entry.position===undefined?1:entry.position;
    if(mode==="line") return g;
    const clear=g.vertical ? Math.max(0,blockGap(blockSpacing,gap)-2*Math.abs(entry.offset||0)) : Math.max(0,gap-2*Math.abs(pos-Math.round(pos))*pitch);
    const size=mode==="line" ? (entry.thickness||1) : Math.max(entry.thickness||1,(entry.fontSize||14)+4);
    if(g.vertical) { const w=Math.min(clear,mode==="line" ? size : clear);return {x:g.x+g.width/2-w/2,y:g.y,width:w,height:g.height,vertical:true}; }
    const h=Math.min(clear,size);return {x:g.x,y:g.y+g.height/2-h/2,width:g.width,height:h,vertical:false};
}
