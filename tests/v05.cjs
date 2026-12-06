const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
function moduleFor(name){const ctx={};vm.createContext(ctx);vm.runInContext(fs.readFileSync(__dirname+'/../qml/'+name+'.js','utf8').replace('.pragma library',''),ctx);return ctx;}
const grid=moduleFor('GridLayout');let cases=0;
for(const n of [1,2,3,4,12]) for(const rows of [1,2,10,12,40]) for(const gap of [0,12,48]) for(const spacing of [0,48,128]) {
 const pitch=48+gap,blocks=Math.ceil(rows/n),extent=grid.extent(n,rows,true,pitch,gap,spacing);
 assert.equal(extent.width,blocks*(n*pitch-gap)+(blocks-1)*spacing);
 assert.equal(grid.extent(n,rows,false,pitch,gap,spacing).width,n*pitch-gap);
 for(let r=0;r<rows;r++)for(let c=0;c<n;c++) {
  const p=grid.pixel(r,c,n,true,pitch,gap,spacing);
  assert.equal(p.x,Math.floor(r/n)*(n*pitch-gap+spacing)+c*pitch);assert.equal(p.y,(r%n)*pitch);cases++;
 }
 if(blocks>1){const sep=grid.separator({position:n},n,rows,true,pitch,gap,extent.width,spacing);
  const gapArea=grid.gaps(n,rows,true,pitch,gap,spacing).find(g=>g.position===n);
  assert.equal(sep.x+sep.width/2,n*pitch-gap+spacing/2);assert.equal(gapArea.x,n*pitch-gap);
 }
}
for(const side of [false,true]) {
 const f=grid.separatorFrame({position:3,displayMode:'lineText',text:'title',fontSize:30},3,12,side,60,12,708,48);
 assert.equal(f.vertical,side);assert.ok(side?f.width>=48:f.height>=30);
}
const wm=moduleFor('WindowMatch');
const catalog=[{id:'org.example.Editor.desktop',startupClass:'Editor'},{id:'Firefox',startupClass:'Navigator'},{id:'FirefoxProfile',startupClass:'Navigator'}];
const windows=[{address:'abc',class:'Editor',initialClass:'',focusHistoryID:2},{address:'0xdef',appId:'org.example.Editor',focusHistoryID:0},{address:'0x123',class:'Navigator'},{address:'0x456',title:'Editor',class:'unrelated'},{address:'0xaaa',class:'Editor',mapped:false}];
assert.equal(wm.matches({kind:'desktop',desktopId:'org.example.Editor'},catalog,windows).length,2);
assert.equal(wm.matches({kind:'desktop',desktopId:'Firefox'},catalog,windows).length,0);
assert.equal(wm.matches({kind:'desktop',desktopId:'Firefox',windowClass:'Navigator'},catalog,windows).length,1);
assert.equal(wm.matches({kind:'command',windowClass:'EDITOR'},catalog,windows).length,1);
assert.equal(wm.matches({kind:'folder'},catalog,windows).length,0);
assert.equal(wm.matches({kind:'desktop',desktopId:'missing'},catalog,windows).length,0);
assert.equal(wm.matches({kind:'desktop',desktopId:'Firefox'},catalog,[{address:'0x1',initialClass:'Firefox'}]).length,1);
const found=wm.matches({kind:'desktop',desktopId:'org.example.Editor'},wm.catalogIndex(catalog),windows);
assert.equal(wm.ordered(found,{})[0].address,'0xdef');assert.equal(wm.ordered(found,{'0xabc':4})[0].address,'abc');
assert.equal(wm.focusRequest('abc',true),'hl.dsp.focus({ window = "address:0xabc" })');assert.equal(wm.focusRequest('0xabc',false),'focuswindow address:0xabc');
assert.throws(()=>wm.focusRequest('abc; exec bad',true));
assert.equal(wm.shouldFocus('always',false),false);assert.equal(wm.shouldFocus('focus',true),false);assert.equal(wm.shouldFocus('focus-shift',true),false);assert.equal(wm.shouldFocus('focus-shift',false),true);
const pages=moduleFor('Pages');
const config={appearance:{columns:3,rows:12},behavior:{startPageId:'main'},pages:[{id:'main',items:[{kind:'folder',name:'kept',path:'/tmp',row:5,column:2}],separators:[{id:'old',kind:'separator',position:3,text:'kept',displayMode:'lineText'}]}]};
const canonical=JSON.stringify(config.pages[0]);const id=pages.create(config,'Work');
assert.ok(id && id!=='main');assert.equal(config.pages.length,2);
pages.rename(config,id,'Робота');assert.equal(config.pages[1].name,'Робота');
assert.equal(pages.transfer(config,'main',id,config.pages[0].items[0],true),true);assert.equal(config.pages[1].items[0].row,5);assert.equal(JSON.stringify(config.pages[0]),canonical);
assert.equal(pages.transfer(config,'main',id,config.pages[0].separators[0],false),true);assert.equal(config.pages[0].separators.length,0);
const duplicate=pages.duplicate(config,id);assert.notEqual(config.pages[2].separators[0].id,'old');assert.equal(config.pages[2].separators[0].text,'kept');
assert.equal(pages.reorder(config,duplicate,-1),true);assert.equal(config.pages[1].id,duplicate);
config.behavior.startPageId=id;pages.remove(config,id);assert.equal(config.behavior.startPageId,'main');pages.remove(config,duplicate);assert.throws(()=>pages.remove(config,'main'));
assert.equal(config.pages[0].items[0].row,5);assert.throws(()=>pages.rename(config,'main',''));
const nav=moduleFor('Navigation');
const around=[{row:5,column:0},{row:1,column:2},{row:3,column:1}];
assert.equal(nav.next(grid.items(around,3,true,12,60,12,0),0,0,-1,12,3),1);
assert.equal(nav.next(grid.items(around,3,true,12,60,12,128),0,0,-1,12,3),2);
// Shift always bypasses native focus, even for the legacy focus-only setting.
for(const mode of ['always','focus','focus-shift']) assert.equal(wm.shouldFocus(mode,true),false);
const chrome={kind:'desktop',desktopId:'google-chrome.desktop',name:'Chrome',row:5,column:2,icon:'chrome',windowClass:'Google-chrome',repeatCommand:'google-chrome-stable --new-window'};
const saved=JSON.stringify(chrome),repeat=wm.launchItem(chrome,true);
assert.equal(wm.launchItem(chrome,false),chrome);assert.equal(repeat.kind,'command');assert.equal(repeat.command,'google-chrome-stable --new-window');assert.equal(JSON.stringify(chrome),saved);
assert.equal(wm.hasCustomCommand(chrome),true);
for(const value of [undefined,'','   ']){const entry={...chrome,repeatCommand:value};assert.equal(wm.launchItem(entry,true),entry);assert.equal(wm.hasCustomCommand(entry),false);}
assert.equal(wm.launchItem({kind:'command',name:'task',command:'old',repeatCommand:'new'},true).command,'new');
assert.equal(wm.launchItem({kind:'folder',name:'folder',path:'/tmp',repeatCommand:'file-manager --new-window'},true).kind,'command');
console.log('v0.5: '+cases+' pixel geometry cells; block gaps, passive text frames, window identity/MRU/focus and page CRUD/transfer passed');
