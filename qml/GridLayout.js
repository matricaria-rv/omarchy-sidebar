.pragma library
function horizontal(side) { return side === "top" || side === "bottom"; }
function project(row, column, n, sideways) {
    return sideways ? {row: row % n, column: Math.floor(row / n) * n + column} : {row:row,column:column};
}
function unproject(row, column, n, sideways) {
    return sideways ? {row:Math.floor(column/n)*n+row,column:column%n} : {row:row,column:column};
}
function dimensions(n, rows, sideways) { return sideways ? {columns:Math.ceil(rows/n)*n,rows:n} : {columns:n,rows:rows}; }
function items(entries,n,sideways,rows) { return entries.map(e => Object.assign({},e,(e.row >= (rows===undefined?Infinity:rows) || e.column>=n) ? {row:999999,column:999999} : project(e.row,e.column,n,sideways))); }
function separator(entry,n,rows,sideways,pitch,gap,areaWidth) {
    const pos=entry.position === undefined ? 1 : entry.position;
    const blocks=Math.ceil(rows/n), boundary=sideways && pos>0 && pos<n*blocks && Math.abs(pos-Math.round(pos/n)*n)<0.000001;
    const length=entry.length === undefined ? 70 : entry.length, thickness=entry.thickness === undefined ? 1 : entry.thickness;
    if (boundary) {
        const h=(n*pitch-gap)*length/100;
        return {x:pos*pitch-gap/2-thickness/2+(entry.offset||0),y:(n*pitch-gap-h)/2,width:thickness,height:h,vertical:true};
    }
    const block=sideways ? Math.min(Math.floor(pos/n),blocks-1) : 0;
    const width=sideways ? n*pitch-gap : areaWidth;
    const w=width*length/100;
    return {x:block*n*pitch+(width-w)/2+(entry.offset||0),y:(pos-block*n)*pitch-gap/2-thickness/2,width:w,height:thickness,vertical:false};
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
function gaps(n,rows,sideways,pitch,gap) {
    const out=[];
    for(let pos=1;pos<rows;pos++) {
        if(sideways && pos%n===0) out.push({position:pos,x:pos*pitch-gap,y:0,width:gap,height:n*pitch-gap});
        else out.push({position:pos,x:sideways?Math.floor(pos/n)*n*pitch:0,y:(sideways?pos%n:pos)*pitch-gap,width:n*pitch-gap,height:gap});
    }
    return out;
}
function length(available,grid,mode,percent) { return Math.max(1,Math.min(available,mode==="grid"?grid:mode==="custom"?available*percent/100:available)); }
function offset(available,length,alignment) { return alignment==="start"?0:alignment==="end"?available-length:(available-length)/2; }
