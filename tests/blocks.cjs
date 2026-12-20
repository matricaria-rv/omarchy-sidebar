const fs=require('fs'),vm=require('vm'),assert=require('node:assert/strict');
function read(name){const c=vm.createContext({});vm.runInContext(fs.readFileSync('qml/'+name+'.js','utf8').replace(/^\.pragma library\n/,''),c);return c;}
const b=read('BlockCarousel'),a=read('Appearance');let cases=0;
for(let columns=1;columns<=6;columns++)for(let rows=1;rows<=15;rows++)for(let height=2;height<=6;height++){
 const items=[];for(let r=0;r<rows;r++)for(let c=0;c<columns;c++)if((r*columns+c)%3!==1)items.push({row:r,column:c,name:'kept'});
 const separators=[{id:'start',position:0},{id:'inside',position:1},{id:'end',position:rows}];
 const before=JSON.stringify({items,separators}),blocks=b.blocks(items,separators,columns,rows,height);
 assert.equal(blocks.length,Math.ceil(rows/height));
 const cells=blocks.flatMap(block=>block.cells);assert.equal(cells.length,blocks.length*height*columns);
 assert.equal(cells.filter(c=>c.entry).length,items.length);
 for(const block of blocks)for(let r=0;r<height;r++)for(let c=0;c<columns;c++){
  const cell=block.cells[r*columns+c];assert.equal(cell.localRow,r);assert.equal(cell.localColumn,c);assert.equal(cell.row,block.startRow+r);assert.equal(cell.column,c);
 }
 const ids=blocks.flatMap(block=>block.separators.concat(block.before,block.after)).map(s=>s.id).sort();assert.equal(JSON.stringify(ids),JSON.stringify(separators.map(s=>s.id).sort()));
 assert.equal(JSON.stringify({items,separators}),before);cases++;
}
const raw={iconSize:48,cellSize:72,spacing:8,blockSpacing:40,columns:3,circularRows:2,carouselRadius:180,circularPosition:'center',circularOuterDiameter:800,circularInnerDiameter:300,circularRadialPosition:25};
const m=b.metrics(raw,[]);assert.equal(m.width,232);assert.equal(m.height,152);
const g=b.geometry(raw,2000,2000,[],true);assert.equal(g.outer,400);assert.equal(g.inner,150);assert.equal(g.radius,212.5);
const next=b.geometry({...raw,circularOuterDiameter:1000},2000,2000,[],true);assert.equal(next.inner,150);assert.equal(next.outer,500);
assert.equal(b.geometry({...raw,circularRadialPosition:100},2000,2000,[],true).radius,400);
for(const mode of ['grid','linear','circular']){
 const e=a.effective({...raw,displayMode:mode,modeStyles:{linear:{carouselIconSize:20,carouselSpacing:2},circular:{carouselIconSize:96,carouselSpacing:32}}});
 assert.equal(e.iconSize,48);assert.equal(e.carouselIconSize,48);assert.equal(e.cellSize,72);assert.equal(e.spacing,8);assert.equal(e.carouselSpacing,8);assert.equal(e.blockSpacing,40);
}
for(const angle of [0,17,90,180,275]){
 const r=angle*Math.PI/180,p=(row,col)=>{const x=col*m.pitch-m.width/2,y=row*m.ypitch-m.height/2;return {x:x*Math.cos(r)-y*Math.sin(r),y:x*Math.sin(r)+y*Math.cos(r)};};
 const p0=p(0,0),p1=p(1,2);assert(Math.abs(Math.hypot(p1.x-p0.x,p1.y-p0.y)-Math.hypot(2*m.pitch,m.ypitch))<1e-8);
}
assert(b.angleStep(250,200,80)>b.angleStep(250,200,0));
const pinned=[{row:0,column:0},{row:0,column:2},{row:1,column:0},{row:2,column:0}],blocks=b.blocks(pinned,[],3,3,2);
assert.equal(b.move(blocks,0,1,0,0,false),1);assert.equal(b.move(blocks,0,0,1,0,false),2);assert.equal(b.advance(blocks,0,1,false),3);assert.equal(b.advance(blocks,3,1,true),0);
console.log(`Rigid blocks: ${cases} rectangular sparse/padded layouts, separators, shared sizes, diameter independence and rotation distances passed`);
