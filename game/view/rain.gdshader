shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 travel;
uniform vec3 fall;
uniform mat4 to_hull;
uniform float light;
uniform float rain;
uniform float tide;
varying float opacity;
varying vec3 point;

vec3 seed(float id){
    vec3 p=fract((id+11.)*vec3(.1031,.11369,.13787));
    p+=dot(p,p.yzx+19.19);
    return fract((p.xxy+p.yzz)*p.zyx);
}

void vertex(){
    // A tiled volume of world-space trajectories. Moving the camera only
    // recycles distant drops. No rotating curtain when the player looks round.
    vec3 rnd=seed(float(INSTANCE_ID));
    vec3 span=vec3(32.,16.,32.);
    vec3 rel=mod(rnd*span+travel-CAMERA_POSITION_WORLD+.5*span,span)-.5*span;
    vec3 centre=CAMERA_POSITION_WORLD+rel;
    vec3 side=cross(normalize(rel+vec3(0.,.001,0.)),fall);
    float dist=length(rel);
    float fade=smoothstep(.65,2.6,dist)*(1.-smoothstep(11.,15.9,dist));
    fade*=1.-smoothstep(5.,7.98,abs(rel.y));
    float width=.003+.00145*dist;
    float exposure=mix(.008,.022,rnd.z);
    point=centre+side/max(length(side),.1)*VERTEX.x*width+fall*VERTEX.y*exposure;
    opacity=fade*(.10+.29*rnd.x)*(.55+.45*rain);
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(point,1.);
}

void fragment(){
    vec3 local=(to_hull*vec4(point,1.)).xyz;
    if(abs(local.x)<1.05 && local.z> -2.39 && local.z<.58 && local.y<1.58) discard;
    float taper=1.-smoothstep(.06,.5,abs(UV.x-.5));
    float streak=smoothstep(.0,.3,UV.y)*(1.-smoothstep(.55,1.,UV.y));
    ALBEDO=mix(vec3(.21,.29,.38),vec3(.84,.905,.95),light);
    ALPHA=opacity*taper*streak*smoothstep(-.06,.12,point.y-tide);
}
