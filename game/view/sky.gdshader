shader_type sky;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir;
uniform sampler2D lroc : filter_linear_mipmap, repeat_enable;
uniform vec3 moon_dir;
uniform vec3 moon_sun;
uniform mat3 moon_map;
uniform float moon_radius;
uniform float moon_power;
uniform float moon_lit;
uniform vec3 town;
uniform float cover = .3;
uniform float transmission = 1.;
uniform float clearing = 0.;

void sky(){
    float y=max(.0,EYEDIR.y);
    float d=max(.0,dot(EYEDIR,sun_dir));
    float daylight=smoothstep(-.105,.24,sun_dir.y);
    float glow=smoothstep(-.24,-.009,sun_dir.y)*(1.-smoothstep(.012,.35,sun_dir.y));
    glow*=min(1.45,transmission+.68*clearing);
    float light=smoothstep(-.025,.07,sun_dir.y);
    vec3 zenith=mix(vec3(.022,.045,.112),vec3(.16,.48,.73),daylight);
    vec3 horizon=mix(vec3(.105,.161,.247),vec3(.94,.83,.65),daylight);
    horizon=mix(horizon,vec3(1.,.47,.25),glow*(.29+.67*pow(d,3.)));
    vec3 col=mix(horizon,zenith,smoothstep(.0,.53,pow(y,.7)));
    float night=1.-smoothstep(-.25,-.025,sun_dir.y);
    float city=town.z*(.16+.84*pow(max(0.,dot(EYEDIR.xz,town.xy)),3.));
    col+=night*vec3(.26,.138,.055)*city*exp(-5.*y);
    col+=moon_power*vec3(.056,.081,.118);
    vec2 p=EYEDIR.xz/(y+.042);
    float a=texture(grain,p*.042).r;
    float b=texture(grain,p*.119).r;
    // Broad tonal response only. Detailed cloud silhouettes follow separately.
    float cut=mix(.79,.14,cover);
    float cloud=smoothstep(cut-.08,cut+.08,a*.67+b*.33)*smoothstep(.0,.11,y);
    cloud=mix(cloud,1.,.94*(1.-transmission)*(1.-transmission));
    vec3 mist=mix(vec3(.72,.74,.73),vec3(1.,.96,.86),b);
    mist=mix(vec3(.05,.075,.129),mist,daylight)+vec3(.47,.18,.115)*glow*(.45+.55*d);
    mist*=mix(vec3(.55,.63,.72),vec3(1.),transmission);
    mist+=vec3(.35,.14,.035)*clearing*glow*pow(d,2.);
    // Physical angular radius. Project the eye ray onto the visible hemisphere.
    vec3 delta=EYEDIR-moon_dir;
    float angle_dist=length(delta);
    float rim=max(.000015,.5*fwidth(angle_dist));
    float air=smoothstep(-.004,.06,moon_dir.y);
    vec3 silver=mix(vec3(1.,.62,.32),vec3(.94,.965,1.),smoothstep(.005,.26,moon_dir.y));
    float halo=.21*exp(-angle_dist*12.)+.29*exp(-angle_dist*69.);
    col+=transmission*air*night*moon_lit*silver*halo;
    float radius=max(.0001,moon_radius);
    if (angle_dist<radius+rim && air>0.) {
        vec3 tangent=delta/radius;
        vec3 normal=normalize(tangent-moon_dir*sqrt(max(.00001,1.-dot(tangent,tangent))));
        vec3 globe=moon_map*normal;
        vec2 uv=vec2(.5+atan(globe.y,globe.x)/6.2831853,.5-asin(clamp(globe.z,-1.,1.))/3.14159265);
        float maria=clamp((textureLod(lroc,uv,max(0.,log2(320.*rim/radius))).g-.68)*1.93+.82,.26,1.17);
        float mu=dot(normal,moon_sun);
        float penumbra=clamp(rim/radius,.009,.35);
        float direct=smoothstep(-penumbra,penumbra,mu)*(.63+.55*sqrt(max(.0,mu)));
        vec3 earthshine=vec3(.075,.104,.145)*night*(1.-moon_lit);
        vec3 face=maria*(earthshine+silver*direct);
        float edge=1.-smoothstep(radius-rim,radius+rim,angle_dist);
        float visible=transmission*air*smoothstep(-.001,.002,EYEDIR.y)*smoothstep(.001,.022,moon_lit);
        col=mix(col,max(col*(1.-night),face),edge*visible*(.55+.45*night));
    }
    mist+=silver*moon_power*(.14+.49*halo);
    col=mix(col,mist,cloud*(.94-.43*night-.27*night*exp(-angle_dist*46.)));
    float disc=smoothstep(.999982,.999994,d)*smoothstep(-.025,.001,sun_dir.y);
    col+=transmission*vec3(.96,.62,.30)*(.43*pow(d,18.)*(light+glow)+.49*pow(d,360.)*light+disc)*(1.-.76*cloud);
    COLOR=col;
}
