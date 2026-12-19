const fs=require('fs'),vm=require('vm'),assert=require('node:assert/strict');
function read(name){const c=vm.createContext({});vm.runInContext(fs.readFileSync('qml/'+name+'.js','utf8').replace(/^\.pragma library\n/,''),c);return c;}
const a=read('Appearance'),p=read('StylePresets'),c=read('CarouselLayout'),k=read('KeyMap'),d=read('Decoration');
const config={appearance:{displayMode:'linear',carouselIconSize:48,spacing:12},pages:[{id:'main',items:[{row:3,column:2,kind:'folder',name:'kept',path:'/tmp'}],separators:[{id:'s',position:2}]}],behavior:{toggleKey:'SUPER + ALT + Z'}};
const pins=JSON.stringify(config.pages),keys=JSON.stringify(config.behavior);
a.set(config.appearance,'carouselIconSize',64);config.appearance.displayMode='circular';assert.equal(a.effective(config.appearance).carouselIconSize,48);a.set(config.appearance,'carouselIconSize',32);config.appearance.displayMode='linear';assert.equal(a.effective(config.appearance).carouselIconSize,64);assert.equal(config.appearance.spacing,12);
const id=p.create(config,'Day');config.appearance.spacing=30;p.load(config,id);assert.equal(config.appearance.spacing,12);assert.equal(JSON.stringify(config.pages),pins);assert.equal(JSON.stringify(config.behavior),keys);
p.rename(config,id,'Night');assert.equal(config.stylePresets[0].name,'Night');assert.throws(()=>p.create(config,'night'));config.appearance.spacing=20;p.save(config,id);config.appearance.spacing=2;p.load(config,id);assert.equal(config.appearance.spacing,20);p.remove(config,id);assert.equal(config.stylePresets.length,0);
for(const [scan,x,y] of [[25,0,-1],[38,-1,0],[39,0,1],[40,1,0]]){const r=k.direction(0x01000000,scan,'ц');assert.equal(r.x,x);assert.equal(r.y,y);}
for(const [key,x,y] of [[87,0,-1],[65,-1,0],[83,0,1],[68,1,0]]){const r=k.direction(key,0,'');assert.equal(r.x,x);assert.equal(r.y,y);}
let checks=0;
for(let columns=1;columns<=12;columns++)for(let rows=1;rows<=15;rows++)for(let lanes=1;lanes<=6;lanes++){
 const items=[];for(let r=0;r<rows;r++)for(let col=0;col<columns;col++)if((r*columns+col)%3!==1)items.push({row:r,column:col});
 const lines=[{id:'group',position:Math.ceil(rows/2)}],before=JSON.stringify({items,lines}),slots=c.slots(items,lines,columns,rows,'rings',lanes),cells=slots.reduce((all,s)=>all.concat(s.cells),[]);
 assert.equal(cells.filter(cell=>cell.sourceIndex>=0).length,items.length);assert.equal(slots.filter(s=>s.kind==='separator').length,1);
 for(let i=0;i<items.length;i++)assert(c.slotFor(slots,i)>=0);
 assert.equal(JSON.stringify({items,lines}),before);checks++;
}
const rowItems=[{row:0,column:0},{row:0,column:2},{row:2,column:1}],slots=c.slots(rowItems,[],3,3,'row');
assert.equal(c.shiftSlot(slots,-1,-1,false),0);assert.equal(c.move(slots,0,1,0,true,false,false),1);assert.equal(c.move(slots,0,0,1,true,false,false),2);assert.equal(c.move(slots,0,1,0,true,true,false),2);assert.equal(c.shiftSlot(slots,0,1,false),2);
for(const pos of ['left','right','top','bottom']){const o=c.orbit(pos,640,480,180,64,40);assert.equal(pos==='left'?o.x:pos==='right'?o.x:pos==='top'?o.y:o.y,pos==='left'||pos==='top'?0:pos==='right'?640:480);const hero=c.hero(pos,o,64,25,-10),base=c.hero(pos,o,64,0,0);assert.equal(hero.x-base.x,25);assert.equal(hero.y-base.y,-10);}
const fitted=d.fit(200,100,100,100);assert.equal(fitted.width,100);assert.equal(fitted.height,50);assert.equal(fitted.y,25);
console.log(`Appearance: ${checks} concentric sparse layouts, row directions, XKB WASD, edge centers, independent mode values and preset CRUD passed`);
