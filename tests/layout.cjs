const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const ctx={};vm.createContext(ctx);
vm.runInContext(fs.readFileSync(__dirname+'/../qml/GridLayout.js','utf8').replace('.pragma library',''),ctx);
let cases=0;
for(let n=1;n<=12;n++) for(let rows=1;rows<=40;rows++) {
  const dims=ctx.dimensions(n,rows,true);
  assert.equal(dims.rows,n);assert.equal(dims.columns,Math.ceil(rows/n)*n);
  const seen=new Set();
  for(let row=0;row<rows;row++) for(let col=0;col<n;col++) {
    const h=ctx.project(row,col,n,true),v=ctx.unproject(h.row,h.column,n,true);
    assert.equal(h.row,row%n); assert.equal(h.column,Math.floor(row/n)*n+col);
    assert.equal(v.row,row);assert.equal(v.column,col);
    seen.add(h.row+','+h.column);cases++;
  }
  assert.equal(seen.size,rows*n);
}
assert.equal(ctx.project(4,2,3,true).row,1);assert.equal(ctx.project(4,2,3,true).column,5);
assert.equal(ctx.dimensions(3,10,true).columns*3-3*10,6); // padded final block
const sparse=[{kind:'folder',row:0,column:2},{kind:'command',row:5,column:0},{kind:'desktop',row:20,column:2}];
const displayed=ctx.items(sparse,3,true,12);
assert.equal(displayed.length,3);assert.equal(displayed[1].column,3);assert.equal(displayed[2].row,999999);
assert.equal(sparse[1].row,5);
let auto=ctx.automatic([],3,12,true,{});assert.equal(auto.length,3);
assert.equal(ctx.automatic([{position:3},{position:6.0000001}],3,12,true,{}).length,1);
assert.equal(ctx.automatic([],3,12,false,{}).length,0);
assert.equal(ctx.automatic([],3,12,true,{autoSeparators:false}).length,0);
let internal=ctx.separator({position:4.5,length:50,thickness:2,offset:7},3,12,true,60,12,708);
assert.equal(internal.vertical,false);assert.equal(internal.y,83);assert.equal(internal.x,229);
let boundary=ctx.separator({position:3,length:70,thickness:1},3,12,true,60,12,708);
assert.equal(boundary.vertical,true);assert.equal(boundary.x,173.5);assert.equal(boundary.width,1);
const gaps=ctx.gaps(3,10,true,60,12);assert.equal(gaps.length,9);
assert.equal(gaps.find(g=>g.position===3).width,12);assert.equal(gaps.find(g=>g.position===4).y,48);
assert.equal(ctx.length(800,1000,'grid',70),800);assert.equal(ctx.length(800,400,'grid',70),400);
assert.equal(ctx.length(800,400,'custom',25),200);assert.equal(ctx.length(800,400,'full',25),800);
assert.equal(ctx.offset(800,200,'start'),0);assert.equal(ctx.offset(800,200,'center'),300);assert.equal(ctx.offset(800,200,'end'),600);
const nav={};vm.createContext(nav);vm.runInContext(fs.readFileSync(__dirname+'/../qml/Navigation.js','utf8').replace('.pragma library',''),nav);
const positions=ctx.items([{row:2,column:0},{row:3,column:0},{row:3,column:2}],3,true,12);
assert.equal(nav.next(positions,0,1,0,12,3),1);assert.equal(nav.next(positions,1,1,0,12,3),2);
assert.equal(nav.next(positions,1,-1,0,12,3),0);
console.log('Layout: '+cases+' reversible cells, sparse blocks, separators, navigation and size modes passed');
