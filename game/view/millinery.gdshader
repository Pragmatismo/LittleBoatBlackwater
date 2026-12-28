shader_type spatial;
render_mode cull_disabled;
#include "res://view/swell.gdshaderinc"
void vertex() {
    // Follow exactly the swell and wake beneath this part of the brim.
    vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    VERTEX.y += wave_at(p.xz);
}
void fragment() {
    if (!FRONT_FACING) NORMAL = -NORMAL;
    ALBEDO = COLOR.rgb;
    EMISSION = COLOR.rgb*.22;
    ROUGHNESS = .74;
}
