const fs=require('fs'),vm=require('vm'),assert=require('node:assert/strict');
const c=vm.createContext({});vm.runInContext(fs.readFileSync('qml/CarouselLayout.js','utf8').replace(/^\.pragma library\n/,''),c);
const wheel=vm.createContext({});vm.runInContext(fs.readFileSync('qml/WheelInput.js','utf8').replace(/^\.pragma library\n/,''),wheel);
let cases=0;
for(let columns=1;columns<=12;columns++)for(let rows=1;rows<=40;rows++){
    const items=[];for(let row=0;row<rows;row++)for(let column=0;column<columns;column++)if((row*columns+column)%3!==1)items.push({row,column,kind:'command',name:'kept',command:'true'});
    const separators=[{position:1,id:'line'},{position:1.5,id:'heading',displayMode:'lineText',text:'ГРУПА'}],before=JSON.stringify({items,separators});
    for(const unit of ['row','icon']){
        const slots=c.slots(items,separators,columns,rows,unit),cells=slots.flatMap(s=>s.cells);
        assert.equal(cells.length,columns*rows);assert.equal(cells.filter(s=>s.entry).length,items.length);
        assert.equal(slots.filter(s=>s.kind==='separator').length,2);
        for(let i=0;i<items.length;i++)assert(slots[c.slotFor(slots,i)].cells.some(cell=>cell.sourceIndex===i));
        if(items.length){const last=items.length-1;assert.equal(c.step(slots,last,1,false),last);assert.equal(c.step(slots,last,1,true),0);assert.equal(c.step(slots,0,-1,false),0);assert.equal(c.step(slots,0,-1,true),last);}
        assert.equal(JSON.stringify({items,separators}),before);cases++;
    }
}
for(const position of ['center','left','right','top','bottom']){
    assert.equal(c.arc(position).sweep,position==='center'?300:180);
    for(const [w,h] of [[700,600],[1920,1080],[300,240]]){
        const orbit=c.orbit(position,w,h,180,64,36);
        assert(orbit.radius>0);assert(orbit.x>=0&&orbit.x<=w);assert(orbit.y>=0&&orbit.y<=h);
    }
}
assert.equal(c.distance(0,9,10,true),1);assert.equal(c.distance(9,0,10,true),-1);
assert.equal(c.distance(0,9,10,false),-9);assert.equal(c.step([],0,1,true),-1);
for(const [x,y,h,v] of [[120,0,true,1],[0,-120,false,-1],[240,-120,true,2],[120,-240,false,-2]]){
    const d=wheel.delta({pixelDelta:{x:0,y:0},angleDelta:{x,y}});assert.equal(d.horizontal,h);assert.equal(d.value,v);assert(!d.pixels);
}
assert.equal(wheel.delta({pixelDelta:{x:4,y:40},angleDelta:{x:0,y:0}}).value,40);
console.log(`Carousel: ${cases} sparse/row/icon layouts; holes, headers, finite/loop navigation, five arcs and both wheel axes passed`);
