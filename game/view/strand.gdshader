shader_type spatial;
render_mode cull_disabled;
uniform float waterline;
uniform float clock;
uniform vec2 breeze;
uniform bool plant;
uniform int species = 0;
uniform vec4 growth;
uniform vec3 leaf : source_color;
uniform vec3 petal : source_color;
uniform float blush;
uniform float verge = 1.;
varying float visible_part;
varying float elevation;
varying vec3 tint;

void vertex(){
    vec3 centre = MODEL_MATRIX[3].xyz;
    tint = COLOR.rgb;
    visible_part = 1.;
    if(species>0){
        float variation = fract(sin(dot(centre.xz,vec2(.73,1.37)))*719.);
        float green = growth.x;
        float straw = growth.w;
        float mass = max(green,straw*.83);
        float scale = mix(.19,1.,mass);
        if(species==4) scale = .83+.17*green;
        if(species==1) scale *= .55+.45*green;
        float rate = mass;
        vec3 ink = mix(vec3(.33,.219,.095),leaf,green/max(.001,green+straw*.55));
        if(species==1) ink = mix(ink,vec3(.40,.044,.024),blush*(.35+.65*variation));
        if(UV.x>.5){
            rate = growth.y;
            ink = petal;
            if(UV.x>1.5 && UV.x<2.5){
                rate = growth.z*(1.-growth.y);
                ink = species==6 ? vec3(.71,.66,.51) : vec3(.43,.32,.17);
            }
            if(UV.x>2.5) ink = vec3(.94,.52,.06);
        }
        visible_part = smoothstep(variation*.67,variation*.67+.15,rate);
        if(UV.x<.5 && species!=1) visible_part = max(.38,visible_part);
        VERTEX.y *= scale;
        // Scale the whole stem together. Shrinking a flower separately
        // would pull it off the stem and leave it suspended in the air.
        float stem = smoothstep(variation*.67,variation*.67+.15,mass);
        if(species!=1) stem = max(.38,stem);
        VERTEX *= stem;
        if(UV.x>.5 && visible_part<.5) VERTEX = vec3(0.);
        tint *= ink;
    }
    if(plant && species==0){
        tint = mix(vec3(.285,.219,.114)*(.6+tint.g),tint,verge);
        VERTEX.y *= .58+.42*verge;
    }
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
}
void fragment(){
    if(CAMERA_POSITION_WORLD.y < waterline && elevation < waterline) discard;
    if(visible_part<.01) discard;
    float dry = smoothstep(-.05,.21,elevation-waterline);
    // Keep the same soft light on both sides of a blade.
    if(!FRONT_FACING) NORMAL = -NORMAL;
    ALBEDO = tint*(.79+.21*dry);
    ROUGHNESS = plant ? mix(.34,.96,dry) : mix(.32,.83,dry);
    SPECULAR = plant ? mix(.24,.04,dry) : .23;
}
