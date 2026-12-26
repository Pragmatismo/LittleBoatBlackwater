shader_type spatial;
render_mode cull_disabled;
uniform float waterline;
uniform float clock;
uniform bool plant;
varying float elevation;
varying vec3 tint;

void vertex(){
    vec3 centre = MODEL_MATRIX[3].xyz;
    if(plant){
        float wind = sin(dot(centre.xz,vec2(.62,.39))-clock*1.7);
        VERTEX.x += .064*wind*max(0.,VERTEX.y)*max(0.,VERTEX.y);
    }
    elevation = (MODEL_MATRIX*vec4(VERTEX,1.)).y;
    tint = COLOR.rgb;
}
void fragment(){
    if(CAMERA_POSITION_WORLD.y < waterline && elevation < waterline) discard;
    float dry = smoothstep(-.05,.21,elevation-waterline);
    // Keep the same soft light on both sides of a blade.
    if(!FRONT_FACING) NORMAL = -NORMAL;
    ALBEDO = tint*(.79+.21*dry);
    ROUGHNESS = plant ? .97 : mix(.32,.83,dry);
    SPECULAR = plant ? .04 : .23;
}
