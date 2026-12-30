shader_type sky;
#include "res://view/clouds.gdshaderinc"
uniform vec3 sun_dir;
uniform bool dry_air;
uniform sampler2D lroc : filter_linear_mipmap, repeat_enable;
uniform vec3 moon_dir;
uniform vec3 moon_sun;
uniform mat3 moon_map;
uniform float moon_radius;
uniform float moon_power;
uniform float moon_lit;
uniform vec3 town;
uniform float transmission = 1.;
uniform float clearing = 0.;

// Premultiplied in-scattering and remaining transmission, front to back.
vec4 low_cloud(vec3 ray,float day,float glow,float twilight,float towards) {
    vec3 light_dir=normalize(mix(moon_dir,sun_dir,twilight)+vec3(.0,.001,.0));
    float start=cloud_start(ray.y);
    float stop=cloud_stop(ray.y);
    vec3 sum=vec3(.0);
    float through=1.;
    float edge=pow(towards,8.);
    float sunset=glow*(.34+.66*edge);
    vec3 shadow=mix(vec3(.032,.052,.093),vec3(.305,.377,.498),day);
    shadow+=vec3(.28,.141,.097)*sunset+vec3(.043,.061,.10)*moon_power;
    vec3 white=mix(vec3(.085,.113,.165)+vec3(.24,.29,.36)*moon_power,vec3(1.,.975,.905),day);
    white+=sunset*vec3(.91,.36,.105);
    vec3 haze=mix(vec3(.092,.135,.204),vec3(.80,.84,.865),day)+vec3(.42,.14,.023)*sunset;
    if (stop>start) {
        float t=start;
        for(int i=0;i<48;i++){
            if(t>stop) break;
            float stride=t*(STEP_RATIO-1.);
            vec3 p=ray*(t+.5*stride);
            vec4 field=weather_at(p.xz,0.);
            if(p.y<bases.x+2.3+field.a*3.7 && field.r>.06) {
                float water=mass_at(p,field);
                if(water>.001) {
                    float near_light=mass_at(p+.24*light_dir,field);
                    vec3 far_p=p+.73*light_dir;
                    float far_light=max(0.,textureLod(vapour,vec3((low_shift+far_p.xz)/12.,far_p.y*.115-rise),0.).r+field.r*.455-.729);
                    float sun=exp(-7.*near_light-7.*far_light);
                    float height=smoothstep(.03,1.3,p.y-bases.x);
                    float bounce=.05+.24*height+.055*(1.-field.r)-.05*field.a;
                    float scatter=clamp(bounce+.76*sun+1.46*(water-near_light),.0,1.);
                    vec3 ink=mix(shadow,white,scatter);
                    ink*=1.-.27*field.a-.17*field.g;
                    ink+=vec3(1.,.88,.68)*pow(towards,26.)*sun*(.52*day+.8*glow);
                    ink=mix(ink,haze,1.-exp(-t*.072));
                    float amount=1.-extinction(water,stride);
                    sum+=ink*(through*amount);
                    through*=1.-amount;
                    if(through<.012) break;
                }
            }
            t+=stride;
        }
    }
    return vec4(sum,through);
}

// A shower can be visible several reaches away while the deck stays dry.
// Sample below the base along the sight line. Slanted threads soften its foot.
vec3 rain_curtains(vec3 sky,vec3 ray,float day,float glow) {
    float sheet=0.;
    float mist=0.;
    for(int i=0;i<9;i++){
        float t=1.+float(i)*2.;
        vec3 p=ray*t;
        vec4 wet=weather_at(p.xz,.5);
        float below=1.-smoothstep(.22,1.06,p.y);
        vec2 q=(p.xz+low_shift+vec2(.44,.08)*p.y)/12.;
        float streak=.5;
        if(wet.x>.015) streak=fibre(q*8.)*.56+fibre(q*16.)*.44;
        sheet+=below*wet.x*wet.x*(.4+streak)*exp(-t*.055);
        mist+=wet.y*(1.-smoothstep(.05,.43,p.y));
    }
    vec3 ink=mix(vec3(.06,.08,.126),vec3(.325,.393,.473),day)+glow*vec3(.18,.075,.034);
    vec3 fog=mix(vec3(.096,.142,.21),vec3(.755,.805,.825),day);
    float horizon=1.-smoothstep(.22,.32,ray.y);
    sky=mix(sky,ink,horizon*(1.-exp(-sheet*2.45)));
    return mix(sky,fog,horizon*(1.-exp(-mist*.8)));
}

void sky(){
    float y=max(.0,EYEDIR.y);
    float d=max(.0,dot(EYEDIR,sun_dir));
    float daylight=smoothstep(-.105,.24,sun_dir.y);
    float glow=smoothstep(-.24,-.009,sun_dir.y)*(1.-smoothstep(.012,.35,sun_dir.y));
    glow*=min(1.45,transmission+.68*clearing);
    float light=smoothstep(-.025,.07,sun_dir.y);
    vec3 zenith=mix(vec3(.022,.045,.112),vec3(.15,.425,.688),daylight);
    vec3 horizon=mix(vec3(.105,.161,.247),vec3(.84,.879,.902),daylight);
    horizon=mix(horizon,vec3(1.,.47,.25),glow*(.29+.67*pow(d,3.)));
    vec3 col=mix(horizon,zenith,smoothstep(.0,.53,pow(y,.7)));
    float night=1.-smoothstep(-.25,-.025,sun_dir.y);
    float city=town.z*(.16+.84*pow(max(0.,dot(EYEDIR.xz,town.xy)),3.));
    col+=night*vec3(.26,.138,.055)*city*exp(-5.*y);
    col+=moon_power*vec3(.056,.081,.118);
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
    // Project through ice and middle layers before marching the low deck.
    vec2 layers_a=layers(EYEDIR);
    float twilight=smoothstep(-.17,.08,sun_dir.y);
    vec3 high_light=mix(vec3(.072,.10,.158),vec3(.98,.975,.94),daylight);
    high_light+=glow*vec3(.53,.235,.13)*(.5+.5*d);
    col=mix(col,high_light,layers_a.x);
    vec3 sheet=mix(vec3(.058,.079,.122),vec3(.68,.736,.785),daylight);
    sheet+=glow*vec3(.42,.19,.12)*(.43+.57*d);
    col=mix(col,sheet,layers_a.y);
    float disc=smoothstep(.999982,.999994,d)*smoothstep(-.025,.001,sun_dir.y);
    col+=vec3(.99,.72,.41)*(.35*pow(d,16.)*(light+glow)+.55*pow(d,360.)*light+disc)
        *(1.-.6*layers_a.x)*(1.-layers_a.y);
    if (!AT_CUBEMAP_PASS && y>.001) {
        if (!no_deck) {
            vec4 deck=low_cloud(EYEDIR,daylight,glow,twilight,d);
            col=col*deck.a+deck.rgb;
        }
    }
    vec3 distance_colour=mix(vec3(.11,.15,.23),mix(vec3(.53,.61,.70),horizon,transmission),daylight);
    distance_colour=mix(distance_colour,horizon,.72*min(1.,glow));
    col=mix(distance_colour,col,smoothstep(.0,.034,y));
    // Keep the rain in front of the horizon haze all the way to the water.
    if (!AT_CUBEMAP_PASS && !dry_air && y<.32) {
        col=rain_curtains(col,vec3(EYEDIR.x,y,EYEDIR.z),daylight,glow);
    }
    COLOR=col;
}
