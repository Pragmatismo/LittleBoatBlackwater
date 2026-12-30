shader_type spatial;
render_mode cull_disabled;
uniform float waterline;
uniform float clock;
uniform vec2 breeze;
uniform bool plant;
varying float elevation;
varying vec3 tint;

void vertex(){
    vec3 centre = MODEL_MATRIX[3].xyz;
    if(plant){
        // Use the nearby air, never the apparent wind of a moving camera.
        // Tufts have random yaw and scale. Project a world bend onto their axes.
        float speed = length(breeze);
        vec2 axis = breeze / max(speed, .1);
        float ripple = sin(dot(centre.xz, axis)*.74-clock*2.3);
        float flutter = sin(dot(centre.xz, vec2(1.7,-2.6))-clock*4.1);
        float flex = max(0., VERTEX.y);
        vec2 bend = axis * min(.36, speed*.038) * (.79+.3*ripple+.16*flutter);
        vec2 bx = MODEL_MATRIX[0].xz;
        vec2 bz = MODEL_MATRIX[2].xz;
        VERTEX.xz += flex*flex*length(MODEL_MATRIX[1].xyz) *
            vec2(dot(bend,bx)/max(.001,dot(bx,bx)), dot(bend,bz)/max(.001,dot(bz,bz)));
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
