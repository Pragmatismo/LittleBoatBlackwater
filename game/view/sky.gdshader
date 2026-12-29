shader_type sky;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 sun_dir;
void sky(){
    float y=max(.0,EYEDIR.y);
    float d=max(.0,dot(EYEDIR,sun_dir));
    float daylight=smoothstep(-.105,.24,sun_dir.y);
    float glow=smoothstep(-.24,-.009,sun_dir.y)*(1.-smoothstep(.012,.35,sun_dir.y));
    float light=smoothstep(-.025,.07,sun_dir.y);
    vec3 zenith=mix(vec3(.022,.045,.112),vec3(.16,.48,.73),daylight);
    vec3 horizon=mix(vec3(.105,.161,.247),vec3(.94,.83,.65),daylight);
    horizon=mix(horizon,vec3(1.,.47,.25),glow*(.29+.67*pow(d,3.)));
    vec3 col=mix(horizon,zenith,smoothstep(.0,.53,pow(y,.7)));
    vec2 p=EYEDIR.xz/(y+.042);
    float a=texture(grain,p*.042).r;
    float b=texture(grain,p*.119).r;
    float cloud=smoothstep(.49,.645,a*.67+b*.33)*smoothstep(0.,.11,y);
    vec3 mist=mix(vec3(.72,.74,.73),vec3(1.,.96,.86),b);
    mist=mix(vec3(.05,.075,.129),mist,daylight)+vec3(.47,.18,.115)*glow*(.45+.55*d);
    col=mix(col,mist,cloud*.94);
    float disc=smoothstep(.999982,.999994,d)*smoothstep(-.025,.001,sun_dir.y);
    col+=vec3(.96,.62,.30)*(.43*pow(d,18.)*(light+glow)+.49*pow(d,360.)*light+disc)*(1.-.76*cloud);
    COLOR=col;
}
