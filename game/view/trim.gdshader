shader_type spatial;
render_mode cull_disabled;
varying vec3 local;
varying flat int surface;
void vertex(){
    local = VERTEX;
    surface = int(round(COLOR.a*8.));
}
float grain(vec3 p){
    vec3 a = fract(p*.1031);
    a += dot(a,a.yxz+33.33);
    return fract((a.x+a.y)*a.z)-.5;
}
void fragment(){
    if (!FRONT_FACING) NORMAL = -NORMAL;
    vec3 tint = COLOR.rgb;
    float fade = 1.-smoothstep(.001,.009,length(fwidth(local)));
    float fleck = grain(floor(local*690.))*fade;
    ROUGHNESS = .39;
    SPECULAR = .28;
    if (surface==1) {
        METALLIC = .48;
        ROUGHNESS = .32;
        tint *= 1.+.16*fleck;
    } else if (surface==2) {
        ROUGHNESS = .68+.16*fleck;
        tint *= 1.+.21*fleck;
    } else if (surface==3) {
        float stripes = local.x*365.+sin(local.z*6.+local.x*44.)*2.+local.y*263.;
        tint *= 1.+.054*sin(stripes)+.03*sin(stripes*.41)+.084*fleck;
        ROUGHNESS = .53;
    } else if (surface==4) {
        EMISSION = tint*.94;
    } else if (surface==5) {
        tint *= 1.+.14*fleck;
        ROUGHNESS = .64;
    }
    ALBEDO = tint;
}
