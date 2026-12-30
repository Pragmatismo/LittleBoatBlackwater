// Surface detail uses metres and true deck wind. Keep it independent of
// camera orientation and boat heading, just like the main wind sea.
uniform vec2 breeze;
uniform vec2 wind_drift;
uniform float rain;
uniform float significant;

vec3 drop_seed(vec2 cell){
    vec3 h=fract(cell.xyx*vec3(.1031,.1030,.0973));
    h+=dot(h,h.yzx+33.33);
    return fract((h.xxy+h.yzz)*h.zyx);
}

// Slopes in xy and the fleck of light at impact in z. Each drop spends
// its life inside the cell, and a second offset layer hides the lattice.
vec3 impact(vec2 p,float seconds,float intensity){
    vec2 cell=floor(p);
    vec3 seed=drop_seed(cell);
    float t=seconds+seed.z;
    float age=fract(t);
    vec3 random=drop_seed(cell+vec2(71.,37.)*mod(floor(t),97.));
    vec2 delta=fract(p)-.5-(random.xy-.5)*.38;
    float r=length(delta);
    float d=r-.012-.264*age;
    float life=1.-smoothstep(.23,.96,age);
    life*=smoothstep(random.z-.055,random.z+.055,intensity);
    float wave=sin(d*100.)*exp(-440.*d*d);
    float bead=(1.-smoothstep(.0,.077,r))*(1.-smoothstep(.0,.25,age));
    return vec3(delta/max(.003,r)*wave,bead+.13*max(wave,0.))*life;
}
