shader_type spatial;
render_mode cull_disabled;
#include "res://view/swell.gdshaderinc"

void vertex(){
    vec2 centre = MODEL_MATRIX[3].xz;
    if (INSTANCE_CUSTOM.r > .001) {
        // All joints use the same point on the swell, including wake wash.
        vec2 sample_at = centre + INSTANCE_CUSTOM.gb;
        VERTEX += inverse(mat3(MODEL_MATRIX))*vec3(0.,wave_at(sample_at)*INSTANCE_CUSTOM.r,0.);
    }
}
void fragment(){
    if(!FRONT_FACING) NORMAL = -NORMAL;
    ALBEDO = COLOR.rgb;
    ROUGHNESS = .84;
    SPECULAR = .19;
}
