/* Pure grid model. Coordinates are columns east and rows south.
   Heights in metres ODN, distances in metres, time in hours UTC. */
const W=320,H=200,N=W*H,DX=20,LAST=336;
const clamp=(x,l,h)=>Math.min(h,Math.max(l,x));
const grid=()=>new Float32Array(N);
const cells=[1,-1,W,-W];
function adjacent(i,d){
    return i+d>=0 && i+d<N && !(d===1 && i%W===W-1) && !(d===-1 && i%W===0);
}
function observed(t){
    const k=clamp(t*4,0,fixture.levels.length-1), j=Math.floor(k);
    return fixture.levels[j]+(k-j)*((fixture.levels[j+1]??fixture.levels[j])-fixture.levels[j]);
}
function sea(t,mode){
    if(mode==='gauge') return observed(t);
    // Deliberately simple solar and lunar semidiurnal experiment.
    return 0.2+1.96*Math.cos(2*Math.PI*(t-6)/12.4206)+0.82*Math.cos(2*Math.PI*(t-6)/12);
}
function slope(t,mode){
    let a=Math.max(0,t-.25),b=Math.min(LAST,t+.25);
    return (sea(b,mode)-sea(a,mode))/(b-a)/3600;
}
function terrain(){
    const b=Uint8Array.from(atob(fixture.terrain),x=>x.charCodeAt(0));
    const v=new DataView(b.buffer);
    return grid().map((_,i)=>v.getInt16(i*2,true)/100);
}
// A smooth illustrative bed under low returns, never treated as soundings.
function channel(z,i){
    if(z>=-1.35) return 0;
    const x=i%W,y=Math.floor(i/W);
    const centre=207-.30*x-.00052*x*x;
    let cut=3.7*Math.exp(-(((y-centre)/23)**2));
    return -clamp((-1.35-z)*2.4,0,1)*(.85+cut);
}
class Heap {
    constructor(){this.a=[];}
    push(i,v){
        let a=this.a,k=a.length;
        while(k && a[(k-1)>>1].v>v){a[k]=a[(k-1)>>1];k=(k-1)>>1;}
        a[k]={i,v};
    }
    pop(){
        let a=this.a,top=a[0],last=a.pop(),k=0;
        if(a.length){
            while(2*k+1<a.length){
                let j=2*k+1;
                if(j+1<a.length && a[j+1].v<a[j].v) j++;
                if(a[j].v>=last.v) break;
                a[k]=a[j]; k=j;
            }
            a[k]=last;
        }
        return top;
    }
}
class Basin {
    constructor(bed){
        this.bed=bed;
        this.spill=grid(); this.depth=grid(); this.wet=new Uint8Array(N);
        this.u=grid();this.v=grid(); this.fx=grid();this.fy=grid();
        this.rebuild();
    }
    // Lowest barrier you must overtop on any four-connected route to the sea.
    rebuild(){
        let q=new Heap(),s=this.spill,z=this.bed;
        s.fill(Infinity);
        for(let i=W-1;i<N;i+=W) q.push(i,s[i]=z[i]);
        while(q.a.length){
            const {i}=q.pop();
            for(let d of cells){
                let j=i+d;
                if(adjacent(i,d)&&s[j]===Infinity) q.push(j,s[j]=Math.max(s[i],z[j]));
            }
        }
        this.band=null;
    }
    // Quasi-static tidal prism approximation, not a momentum solver.
    // Compute a depth-weighted path cost to the eastern edge. Spread storage
    // demand among downhill faces rather than forcing a single-cell stream.
    route(level){
        const z=this.bed, dist=new Float64Array(N).fill(Infinity),q=new Heap();
        const order=[],area=grid(),k=grid(),fx=this.fx,fy=this.fy;
        fx.fill(0);fy.fill(0);
        for(let i=0;i<N;i++)if(this.spill[i]<level){
            k[i]=Math.sqrt(Math.max(.02,level-z[i]));
            area[i]=DX*DX;
            // Additional idealised tidal storage outside the western cut.
            if(i%W===0 && z[i]<-1.4)area[i]+=540000;
            if(i%W===W-1)q.push(i,dist[i]=0);
        }
        while(q.a.length){
            const {i,v}=q.pop();
            if(v>dist[i])continue;
            order.push(i);
            for(let d of cells){
                const j=i+d;
                if(!adjacent(i,d)||!k[j])continue;
                const next=v+2/(k[i]+k[j]);
                if(next<dist[j])q.push(j,dist[j]=next);
            }
        }
        for(let n=order.length-1;n>=0;n--){
            let i=order[n],sum=0;
            for(let d of cells)if(adjacent(i,d)&&dist[i+d]<dist[i])
                sum+=(dist[i]-dist[i+d])*k[i+d];
            if(!sum){fx[i]-=area[i];continue;}
            for(let d of cells){
                let j=i+d;
                if(!adjacent(i,d)||dist[j]>=dist[i])continue;
                const share=area[i]*(dist[i]-dist[j])*k[j]/sum;
                area[j]+=share;
                const f=Math.abs(d)===1?fx:fy;
                f[i]-=Math.sign(d)*share; f[j]-=Math.sign(d)*share;
            }
        }
        // Smooth cell-centred transport across wet neighbours only.
        for(let f of [fx,fy]){
            let r=grid();
            for(let pass=0;pass<4;pass++){
                for(let i of order){
                    let sum=f[i]*2,count=2;
                    for(let d of cells)if(adjacent(i,d)&&k[i+d]){sum+=f[i+d];count++;}
                    r[i]=sum/count;
                }
                f.set(r);
            }
        }
    }
    update(level,rate,previousHigh){
        // Rebuild the routing field at 10 cm intervals for interactive playback.
        let band=Math.round(level*10)/10;
        if(band!==this.band){this.route(band);this.band=band;}
        this.area=0;this.pools=0;
        for(let i=0;i<N;i++){
            const s=this.spill[i],z=this.bed[i];
            const surface=level>s?level:previousHigh>s?s:Math.min(level,z);
            const h=this.depth[i]=Math.max(0,surface-z);
            const kind=this.wet[i]=h<.005?0:level>s?1:2;
            if(kind)this.area+=DX*DX;
            if(kind===2)this.pools+=DX*DX;
            let scale=kind===1?rate/(2*DX*Math.max(.35,h)):0;
            const x=this.fx[i]*scale,y=this.fy[i]*scale;
            let limit=Math.max(1,Math.sqrt(x*x+y*y)/1.45);
            this.u[i]=x/limit;this.v[i]=y/limit;
        }
    }
    advect(p,seconds){
        // Keep steps under half a cell. A stranded drifter can refloat.
        while(seconds>0&&!p.out){
            const dt=Math.min(6,seconds),i=Math.floor(p.y)*W+Math.floor(p.x);
            if(!this.wet[i])return;
            let x=p.x+dt*this.u[i]/DX,y=p.y+dt*this.v[i]/DX;
            if(x<0||x>=W||y<0||y>=H){p.out=true;return;}
            const col=Math.floor(x),row=Math.floor(y);
            if(!this.wet[row*W+col] || !this.wet[row*W+Math.floor(p.x)] ||
                !this.wet[Math.floor(p.y)*W+col]) return;
            p.x=x;p.y=y;seconds-=dt;
        }
    }
}
