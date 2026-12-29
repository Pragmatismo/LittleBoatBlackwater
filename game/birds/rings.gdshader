shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
#include "res://view/swell.gdshaderinc"
varying float strength;
void vertex(){
    vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    VERTEX.y += wave_at(p.xz)+.017;
    strength = INSTANCE_CUSTOM.r;
}
void fragment(){
    float r = length(UV-.5)*2.;
    float ring = min(abs(r-.87),abs(r-.64)*1.5);
    ALBEDO = vec3(.89,.93,.86);
    ALPHA = strength*(1.-smoothstep(.01,.064,ring));
}
