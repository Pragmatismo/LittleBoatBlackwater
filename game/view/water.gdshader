shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D height_grid : filter_linear, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float clock;
uniform vec2 drift;
uniform vec2 boat;
uniform float course;
uniform float wash;
varying vec3 world;
varying float surface;
void vertex(){
    world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    surface = world.y;
    VERTEX.y += sin(world.x*1.9+clock*2.0+sin(world.z*0.9))*.022 + sin(world.z*3.0+clock*2.4)*.012;
}
float noise_at(vec2 p){return texture(grain,p).r;}
void fragment(){
    vec2 p=world.xz;
    vec2 uv=((p+vec2(600.,420.))/20.+.5)/vec2(81.,45.);
    float bed=texture(height_grid,uv).r;
    float h=max(0.,surface-bed);
    vec2 q=p-drift;
    float a=noise_at(q*vec2(.071,.023)+clock*vec2(.009,.006));
    float b=noise_at(q*vec2(.133,.033)-clock*vec2(.016,.011));
    float c=noise_at(q*vec2(.016,.012)+clock*.001);
    float n=a*.42+b*.3+c*.28;
    vec3 look=normalize(CAMERA_POSITION_WORLD-world);
    float sky=pow(1.-max(0.,look.y),3.);
    vec3 shallow=vec3(.20,.415,.355);
    vec3 deep=vec3(.024,.176,.218);
    vec3 tint=mix(shallow,deep,smoothstep(.0,2.9,h+.32*c));
    tint=mix(tint,vec3(.46,.381,.224),.65*(1.-smoothstep(0.,.5,h)));
    tint=mix(tint,vec3(.55,.734,.825),sky*.88);
    tint+=vec3(.16,.21,.20)*(n-.5);
    float ripple=smoothstep(.6,.66,n)+.35*(1.-smoothstep(.40,.43,n));
    float sun=pow(max(0.,dot(normalize(-look.xz+vec2(.0001)),normalize(vec2(.9,-.36)))),28.);
    float glint=smoothstep(.696-.102*sun,.74-.102*sun,n);
    tint+=vec3(.95,.78,.48)*(glint*(.36+sun)+sun*sky*.53);
    tint+=vec3(.36,.51,.52)*ripple*(.36+.28*sky);
    float edge=1.-smoothstep(.02,.07,abs(h-.085-.13*(a-.5)));
    tint=mix(tint,vec3(.69,.78,.65),edge*(.34+.32*b));
    vec2 f=vec2(cos(course),sin(course));
    vec2 offset=p-boat;
    vec2 local=vec2(dot(offset,f),dot(offset,vec2(-f.y,f.x)));
    float falloff=1.-smoothstep(3.,19.,-local.x);
    float crest=abs(local.y)-.76+local.x*.27;
    float foam=1.-smoothstep(.04,.48,abs(crest+.7*(a-.5)));
    float prop=(1.-smoothstep(.2,1.15,abs(local.y)))*smoothstep(1.7,2.5,-local.x);
    float wake=clamp((foam+prop)*falloff*wash*smoothstep(-1.8,-.3,-local.x)*(.5+b),0.,1.);
    tint=mix(tint,vec3(.85,.94,.86),wake);
    tint*=1.-.55*(1.-smoothstep(.62,1.44,length(local*vec2(.40,.85))));
    // Soft contact darkening for the floating dock.
    vec2 wharf=abs(p-vec2(-260.,5.5))-vec2(11.,1.5);
    tint*=.64+.36*smoothstep(0.,1.4,length(max(wharf,vec2(0.))));
    ALBEDO=tint;
}
