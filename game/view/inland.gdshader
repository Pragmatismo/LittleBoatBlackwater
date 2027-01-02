shader_type spatial;
render_mode cull_disabled;
uniform float waterline;
uniform float clock;
uniform vec2 breeze;
uniform vec4 growth;
uniform vec3 summer : source_color;
uniform vec3 autumn : source_color;
uniform vec3 fruit : source_color;
uniform vec3 bloom : source_color;
uniform float fall;
uniform float flush;
uniform bool woody;
uniform bool reed;
varying float elevation;
varying vec3 tint;

void vertex(){
    vec3 root = MODEL_MATRIX[3].xyz;
    float id = fract(dot(root.xz,vec2(.137,.713)));
    float phase = fract(UV.y+.43*id);
    float green = growth.x;
    float leaf = smoothstep(phase*.72,phase*.72+.28,green);
    float rust = smoothstep(.0,.65,fall+.35*(id-.5)*fall);
    vec3 fresh = mix(summer,vec3(.32,.455,.087),flush*.52);
    vec3 paint = mix(fresh,autumn,rust*(.6+.4*phase));
    float size = 1.;
    if(woody){
        // UV2 and alpha hold a branch tip. Fold individual sprays onto
        // their own twigs during leaf fall. Wood never changes length.
        vec3 pivot = vec3(UV2.x,COLOR.a,UV2.y);
        if(UV.x<.5) paint = vec3(.094,.064,.042);
        else if(UV.x<1.5) size = leaf;
        else if(UV.x<2.5){
            size = smoothstep(phase*.7,phase*.7+.28,growth.y);
            paint = bloom;
        }else{
            size = smoothstep(phase*.7,phase*.7+.28,growth.z);
            paint = fruit;
        }
        VERTEX = mix(pivot,VERTEX,size);
    }else{
        float straw = growth.w;
        float mass = max(green,straw*.84);
        float stem = mix(.14,1.,mass);
        if(reed) stem = max(stem,straw);
        paint = mix(vec3(.41,.29,.132),summer,green/(.02+green+straw*.88));
        if(UV.x>1.5){
            float flower = smoothstep(phase*.68,phase*.68+.32,growth.y);
            float seed = smoothstep(phase*.68,phase*.68+.32,growth.z);
            paint = mix(fruit,bloom,flower);
            if(max(flower,seed)<.08) VERTEX = vec3(0.);
        }
        VERTEX.y *= stem;
    }
    vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float speed = length(breeze);
    vec2 wind = breeze/max(speed,.1);
    float wave = sin(dot(p.xz,wind)*.49-clock*2.1);
    float fine = sin(dot(p.xz,vec2(1.12,-1.76))-clock*3.7);
    float flex = max(0.,VERTEX.y);
    vec2 bend = wind*min(speed*.034,.48)*(.67+.31*wave+.17*fine);
    bend *= flex*flex*length(MODEL_MATRIX[1].xyz)*(woody ? .074 : 1.);
    vec2 bx = MODEL_MATRIX[0].xz;
    vec2 bz = MODEL_MATRIX[2].xz;
    VERTEX.xz += vec2(dot(bx,bend)/max(.001,dot(bx,bx)),dot(bz,bend)/max(.001,dot(bz,bz)));
    elevation = p.y;
    tint = paint*COLOR.rgb*(.85+.27*id);
}
void fragment(){
    if(CAMERA_POSITION_WORLD.y<waterline && elevation<waterline) discard;
    if(!FRONT_FACING) NORMAL = -NORMAL;
    ALBEDO = tint;
    ROUGHNESS = .91;
}
