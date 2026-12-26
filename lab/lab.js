'use strict';
const $=id=>document.getElementById(id);
const map=$('map'),chart=$('chart'),profile=$('section');
const raster=document.createElement('canvas');raster.width=W;raster.height=H;
const rc=raster.getContext('2d'),pixels=rc.createImageData(W,H);
const num=(x,p=2)=>x.toFixed(p),metres=x=>num(x)+' m';
const index=(x,y)=>clamp(Math.floor(y),0,H-1)*W+clamp(Math.floor(x),0,W-1);
const utc=t=>new Date(Date.parse(fixture.start)+Math.round(t*60)*60000).toISOString();
const hour=t=>utc(t).slice(11,16);
const knots=(u,v)=>Math.hypot(u,v)*1.943844;
const draft=()=>Number($('draft').value);
let base=terrain(),edits=grid(),west=595000,south=208000,custom=false;
let basin=new Basin(base.map((z,i)=>z+channel(z,i)));
let t=9.5,mode='gauge',playing=false,probe=43*W+190,level,rate,peak;
let tab=0,brush=0,back=[],forward=[],floats=[],serial=0;
let zoom=1,cx=W/2,cy=H/2,scale,ox,oy,mouse=null,drag=null;
const nav=[...document.querySelectorAll('nav button')],sections=[...document.querySelectorAll('section')];
const tools=[...document.querySelectorAll('#tool button')];
const instructions=['Click for soundings · Drag to pan · Wheel to zoom','Click water to release a drifter · Shift-drag to pan','Drag to paint · Shift-drag to pan','Local files only · No automatic saves'];
function hint(msg){$('hint').textContent=msg||instructions[tab];}
function choose(i){
    tab=i;
    sections.forEach((s,k)=>{s.hidden=k!==i;nav[k].classList.toggle('active',k===i);});
    hint();if(tab===2)play(false);draw();
}
nav.forEach((button,i)=>button.onclick=()=>choose(i));
for(let d=0;d<14;d++)$('day').add(new Option((11+d)+' Dec 2026',d));
function extrema(t,dir){
    for(let j=Math.floor(t*12+1e-6)+1;j<LAST*12;j++){
        const v=sea(j/12,mode)*dir;
        if(v>=sea((j-1)/12,mode)*dir&&v>sea((j+1)/12,mode)*dir)return j/12;
    }
    return null;
}
function highSoFar(at){
    let h=sea(at,mode);
    for(let j=0;j<=at*12;j++)h=Math.max(h,sea(j/12,mode));
    return h;
}
function compute(){
    level=sea(t,mode);rate=slope(t,mode);peak=highSoFar(t);
    basin.update(level,rate,peak);
}
function play(on){
    playing=on;$('play').textContent=on?'Ⅱ Pause':'▶︎ Play';
}
function restart(){
    for(let p of floats)Object.assign(p,{x:p.x0,y:p.y0,out:false,path:[[p.x0,p.y0]]});
}
function seek(x){
    play(false);t=clamp(x,0,LAST);restart();compute();draw();
}
function forwardTime(hours){
    const end=Math.min(LAST,t+hours);
    while(t<end){
        const next=floats.length?Math.min(end,t+1/60):end;
        for(let p of floats)if(!p.out){
            basin.advect(p,(next-t)*3600);
            const last=p.path[p.path.length-1];
            if(Math.hypot(last[0]-p.x,last[1]-p.y)>.45){
                p.path.push([p.x,p.y]);if(p.path.length>3000)p.path.shift();
            }
        }
        t=next;compute();
    }
    if(t>=LAST)play(false);
    draw();
}
$('play').onclick=()=>{if(t>=LAST)seek(0);play(!playing);};
document.onkeydown=e=>{
    if($('notes').open||/BUTTON|INPUT|SELECT/.test(e.target.tagName))return;
    if(e.code==='Space'){e.preventDefault();$('play').click();}
};
$('mode').onchange=()=>{mode=$('mode').value;seek(t);};
$('day').onchange=()=>seek(24*Number($('day').value)+t%24);
for(let [id,dir] of [['low',-1],['high',1]])$(id).onclick=()=>{
    const x=extrema(t,dir);
    if(x===null)hint('End of the 14-day record. Choose an earlier day.');else seek(x);
};
$('about').onclick=()=>{play(false);$('notes').showModal();};
$('closeNotes').onclick=()=>$('notes').close();
function ctx(c){
    const w=c.clientWidth,h=c.clientHeight,d=Math.min(2,window.devicePixelRatio||1);
    if(c.width!==Math.round(w*d)||c.height!==Math.round(h*d)){c.width=w*d;c.height=h*d;}
    let g=c.getContext('2d');g.setTransform(d,0,0,d,0,0);g.clearRect(0,0,w,h);
    return g;
}
function line(g,colour,width,points){
    g.strokeStyle=colour;g.lineWidth=width;g.beginPath();
    for(let [x,y] of points)g.lineTo(x,y);g.stroke();
}
function circle(g,x,y,r,fill,stroke){
    g.beginPath();g.arc(x,y,r,0,2*Math.PI);
    if(fill){g.fillStyle=fill;g.fill();}
    if(stroke){g.strokeStyle=stroke;g.lineWidth=1.6;g.stroke();}
}
function tideChart(){
    const g=ctx(chart),w=chart.clientWidth,h=chart.clientHeight;
    const start=24*Math.min(13,Math.floor(t/24));
    const X=x=>38+x*(w-54)/24,Y=z=>h-24-(z+2.8)*(h-34)/6;
    g.font='11px Arial';g.fillStyle='#597274';g.textAlign='right';
    for(let y of [-2,0,2]){
        line(g,y?'#dfe5db':'#bdcec6',1,[[38,Y(y)],[w-16,Y(y)]]);
        g.fillText(y+' m',31,Y(y)+4);
    }
    g.textAlign='center';
    for(let i=0;i<=24;i+=w<480?6:3)g.fillText(('0'+i).slice(-2)+':00',X(i),h-6);
    for(let type of ['ideal','gauge']){
        let pts=Array.from({length:97},(_,j)=>[X(j/4),Y(sea(start+j/4,type))]);
        g.setLineDash(type==='ideal'?[5,3]:[]);
        line(g,type==='gauge'?'#13796f':'#b88135',mode===type?2.3:1.4,pts);
        g.setLineDash([]);
        if(type===mode){
            g.lineTo(X(24),h-21);g.lineTo(38,h-21);g.fillStyle='#328e8016';g.fill();
        }
    }
    const x=X(t-start);
    line(g,'#183841',1.4,[[x,3],[x,h-20]]);circle(g,x,Y(level),4.5,'#153943','white');
}
chart.onpointerdown=e=>{chart.setPointerCapture(e.pointerId);chart.start=24*Math.min(13,Math.floor(t/24));chart.onpointermove(e);};
chart.onpointermove=e=>{
    if(chart.hasPointerCapture(e.pointerId))seek(chart.start+clamp((e.offsetX-38)/(chart.clientWidth-54)*24,0,23.999));
};
const legends=[
    [['#124665','Deep'],['#509fa5','Shallow'],['#92c5b9','Pools'],['#b9a281','Mud'],['#8d9e65','Marsh']],
    [['#1c4660','−5 m'],['#76b8b4','−1 m'],['#dfcb9d','0 m'],['#a6b275','+2 m'],['#495f41','+8 m']],
    [['#204561','0 kn'],['#269e9f','0.5 kn'],['#f8d88b','1 kn'],['#e76441','2+ kn']],
    [['#1b526b','> 0.5 m'],['#e2b352','0–0.5 m'],['#c16b47','Grounded'],['#929481','Dry']]
];
const land=[[-3,130,114,91],[0,176,154,127],[1.2,211,188,146],[1.65,158,169,106],[2.2,117,145,91],[3,157,174,105],[6,113,146,87],[14,80,117,79],[28,61,91,69]];
const water=[[0,135,195,177],[.65,80,159,165],[1.7,42,121,143],[3,22,91,124],[6,13,61,92],[9,14,49,75]];
const elev=[[-6,28,70,96],[-1,118,184,180],[0,223,203,157],[2,166,178,117],[8,73,95,65]];
const speeds=[[0,32,69,97],[.5,38,158,159],[1,248,216,139],[2,231,100,65]];
function paint(i,palette,val,light){
    let n=1;
    while(n<palette.length-1&&val>palette[n][0])n++;
    const a=palette[n-1],b=palette[n],r=clamp((val-a[0])/(b[0]-a[0]),0,1);
    for(let k=0;k<3;k++)pixels.data[4*i+k]=a[k+1]*(1-r)+b[k+1]*r+light;
    pixels.data[4*i+3]=255;
}
const grain=grid().map((_,i)=>{let n=Math.sin(i*73.135)*12345;return n-Math.floor(n)-.5;});
function colour(){
    const {bed:z,depth:h,wet,u,v}=basin,m=$('layer').selectedIndex,d=draft();
    for(let i=0;i<N;i++){
        const slope=((z[i+1]??z[i])-(z[i-1]??z[i])+(z[i+W]??z[i])-(z[i-W]??z[i]));
        const shade=clamp(slope*11,-34,34)+grain[i]*16;
        if(m===1)paint(i,elev,z[i],shade);
        else if(!wet[i]){
            if(m>1)paint(i,land,z[i],shade*.4-24);
            else paint(i,land,z[i],shade);
        }else if(m===2)paint(i,speeds,knots(u[i],v[i]),0);
        else if(m===3)paint(i,[[0,193,107,71],[1,226,179,82],[2,27,82,107]],h[i]<d?0:h[i]<d+.5?1:2,0);
        else if(wet[i]===2)paint(i,water,0,7);
        else paint(i,water,h[i],grain[i]*4+clamp(slope*4,-10,10));
    }
    rc.putImageData(pixels,0,0);
}
function key(){
    $('legend').innerHTML=legends[$('layer').selectedIndex].map(([c,s])=>'<span style="--key:'+c+'">'+s+'</span>').join('');
}
const X=x=>ox+x*scale,Y=y=>oy+y*scale;
function display(){
    const g=ctx(map),w=map.clientWidth,h=map.clientHeight;
    scale=Math.min(w/W,h/H)*zoom;
    const clampView=(x,n,p)=>p>=n?n/2:clamp(x,p/2,n-p/2);
    cx=clampView(cx,W,w/scale);cy=clampView(cy,H,h/scale);
    ox=w/2-cx*scale;oy=h/2-cy*scale;
    g.fillStyle='#203f47';g.fillRect(0,0,w,h);
    g.drawImage(raster,ox,oy,W*scale,H*scale);
    g.save();g.beginPath();g.rect(ox,oy,W*scale,H*scale);g.clip();
    // One-kilometre graticule.
    for(let x=0;x<W;x+=50)line(g,'#ecf7e826',1,[[X(x),0],[X(x),h]]);
    for(let y=0;y<H;y+=50)line(g,'#ecf7e826',1,[[0,Y(y)],[w,Y(y)]]);
    if($('arrows').classList.contains('active')){
        g.lineCap='round';
        for(let x=20;x<w;x+=38)for(let y=21;y<h;y+=36){
            const i=index((x-ox)/scale,(y-oy)/scale);
            const u=basin.u[i],v=basin.v[i],s=knots(u,v);
            if(s<.022)continue;
            g.save();g.translate(x,y);g.rotate(Math.atan2(v,u));
            const l=4+Math.min(9,5*s);
            line(g,'#ecfffbab',1.25,[[-l,0],[l,0],[l-4,-3],[l,0],[l-4,3]]);g.restore();
        }
    }
    g.textAlign='center';g.lineJoin='round';
    if(!custom && zoom<2.8){
        for(let [s,x,y,a,size] of [['Old Hall Marshes',160,13,.13,14],['Tollesbury',31,66,0,16],['Tollesbury Fleet',161,43,.31,15],['Tollesbury Wick',117,109,-.16,16],['Blackwater',222,149,-.45,23],['Dengie',287,177,-.15,15]]){
            g.save();g.translate(X(x),Y(y));g.rotate(a);
            g.font='italic '+Math.max(11,size*Math.min(1.2,w/940))+'px Georgia';
            g.strokeStyle='#16332c9c';g.lineWidth=3;g.strokeText(s,0,0);
            g.fillStyle='#fffcea';g.fillText(s,0,0);g.restore();
        }
    }
    for(let p of floats){
        if($('trails').checked)line(g,'#ffd267',2,p.path.map(([x,y])=>[X(x),Y(y)]));
        if(!p.out){
            circle(g,X(p.x),Y(p.y),10,'#ffbd54','#673613');
            g.font='bold 11px Arial';g.fillStyle='#422714';g.fillText(p.id,X(p.x),Y(p.y)+4);
        }
    }
    const x=X(probe%W+.5),y=Y(Math.floor(probe/W)+.5);
    circle(g,x,y,9,'#143d46aa','#fff');circle(g,x,y,4,'#ffce78');
    if(tab===2&&mouse)circle(g,...mouse,scale*$('radius').value/DX,'#fff2','white');
    g.restore();
    g.font='bold 12px Arial';g.fillStyle='white';g.shadowColor='#173332';g.shadowBlur=3;
    g.fillText('N',w-25,23);g.beginPath();g.moveTo(w-25,28);g.lineTo(w-31,50);g.lineTo(w-25,46);g.lineTo(w-19,50);g.fill();
    const bar=scale<2?1000:scale<6?500:scale<14?200:100;
    g.textAlign='left';g.fillText(bar+' m',18,h-23);
    line(g,'white',2,[[18,h-18],[18,h-13],[18+bar*scale/DX,h-13],[18+bar*scale/DX,h-18]]);
}
function transect(){
    const g=ctx(profile),w=profile.clientWidth,y0=Math.floor(probe/W)*W;
    const y=z=>clamp(45-z*6,7,84);
    g.fillStyle='#f4f2e7';g.fillRect(0,6,w,79);
    for(let i=0;i<W;i++){
        const j=y0+i,b=y(basin.bed[j]);
        g.fillStyle='#4e9caa';g.fillRect(i*w/W,y(basin.bed[j]+basin.depth[j]),w/W+1,b-y(basin.bed[j]+basin.depth[j]));
        g.fillStyle='#a69876';g.fillRect(i*w/W,b,w/W+1,85-b);
    }
    let x=(probe%W+.5)*w/W;
    line(g,'#22414a77',1,[[0,45],[w,45]]);
    line(g,'#89442f',1.5,[[x,5],[x,85]]);
    circle(g,x,y(basin.bed[probe]),3,'#ffcc75','#87482f');
}
function sound(){
    const {wet,depth,bed,u,v,spill}=basin,i=probe,d=draft(),s=knots(u[i],v[i]);
    const bearing=(Math.atan2(u[i],-v[i])*180/Math.PI+360)%360;
    const state=wet[i];
    $('state').className=state?'good':'bad';$('state').textContent=['Exposed','Tidal','Pool'][state];
    $('coord').textContent='E '+(west+(i%W+.5)*DX)+'   ·   N '+(south+(H-.5-Math.floor(i/W))*DX)+' m';
    const values=[['Bed · ODN',metres(bed[i])],['Water depth',metres(depth[i])],['Stream',num(s)+' kn'],['Set · grid',s<.01?'—':String(Math.round(bearing)%360).padStart(3,'0')+'°']];
    $('stats').innerHTML=values.map(([k,v])=>'<div><span class="caps">'+k+'</span><b>'+v+'</b></div>').join('');
    $('clear').textContent=state?metres(depth[i]-d):'Dry ground';
    $('clear').className=depth[i]>=d?'good':'bad';
    $('draftval').textContent=metres(d);$('drop').disabled=!state;
    const threshold=Math.max(spill[i]+.005,bed[i]+d);
    const enough=level>=threshold;
    let next='No change in the next 24 hours.';
    for(let j=1;j<=1440;j++){
        const at=t+j/60;
        if(at>LAST){next='No change before record ends.';break;}
        if((sea(at,mode)>=threshold)!==enough){
            next=(enough?'Window closes':'Window opens')+' at '+hour(at)+(Math.floor(at/24)>Math.floor(t/24)?' tomorrow.':' UTC.');break;
        }
    }
    $('next').textContent='Connected water with enough depth here needs '+metres(threshold)+' ODN. '+next;
    $('area').textContent=num(basin.area/1e6)+' km²';$('pool').textContent=num(basin.pools/1e6,3)+' km²';
    transect();
}
function driftList(){
    const list=$('drifts');
    if(list.childElementCount!==floats.length){
        list.replaceChildren();
        for(let p of floats){
            const row=document.createElement('div'),text=document.createElement('span'),b=document.createElement('button');
            b.className='push';b.textContent='Locate';b.onclick=()=>{probe=index(p.x,p.y);cx=p.x;cy=p.y;draw();};
            row.append(text,b);list.append(row);
        }
    }
    floats.forEach((p,n)=>{
        const status=p.out?'Exited':!basin.wet[index(p.x,p.y)]?'Stranded':'Afloat';
        list.children[n].firstChild.textContent='#'+p.id+' · '+status+' · '+Math.round(Math.hypot(p.x-p.x0,p.y-p.y0)*DX)+' m';
    });
}
function draw(){
    colour();display();tideChart();
    $('clock').textContent=t===LAST?'24:00':hour(t);
    $('day').value=Math.min(13,Math.floor(t/24));
    $('height').textContent=metres(level)+' ODN';
    $('phase').textContent=Math.abs(rate)<.000015?'Turning':rate>0?'Rising':'Falling';
    $('source').textContent=mode==='gauge'?'Dashed: ideal tide':'Teal: Harwich gauge';
    if(tab===0)sound();
    if(tab===1)driftList();
    $('undo').disabled=!back.length;$('redo').disabled=!forward.length;
}
function drop(x,y){
    if(!basin.wet[index(x,y)])return hint('Exposed ground. Choose a wet cell.');
    if(floats.length>=24)return hint('Trial full. Clear the current group first.');
    floats.push({id:++serial,x,y,x0:x,y0:y,out:false,path:[[x,y]]});hint();draw();
}
$('drop').onclick=()=>{choose(1);drop(probe%W+.5,Math.floor(probe/W)+.5);};
$('again').onclick=()=>{restart();draw();};
$('remove').onclick=()=>{floats=[];serial=0;draw();};
$('trails').onchange=display;
$('draft').oninput=draw;$('layer').onchange=()=>{key();draw();};
$('arrows').onclick=()=>{$('arrows').classList.toggle('active');display();};
function magnify(r,x=map.clientWidth/2,y=map.clientHeight/2){
    const next=clamp(zoom*r,1,14);
    cx+=(x-map.clientWidth/2)*(1-zoom/next)/scale;
    cy+=(y-map.clientHeight/2)*(1-zoom/next)/scale;
    zoom=next;display();
}
$('fit').onclick=()=>{zoom=1;display();};
$('minus').onclick=()=>magnify(1/1.4);$('plus').onclick=()=>magnify(1.4);
map.onwheel=e=>{e.preventDefault();magnify(e.deltaY>0?.84:1/.84,e.offsetX,e.offsetY);};
function material(i){
    return base[i]+($('cuts').checked?channel(base[i],i):0);
}
function rebuild(){
    play(false);
    basin.bed=edits.map((v,i)=>v+material(i));basin.rebuild();compute();draw();
}
function historyPoint(){
    back.push(edits.slice());if(back.length>24)back.shift();forward=[];
}
$('cuts').onchange=rebuild;
$('undo').onclick=()=>{if(back.length){forward.push(edits);edits=back.pop();rebuild();}};
$('redo').onclick=()=>{if(forward.length){back.push(edits);edits=forward.pop();rebuild();}};
$('reset').onclick=()=>{historyPoint();edits=grid();rebuild();};
function outputs(){
    $('radval').textContent=$('radius').value+' m';$('amtval').textContent=metres(+$('amount').value);
}
tools.forEach((b,i)=>b.onclick=()=>{
    brush=i;tools.forEach((x,j)=>x.classList.toggle('active',i===j));
    $('amountlabel').hidden=$('amount').hidden=i===3;
    $('amountlabel').firstElementChild.textContent=i===2?'Height ODN':'Change per stroke';
    $('amount').min=i===2?-7:.1;$('amount').max=i===2?12:4;outputs();
});
$('radius').oninput=$('amount').oninput=outputs;
function stamp(x,y){
    let r=$('radius').value/DX,a=+$('amount').value;
    for(let j=Math.max(0,Math.floor(y-r));j<Math.min(H,y+r);j++){
        for(let k=Math.max(0,Math.floor(x-r));k<Math.min(W,x+r);k++){
            let i=j*W+k,f=clamp(2-2*Math.hypot(k+.5-x,j+.5-y)/r,0,1);
            if(f<=drag.strength[i])continue;
            drag.strength[i]=f;
            let start=back.at(-1)[i],z=material(i);
            let target=[start-a,start+a,a-z,0][brush];
            edits[i]=clamp(start+(target-start)*f,-100-z,100-z);
            paint(i,elev,z+edits[i],5);
        }
    }
}
function point(e){return [(e.offsetX-ox)/scale,(e.offsetY-oy)/scale];}
map.onpointerdown=e=>{
    if(drag)return;
    const [x,y]=point(e);
    if(x<0||x>=W||y<0||y>=H)return;
    map.setPointerCapture(e.pointerId);
    const painting=tab===2&&!e.shiftKey;
    drag={x,y,painting,pan:e.shiftKey,sx:e.offsetX,sy:e.offsetY,cx,cy,moved:false};
    if(painting){play(false);historyPoint();drag.strength=grid();map.onpointermove(e);}
};
map.onpointermove=e=>{
    mouse=[e.offsetX,e.offsetY];
    if(!drag){if(tab===2)display();return;}
    const [x,y]=point(e);
    if(drag.painting){
        const n=Math.ceil(Math.hypot(x-drag.x,y-drag.y)*2)||1;
        for(let k=1;k<=n;k++)stamp(drag.x+(x-drag.x)*k/n,drag.y+(y-drag.y)*k/n);
        drag.x=x;drag.y=y;rc.putImageData(pixels,0,0);
    }else{
        const dx=e.offsetX-drag.sx,dy=e.offsetY-drag.sy;
        if(Math.hypot(dx,dy)>3)drag.moved=true;
        if(drag.moved){cx=drag.cx-dx/scale;cy=drag.cy-dy/scale;}
    }
    display();
};
map.onpointerleave=()=>{mouse=null;display();};
map.onpointerup=map.onpointercancel=e=>{
    if(!drag)return;
    let {x,y,moved,painting,pan}=drag;drag=null;
    if(painting)rebuild();
    else if(!moved&&!pan&&e.type==='pointerup'){
        if(tab===1)drop(x,y);
        else{probe=index(x,y);choose(0);}
    }
};
function download(name,bytes){
    const a=document.createElement('a');
    a.download=name;a.href=URL.createObjectURL(new Blob([bytes]));
    a.click();setTimeout(()=>URL.revokeObjectURL(a.href),30000);
}
const attribution='© Environment Agency copyright and/or database right 2022. All rights reserved. This uses Environment Agency tide gauge data from the real-time data API (Beta). OGL v3 https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/';
function scenario(){
    return {version:1,attribution,base:[...base],edits:[...edits],west,south,custom,mode,t,draft:draft(),cuts:$('cuts').checked,probe,floats};
}
$('save').onclick=()=>download('estuary.json',JSON.stringify(scenario()));
$('snapshot').onclick=()=>download('estuary-frame.json',JSON.stringify({
    version:1,attribution,width:W,height:H,cell_m:DX,west,south,mode,utc:utc(t),level_m_odn:level,
    bed:[...basin.bed],depth:[...basin.depth],wet:[...basin.wet],east:[...basin.u],north:[...basin.v].map(v=>-v)
}));
$('csv').onclick=()=>{
    let lines=['utc,harwich_m_odn,ideal_m_odn,driver_m_odn,bed_m_odn,depth_m,keel_margin_m,connected'];
    let start=24*Math.min(13,Math.floor(t/24)),hi=highSoFar(start);
    let z=basin.bed[probe],s=basin.spill[probe];
    for(let j=0;j<=288;j++){
        let at=start+j/12,l=sea(at,mode);hi=Math.max(hi,l);
        let h=Math.max(0,(l>s?l:hi>s?s:z)-z);
        lines.push([utc(at),num(observed(at),3),num(sea(at,'ideal'),3),num(l,3),num(z,3),num(h,3),num(h-draft(),3),l>s?1:0].join(','));
    }
    download('probe.csv',lines.join('\n'));
};
function requireValid(ok,msg='Invalid scenario file'){if(!ok)throw Error(msg);}
function ascii(text){
    const words=text.trim().split(/\s+/),header={};let k=0;
    while(k<words.length&&/^[a-z_]+$/i.test(words[k])){header[words[k].toLowerCase()]=Number(words[k+1]);k+=2;}
    const {ncols:w,nrows:h,xllcorner:west,yllcorner:south,cellsize:size,nodata_value:nodata}=header;
    requireValid(w*size===W*DX&&h*size===H*DX&&Number.isInteger(w/W)&&Number.isInteger(h/H)&&words.length-k===w*h,
        'Expected 6400 × 4000 m extent and a whole number of samples per 20 m cell.');
    const out=new Float64Array(N);
    for(let j=0;j<h;j++)for(let i=0;i<w;i++){
        const a=Number(words[k++]);requireValid(a!==nodata&&Number.isFinite(a),'Missing terrain data');
        out[Math.floor(j*H/h)*W+Math.floor(i*W/w)]+=a;
    }
    return {...scenario(),base:[...out].map(v=>v*N/(w*h)),edits:[...grid()],west,south,custom:true,cuts:false,floats:[]};
}
function restore(s){
    const valid=(x,m)=>Number.isFinite(x)&&x>=0&&x<m;
    requireValid(s.version===1&&Number.isFinite(s.west)&&Number.isFinite(s.south)&&
        [s.base,s.edits].every(a=>Array.isArray(a)&&a.length===N&&a.every(z=>Number.isFinite(z)&&Math.abs(z)<=250))&&
        ['ideal','gauge'].includes(s.mode)&&valid(s.t,LAST+.000001)&&valid(s.probe,N)&&Number.isInteger(s.probe)&&
        Number.isFinite(s.draft)&&s.draft>=.2&&s.draft<=1.6&&typeof s.cuts==='boolean'&&typeof s.custom==='boolean'&&
        Array.isArray(s.floats)&&s.floats.length<=24&&s.floats.every(p=>
            Number.isInteger(p.id)&&valid(p.x,W)&&valid(p.y,H)&&valid(p.x0,W)&&valid(p.y0,H)&&
            Array.isArray(p.path)&&p.path.length&&p.path.length<=3000&&p.path.every(pt=>valid(pt[0],W)&&valid(pt[1],H))));
    ({west,south,custom,mode,t,probe,floats}=s);
    base=Float32Array.from(s.base);edits=Float32Array.from(s.edits);
    serial=Math.max(0,...floats.map(p=>p.id));back=[];forward=[];zoom=1;
    $('cuts').checked=s.cuts;$('draft').value=s.draft;$('mode').value=mode;
    $('location').textContent=custom?'Imported terrain':'Tollesbury Fleet';
    $('drifts').replaceChildren();rebuild();choose(0);hint('Scenario loaded.');
}
$('original').onclick=()=>{
    if(confirm('Replace this terrain, edits and drifters with the original map?'))
        restore({...scenario(),base:[...terrain()],edits:[...grid()],west:595000,south:208000,custom:false,cuts:true,floats:[]});
};
for(let id of ['load','import'])$(id).onclick=()=>{
    play(false);$('file').accept=id==='load'?'.json':'.asc';$('file').value='';$('file').click();
};
$('file').onchange=async()=>{
    const f=$('file').files[0];if(!f)return;
    try{
        const text=await f.text();
        let data=f.name.toLowerCase().endsWith('.asc')?ascii(text):JSON.parse(text);
        if(confirm('Replace the current scenario with '+f.name+'?'))restore(data);
    }catch(e){hint('Could not load file. '+e.message);}
};
outputs();key();hint();compute();draw();
window.onresize=draw;
let last=performance.now();
function frame(now){
    if(now-last>=55){
        if(playing)forwardTime(Math.min(250,now-last)*parseInt($('speed').value)/3600000);
        last=now;
    }
    requestAnimationFrame(frame);
}
requestAnimationFrame(frame);
