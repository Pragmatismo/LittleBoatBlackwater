shader_type spatial;
#include "res://view/swell.gdshaderinc"
uniform vec4 paint : source_color;
uniform float waterline;
varying float elevation;
void vertex(){
    vec2 p = MODEL_MATRIX[3].xz;
    float wave = wave_at(p);
    vec2 front = vec2(.26,.0);
    vec2 lean = vec2(wave-wave_at(p+front),wave-wave_at(p+front.yx))/.26;
    vec3 pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    pos.xz += lean*(pos.y-waterline)*.74;
    pos.y += wave;
    elevation = pos.y;
    VERTEX = (inverse(MODEL_MATRIX)*vec4(pos,1.)).xyz;
}
void fragment(){
    if(CAMERA_POSITION_WORLD.y < waterline && elevation < waterline) discard;
    ALBEDO = paint.rgb;
    ROUGHNESS = .58;
}
