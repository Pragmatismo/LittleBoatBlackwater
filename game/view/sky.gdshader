shader_type sky;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
void sky(){
    float y=max(.0,EYEDIR.y);
    float d=max(.0,dot(EYEDIR,normalize(vec3(.90,.29,-.36))));
    vec3 col=mix(vec3(.94,.83,.65),vec3(.16,.48,.73),smoothstep(.0,.53,pow(y,.7)));
    vec2 p=EYEDIR.xz/(y+.042);
    float a=texture(grain,p*.042).r;
    float b=texture(grain,p*.119).r;
    float cloud=smoothstep(.49,.645,a*.67+b*.33)*smoothstep(0.,.11,y);
    col=mix(col,mix(vec3(.72,.74,.73),vec3(1.,.96,.86),b),cloud*.94);
    col+=vec3(.95,.65,.31)*(.42*pow(d,18.)+.42*pow(d,360.)+smoothstep(.9993,.9997,d));
    COLOR=col;
}
