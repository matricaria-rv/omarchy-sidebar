const fs=require('fs'),vm=require('vm'),assert=require('node:assert/strict');
const d=vm.createContext({});vm.runInContext(fs.readFileSync('qml/Decoration.js','utf8').replace(/^\.pragma library\n/,''),d);
const states=['hovered','selected','running','center'];let cases=0;
for(const state of states){
 const global={decorations:{[state]:{image:'/a.svg',scale:1.25}}},item={decorations:{enabled:true,[state]:{image:'/b.png',scale:2}}},before=JSON.stringify({global,item});
 assert.equal(d.resolve(global,item,state).image,'/b.png');item.decorations.enabled=false;assert.equal(d.resolve(global,item,state).image,'/a.svg');item.decorations.enabled=true;
 delete item.decorations[state];assert.equal(d.resolve(global,item,state).image,'/a.svg');item.decorations[state]={image:''};assert.equal(d.resolve(global,item,state).image,'');
 global.decorations.enabled=false;item.decorations.enabled=false;assert.equal(d.resolve(global,item,state),null);
 cases+=5;
}
assert.equal(d.selectedState(true,false,false,false),'running');assert.equal(d.selectedState(true,true,false,false),'hovered');assert.equal(d.selectedState(true,true,true,false),'selected');assert.equal(d.selectedState(true,true,true,true),'center');
assert.equal(d.source('/Папка #?%/a.svg','',''), 'file:///%D0%9F%D0%B0%D0%BF%D0%BA%D0%B0%20%23%3F%25/a.svg');
assert.equal(d.source('icons/a.svg','file:///config/',''),'file:///config/icons/a.svg');assert.equal(d.source('file:///a.png','',''),'file:///a.png');assert.equal(d.source('https://a.svg','',''),'');
console.log(`Decorations: ${cases} inheritance/override states; transparent fallback, state priority and local asset URLs passed`);
