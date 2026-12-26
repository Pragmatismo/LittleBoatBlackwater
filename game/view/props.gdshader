shader_type spatial;
uniform vec4 paint : source_color;
uniform float waterline;
varying float elevation;
void vertex(){
    elevation = (MODEL_MATRIX * vec4(VERTEX,1.)).y;
}
void fragment(){
    if(CAMERA_POSITION_WORLD.y < waterline && elevation < waterline) discard;
    ALBEDO = paint.rgb;
    ROUGHNESS = .90;
}
