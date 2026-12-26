uniform sampler2D wake_field : filter_linear, repeat_disable;
uniform float clock;
uniform vec2 wake_origin;
uniform float wake_span = 128.;

vec2 wake_uv(vec2 p){
    return (p-wake_origin)/wake_span;
}
float mask_field(vec2 uv){
    vec2 d = abs(uv-.5);
    return 1.-smoothstep(.43,.49,max(d.x,d.y));
}

float wave_at(vec2 p){
    vec2 uv = wake_uv(p);
    vec3 field = textureLod(wake_field,uv,0.).rgb * mask_field(uv);
    float swell = sin(dot(p,vec2(.78,.36))+clock*1.48)*.028
                + sin(dot(p,vec2(-.51,1.6))+clock*2.03)*.016
                + sin(dot(p,vec2(1.66,-1.1))+clock*2.47)*.009;
    return swell + field.r*.126 + field.b*.016*sin(p.x*6.+clock*5.);
}
