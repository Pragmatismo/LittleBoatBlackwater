shader_type spatial;
render_mode cull_disabled;
uniform float waterline;
varying float height;
void vertex(){
    height = (MODEL_MATRIX*vec4(VERTEX,1.)).y;
}
void fragment(){
    if(CAMERA_POSITION_WORLD.y<waterline && height<waterline) discard;
    if(!FRONT_FACING) NORMAL = -NORMAL;
    ALBEDO = COLOR.rgb;
    ROUGHNESS = .84;
}
