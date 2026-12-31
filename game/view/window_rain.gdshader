shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// Coordinates on the actual raked windscreen and side panes, in metres.
uniform float rain;
uniform vec2 salt;
uniform vec2 wash;
varying float across;
uniform float light;
uniform float clock;
uniform vec3 apparent;
varying vec2 pane;
varying float rain_on_pane;

vec3 beads(vec2 p,float time,float sliding,float wetness){
    vec2 cell=floor(p);
    vec3 h=fract(cell.xyx*vec3(.1031,.1030,.0973));
    h+=dot(h,h.yzx+33.33);
    vec3 seed=fract((h.xxy+h.yzz)*h.zyx);
    float age=fract(time*(.52+.7*seed.x)+seed.z);
    float life=smoothstep(0.,.08,age)*(1.-smoothstep(.72,1.,age));
    life*=smoothstep(seed.y-.05,seed.y+.05,wetness);
    // Larger beads cling for a moment, then run down leaving a fine track.
    float travel=sliding*smoothstep(.23,.91,age);
    vec2 offset=fract(p)-.5;
    offset.x-=(seed.x-.5)*.68;
    offset.y-=mix((seed.z-.5)*.61,.36-.72*travel,sliding);
    float tail=(1.-smoothstep(.008,.029,abs(offset.x)))*smoothstep(.01,.08,offset.y)
        *(1.-smoothstep(.08,.29,offset.y))*travel;
    vec2 q=offset*vec2(1.,1.-.48*sliding)/(.057+.063*seed.z);
    float body=1.-smoothstep(.65,1.,length(q));
    float shine=1.-smoothstep(.07,.47,length(q+vec2(.22,.33)));
    return vec3(body,shine+.27*tail,tail)*life;
}

void vertex(){
    bool front=abs(NORMAL.y)>.45;
    pane=front ? vec2(VERTEX.x,VERTEX.y*1.82) : vec2(VERTEX.z,VERTEX.y);
    vec3 outside=front ? vec3(0.,.835,-.55) : vec3(sign(VERTEX.x),.16,0.);
    float exposure=clamp(-dot(outside,apparent)/9.,0.,1.);
    across=VERTEX.x;
    rain_on_pane=rain*(.29+.71*exposure);
}

void fragment(){
    // The two front panes share vertices on the centreline.
    float side=step(0.,across);
    float sheet=mix(wash.x,wash.y,side);
    float wetness=min(1.,rain_on_pane+mix(salt.x,salt.y,side));
    float footprint=length(fwidth(pane));
    vec3 small=beads(pane*41.,clock*.48,0.,wetness);
    vec3 large=beads(pane*vec2(25.,6.)+11.77,clock*.35,1.,wetness);
    vec3 film=small*(1.-smoothstep(.001,.005,footprint))+large;
    // A brief broken sheet drains into the slower moving beads.
    float run=pane.x*72.+sin(pane.y*17.+clock*2.);
    float thread=pow(.5+.5*sin(run+2.*sin(.41*run)),5.);
    float veil=sheet*smoothstep(.1,.83,sheet+.24*sin(pane.y*11.+clock*8.+sin(run*.35)));
    film.y+=veil*(.32+.67*thread);
    film.z+=veil;
    ALBEDO=mix(vec3(.035,.079,.098),vec3(.72,.88,1.)*(.23+.77*light),clamp(film.y*1.8,0.,1.));
    ALPHA=clamp(.25*film.x+.49*film.y+.06*film.z,0.,.69)*(1.-smoothstep(.004,.013,footprint));
}
