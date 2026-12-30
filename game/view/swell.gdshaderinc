uniform sampler2D wake_field : filter_linear, repeat_disable;
uniform float clock;
// xy = wave vector, z = amplitude, w = phase at sea_origin.
// The same modes lift the mesh, buoys, birds and floating hats.
uniform int sea_count;
uniform vec4 sea_modes[48];
uniform vec2 sea_origin;

#ifdef SURFACE_FOAM
uniform vec2 crest_lag[48];
#endif

vec3 wind_sea(vec2 p,float spacing,out vec3 compression){
    compression=vec3(0.);
    vec3 result=vec3(0.);
    for(int i=0;i<48;i++){
        if(i>=sea_count) break;
        vec4 mode=sea_modes[i];
        float phase=dot(mode.xy,p-sea_origin)+mode.w;
        // Remove unresolved modes before the far mesh aliases them.
        float k=length(mode.xy);
        float a=mode.z*(1.-smoothstep(1.7,3.14,k*spacing));
        vec2 wave=vec2(sin(phase),cos(phase));
        result+=a*vec3(wave.x,mode.xy*wave.y);
#ifdef SURFACE_FOAM
        // Sample horizontal compression now and 0.2 and 0.4 seconds
        // earlier, carrying the same dispersion and stream as the crest.
        vec2 lag=crest_lag[i];
        float prior=dot(wave,lag);
        float older=2.*lag.x*prior-wave.x;
        compression+=vec3(wave.x,prior,older)*k*a;
#endif
    }
    return result;
}
uniform vec2 wake_origin;
uniform float wake_span = 128.;

vec2 wake_uv(vec2 p){
    return (p-wake_origin)/wake_span;
}
float mask_field(vec2 uv){
    vec2 d = abs(uv-.5);
    return 1.-smoothstep(.43,.49,max(d.x,d.y));
}

float wake_height(vec2 p){
    vec2 uv = wake_uv(p);
    vec3 field = textureLod(wake_field,uv,0.).rgb * mask_field(uv);
    return field.r*.126 + field.b*.016*sin(p.x*6.+clock*5.);
}
float wave_at(vec2 p){
    vec3 unused;
    return wind_sea(p,0.,unused).x+wake_height(p);
}
