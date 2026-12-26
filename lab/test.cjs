// node test.cjs
const fs=require('node:fs'),assert=require('node:assert/strict');
const src=['fixture.js','model.js'].map(f=>fs.readFileSync(__dirname+'/'+f,'utf8')).join('\n');
const {Basin,terrain,grid,sea,N,W,H,DX,observed,LAST,fixture}=
    new Function(src+'\nreturn {Basin,terrain,grid,sea,N,W,H,DX,observed,LAST,fixture}')();
assert.equal(fixture.levels.length,1345);
assert.equal(observed(0),2.283);
assert.equal(observed(1),2.38);
assert.equal(observed(LAST),fixture.levels.at(-1));
assert.equal(terrain().length,N);
let bed=grid().fill(-2);
let a=new Basin(bed);
a.update(0,.0001,1);
const mid=W*100+160,p={x:160,y:100};
assert.equal(a.area,N*DX**2);
assert(a.u[mid]<0);
a.advect(p,120);
assert(p.x<160);
a.update(0,-.0001,1);
assert(a.u[mid]>0);
a.update(0,0,1);
assert.equal(Math.abs(a.u[mid]),0);
bed[mid-1]=bed[mid+1]=bed[mid+W]=bed[mid-W]=1;
a.rebuild();a.update(0,.0001,.5);
assert.equal(a.wet[mid],0);
a.update(1.1,.0001,1.1);
assert.equal(a.wet[mid],1);
a.update(-.5,-.0001,1.1);
assert.equal(a.wet[mid],2);
assert.equal(a.depth[mid],3);
assert.equal(a.pools,400);
bed[mid+1]=-2;
a.rebuild();a.update(-.5,-.0001,1.1);
assert.equal(a.depth[mid],1.5);
assert.equal(a.pools,0);
a=new Basin(terrain());
for(const t of [0,6,12,18,24,336]){
    a.update(sea(t,'gauge'),.0001,2.5);
    assert(a.u.every(Number.isFinite)&&a.v.every(Number.isFinite));
    assert(a.depth.every(x=>x>=0));
}
console.log('Passed gauge, flow, drift, barrier, pool, breach and finite-value checks.');
