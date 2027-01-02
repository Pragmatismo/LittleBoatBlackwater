shader_type spatial;
render_mode cull_disabled;
uniform float waterline;
varying float height;
varying vec3 local;
varying float age;
float salt(vec2 p){
    vec3 v=fract(p.xyx*vec3(.1031,.11369,.13787));
    v+=dot(v,v.yzx+19.19);
    return fract((v.x+v.y)*v.z);
}
float mottling(vec2 p){
    vec2 a=floor(p);
    vec2 f=smoothstep(vec2(0.),vec2(1.),fract(p));
    return mix(mix(salt(a),salt(a+vec2(1.,0.)),f.x),mix(salt(a+vec2(0.,1.)),salt(a+vec2(1.)),f.x),f.y);
}
void vertex(){
    height=(MODEL_MATRIX*vec4(VERTEX,1.)).y;
    local=VERTEX;
    age=salt(floor(MODEL_MATRIX[3].xz*2.));
}
void fragment(){
    if(CAMERA_POSITION_WORLD.y<waterline && height<waterline) discard;
    if(!FRONT_FACING) NORMAL=-NORMAL;
    vec2 uv=local.xz+local.y*vec2(.2,1.4)+age*31.;
    float grain=mottling(uv*vec2(23.,6.));
    float stain=smoothstep(.52,.84,mottling(uv*2.3)*.65+grain*.35);
    float patina=age*(.17+stain*.65)*(1.-smoothstep(.8,2.,local.y));
    ALBEDO=COLOR.rgb*mix(vec3(1.),vec3(.51,.44,.29),patina);
    ROUGHNESS=.62+.34*patina;
}
