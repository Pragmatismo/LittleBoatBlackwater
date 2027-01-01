shader_type spatial;
render_mode cull_disabled;
uniform float beat_clock;
uniform bool wader;
varying vec3 dorsal;

void vertex() {
    vec3 volume = INSTANCE_CUSTOM.xyz;
    float phase = UV2.y + INSTANCE_CUSTOM.w;
    float flying = smoothstep(0.0, 0.8, volume.y);
    float stroke = sin(phase + beat_clock * TAU * ((wader ? 7.0 : 8.0) + floor(UV2.y*2.)/12.));
    float wing = smoothstep(.036,.115,abs(VERTEX.z));
    float angle = wing * (.14 + stroke*.76);
    float blade = VERTEX.z;
    VERTEX.z *= mix(.13,cos(angle),flying);
    VERTEX.y += abs(blade)*sin(angle)*flying;
    VERTEX.x -= (1.-flying)*wing*.054;
    // Keep the anatomical top independent of the winding of each wing.
    dorsal = mat3(MODELVIEW_MATRIX)*vec3(0.,cos(angle),-sign(blade)*sin(angle));
    // Keep a thin silhouette when an unassisted eye sees subpixel wings.
    // The projection term takes the extra size away when the glass zooms in.
    float range_m = distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
    VERTEX *= 1.+1.35*smoothstep(125.,620.,range_m/PROJECTION_MATRIX[1][1]);
    VERTEX += vec3(UV.x,UV2.x,UV.y)*volume;
}

void fragment() {
    // Banking exposes pale knot bellies. Starlings stay dark through a turn.
    NORMAL = normalize(dorsal);
    bool above = dot(VIEW,NORMAL)>0.;
    vec3 upper = wader ? vec3(.29,.30,.31) : vec3(.043,.056,.060);
    vec3 lower = wader ? vec3(.91,.89,.81) : vec3(.073,.064,.083);
    ALBEDO = above ? upper : lower;
    if (!above) NORMAL = -NORMAL;
    ROUGHNESS = .94;
    SPECULAR = .06;
}
