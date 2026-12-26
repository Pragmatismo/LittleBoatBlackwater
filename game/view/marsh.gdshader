shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float level;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
    if(CAMERA_POSITION_WORLD.y < level && world.y < level) discard;
    vec2 p=world.xz;
    float a=texture(grain,p*.015).r;
    float b=texture(grain,p*.26).r;
    float c=texture(grain,p*.0016).r;
    float h=world.y+(.3*a+.13*b-.215);
    vec3 earth=mix(vec3(.115,.092,.068),vec3(.34,.237,.136),a+.25*b);
    vec3 marsh=mix(vec3(.092,.143,.047),vec3(.53,.45,.122),clamp(c*1.6+a*.7-.66,0.,1.));
    vec3 col=mix(earth,marsh,smoothstep(.6,1.65,h+.54*(a-.5)));
    float dry=smoothstep(.02,.34,h-level);
    ALBEDO=col*(.59+.41*dry)*(.81+.39*b);
    ROUGHNESS=mix(.21,.96,dry);
}
