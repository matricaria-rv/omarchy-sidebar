const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const g={};vm.createContext(g);vm.runInContext(fs.readFileSync(__dirname+'/../qml/GridLayout.js','utf8').replace('.pragma library',''),g);
let count=0;
for(const n of [1,2,3,4,12])for(const rows of [1,5,12,40])for(const side of [false,true])for(const gap of [0,12,48])for(const bs of [0,48,128]){
 const seps=[{kind:'separator',position:1.5,displayMode:'lineText',text:'Visible header',fontSize:24,length:100}],m=g.measure(n,60+gap,gap,bs,seps);
 const size=g.extent(n,rows,side,60+gap,gap,bs,seps);
 for(let r=0;r<rows;r++)for(let c=0;c<n;c++){
  const p=g.pixel(r,c,n,side,60+gap,gap,bs,seps),v=g.project(r,c,n,side),back=g.unproject(v.row,v.column,n,side);
  assert.equal(back.row,r);assert.equal(back.column,c);assert.ok(p.x+60<=size.width+0.0001);assert.ok(p.y+60<=size.height+0.0001);count++;
 }
 const f=g.separatorFrame(seps[0],n,rows,side,60+gap,gap,size.width,bs,seps);
 assert.ok(f.width>0 && f.height>=24);assert.ok(f.x>=0 && f.y>=0 && f.x+f.width<=size.width+0.001 && f.y+f.height<=size.height+0.001);if(!f.vertical)assert.equal(f.width,m.blockWidth);
 const auto=g.automatic([],n,rows,side,{});assert.equal(auto.length,Math.ceil(rows/n)-1);
 if(rows>n){const a=g.pixel(n-1,0,n,false,60+gap,gap,bs,[]),b=g.pixel(n,0,n,false,60+gap,gap,bs,[]);assert.equal(b.y-a.y-60,bs);}
 const line=g.separator({position:n,length:100},n,Math.max(rows,n+1),side,60+gap,gap,size.width,bs,[]);
 assert.equal(side?line.height:line.width,side?g.measure(n,60+gap,gap,bs,[]).blockHeight:m.blockWidth);
}
const tiny=[{position:1,displayMode:'lineText',text:'Header',fontSize:48,length:1}];
const frame=g.separatorFrame(tiny[0],1,3,true,16,0,48,0,tiny),size=g.extent(1,3,true,16,0,0,tiny);
assert.ok(frame.height>=48 && frame.y>=0 && frame.y+frame.height<=size.height);
console.log('Grid regressions: '+count+' canonical cells; vertical blocks/auto lines, 100% lengths and visible headers passed');
