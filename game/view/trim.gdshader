shader_type spatial;
render_mode cull_disabled;
uniform mat4 to_hull;
uniform sampler2D grain_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D film : filter_linear, repeat_disable;
uniform float coat;
uniform float patches;
uniform float day;
uniform float clock;
uniform float rain;
varying vec3 hull;
varying vec3 face;
varying vec3 local;
varying flat int surface;
void vertex(){
    mat4 boat=to_hull*MODEL_MATRIX;
    hull=(boat*vec4(VERTEX,1.)).xyz;
    face=normalize(mat3(boat)*NORMAL);
    local = VERTEX;
    surface = int(round(COLOR.a*8.));
}
float grain(vec3 p){
    vec3 a = fract(p*.1031);
    a += dot(a,a.yxz+33.33);
    return fract((a.x+a.y)*a.z)-.5;
}
// A drop hits an exposed horizontal surface and spreads into a small
// fading ring. Keep the rim at least one pixel wide, then fade it out.
float impacts(vec2 p,float density,float pixel){
    vec2 cell=floor(p);
    float seed=grain(vec3(cell,3.1))+.5;
    float time=clock*(1.1+.53*seed)+seed*17.;
    vec3 tick=vec3(cell,floor(time));
    vec2 offset=vec2(grain(tick),grain(tick+13.7))*.62;
    float age=fract(time);
    float radius=length(fract(p)-.5-offset);
    float rim=1.-smoothstep(.0,.024+pixel,abs(radius-.17*sqrt(age)));
    float hit=1.-smoothstep(.04,.086+pixel,radius);
    float visible=1.-smoothstep(.035,.135,pixel);
    return visible*step(grain(tick+5.)+.5,density)*(hit+.57*rim)*(1.-smoothstep(.0,.38,age));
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
    // Keep the pattern on the moulding, even on moving seats. A dry
    // cabin sits under the raked glass and coachroof. Leave lamps alone.
    float roof=1.51+.038*(hull.z+.49);
    bool open_air=hull.z>.59 || hull.z< -2.38 || hull.y>roof || abs(hull.x)>1.04;
    float pixel=length(fwidth(hull.xz))*7.;
    if(open_air && surface!=4 && (coat+patches)>.001){
        vec2 uv=hull.xz+hull.y*vec2(.19,.33);
        float horizontal=abs(face.y);
        float bank=texture(film,.5+hull.xz/vec2(3.2,8.)).r;
        float water=clamp(bank+coat*(.22+.78*horizontal),0.,1.);
        // Slightly elongated drying islands along the grain of the deck.
        vec2 flow=uv*vec2(.28,.16);
        float pool=texture(grain_map,flow).r;
        float edge=texture(grain_map,uv*1.17).r;
        float wet=smoothstep(.0,.39,water+.48*(pool-.5)+.17*(edge-.5))*smoothstep(.0,.15,water);
        float dark=surface==3 ? .36 : (surface==2 ? .19 : .11);
        tint*=1.-dark*wet;
        float gleam=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
        float flecks=smoothstep(.66,.83,edge+.09*fleck)*fade;
        float patter=0.;
        if(pixel<.135 && horizontal>.7 && rain>.025){
            patter=impacts(hull.xz*7.,rain,pixel)*horizontal;
        }
        vec3 sky=mix(vec3(.015,.034,.067),vec3(.56,.71,.79),day);
        // Ambient sky glints even under the diffuse light of a rain sheet.
        float shine=gleam*(.145+.41*pool)+.21*flecks+.46*patter;
        EMISSION+=sky*shine*wet;
        ROUGHNESS=mix(ROUGHNESS,.095+.13*edge+.16*patter,wet);
        SPECULAR=mix(SPECULAR,.59,wet);
    }
    ALBEDO = tint;
}
