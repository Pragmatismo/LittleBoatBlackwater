shader_type canvas_item;
render_mode unshaded, blend_add;
void fragment(){
    vec2 v = UV*2.0-1.0;
    float bell = max(0.0,1.0-dot(v,v));
    COLOR = vec4(COLOR.rgb*bell*bell*bell,1.0);
}
