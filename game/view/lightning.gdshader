shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float pulse;
uniform float reach;
uniform float mist;

void vertex(){
    // Preserve angular size beyond the terrain draw distance. UV2 stores
    // width and brightness. NORMAL is the local tangent of the channel.
    vec3 ray=VERTEX-CAMERA_POSITION_WORLD;
    float d=max(1.,length(ray));
    vec3 across=cross(ray/d,NORMAL);
    float span=UV2.x*max(1.45,d*.00138);
    ray+=across/max(.01,length(across))*span*UV.x;
    VERTEX=CAMERA_POSITION_WORLD+ray*min(1.,reach/d);
}

void fragment(){
    float x=abs(UV.x);
    float core=1.-smoothstep(.045,.18,x);
    float fringe=pow(max(0.,1.-x),3.);
    float haze=exp(-mist*.00013);
    ALBEDO=vec3(.56,.74,1.)*fringe*.62+vec3(.91,.96,1.)*core*2.85;
    ALPHA=pulse*UV2.y*haze*(1.-smoothstep(.65,1.,UV.y));
}
