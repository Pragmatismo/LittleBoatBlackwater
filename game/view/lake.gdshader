shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float clock;
uniform vec3 moon_dir;
uniform float moon_power;
uniform float daylight = 1.;
varying vec3 world;
void vertex(){
    world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment(){
    vec3 eye = normalize(CAMERA_POSITION_WORLD-world);
    float g = texture(grain,world.xz*vec2(.071,.024)+clock*.007).r;
    float b = texture(grain,world.xz*vec2(.045,.126)-clock*.011).r;
    float f = pow(1.-abs(eye.y),2.);
    vec3 water = mix(vec3(.20,.406,.431),vec3(.62,.745,.75),f);
    ALBEDO = (water + (b+g-1.)*.16 + smoothstep(1.34,1.63,b+g)*vec3(.27,.33,.28))*mix(vec3(.14,.21,.34),vec3(1.),daylight);
    vec3 n = normalize(vec3(.25*(b-.5),1.,.25*(g-.5)));
    float silver = pow(max(0.,dot(reflect(-eye,n),moon_dir)),560.);
    ALBEDO += moon_power*vec3(.72,.85,1.)*(.055+.84*silver);
}
