// Keep the foot of a shower in the same direction on sky, river and banks.
uniform sampler2D filaments : filter_linear_mipmap, repeat_enable;
uniform sampler2D weather_map : filter_linear, repeat_disable;
uniform vec2 low_shift;
uniform vec2 station;
uniform float map_scale;

vec4 weather_at(vec2 km, float row) {
    vec2 uv=clamp(.5+(station+km)*map_scale,vec2(.025),vec2(.975));
    return textureLod(weather_map,vec2(uv.x,uv.y*.5+row),0.);
}

float fibre(vec2 uv) {
    return textureLod(filaments,uv,0.).r;
}

// A shower can be visible several reaches away while the deck stays dry.
// Sample below the base along the sight line. Slanted threads soften its foot.
vec3 rain_curtains(vec3 sky,vec3 ray,float day,float glow) {
    float sheet=0.;
    float mist=0.;
    for(int i=0;i<9;i++){
        float t=1.+float(i)*2.;
        vec3 p=ray*t;
        vec4 wet=weather_at(p.xz,.5);
        float below=1.-smoothstep(.22,1.06,p.y);
        vec2 q=(p.xz+low_shift+vec2(.44,.08)*p.y)/12.;
        float streak=.5;
        if(wet.x>.015) streak=fibre(q*8.)*.56+fibre(q*16.)*.44;
        sheet+=below*wet.x*wet.x*(.4+streak)*exp(-t*.055);
        mist+=wet.y*(1.-smoothstep(.05,.43,p.y));
    }
    vec3 ink=mix(vec3(.06,.08,.126),vec3(.325,.393,.473),day)+glow*vec3(.18,.075,.034);
    vec3 fog=mix(vec3(.096,.142,.21),vec3(.755,.805,.825),day);
    float horizon=1.-smoothstep(.22,.32,ray.y);
    sky=mix(sky,ink,horizon*(1.-exp(-sheet*2.45)));
    return mix(sky,fog,horizon*(1.-exp(-mist*.8)));
}
