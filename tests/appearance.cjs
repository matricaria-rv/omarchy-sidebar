const fs=require('fs'),vm=require('vm'),assert=require('node:assert/strict');
function read(name){const c=vm.createContext({});vm.runInContext(fs.readFileSync('qml/'+name+'.js','utf8').replace(/^\.pragma library\n/,''),c);return c;}
const a=read('Appearance'),p=read('StylePresets'),k=read('KeyMap'),d=read('Decoration');
const config={appearance:{displayMode:'linear',carouselIconSize:48,spacing:12},pages:[{id:'main',items:[{row:3,column:2,kind:'folder',name:'kept',path:'/tmp'}],separators:[{id:'s',position:2}]}],behavior:{toggleKey:'SUPER + ALT + Z'}};
const pins=JSON.stringify(config.pages),keys=JSON.stringify(config.behavior);
a.set(config.appearance,'iconSize',64);assert.equal(a.effective(config.appearance).cellSize,64);
const id=p.create(config,'Day');config.appearance.spacing=30;p.load(config,id);assert.equal(config.appearance.spacing,12);assert.equal(JSON.stringify(config.pages),pins);assert.equal(JSON.stringify(config.behavior),keys);
p.rename(config,id,'Night');assert.equal(config.stylePresets[0].name,'Night');assert.throws(()=>p.create(config,'night'));config.appearance.spacing=20;p.save(config,id);config.appearance.spacing=2;p.load(config,id);assert.equal(config.appearance.spacing,20);p.remove(config,id);assert.equal(config.stylePresets.length,0);
for(const [scan,x,y] of [[25,0,-1],[38,-1,0],[39,0,1],[40,1,0]]){const r=k.direction(0x01000000,scan,'ц');assert.equal(r.x,x);assert.equal(r.y,y);}
for(const [key,x,y] of [[87,0,-1],[65,-1,0],[83,0,1],[68,1,0]]){const r=k.direction(key,0,'');assert.equal(r.x,x);assert.equal(r.y,y);}
const fitted=d.fit(200,100,100,100);assert.equal(fitted.width,100);assert.equal(fitted.height,50);assert.equal(fitted.y,25);
console.log('Appearance: shared geometry, presets, WASD and decorative aspect passed');
