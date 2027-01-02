shader_type spatial;
render_mode cull_disabled;
#include "res://view/bed.gdshaderinc"
uniform vec3 sun_dir;
uniform vec3 moon_dir;
uniform float moon_power;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D imprint : filter_linear_mipmap, repeat_disable;
uniform sampler2D canopy : filter_linear_mipmap, repeat_disable;
uniform vec4 marsh_season;
uniform vec4 meadow;
uniform float level;
uniform float ebb;
varying vec3 world;
varying vec3 up;

void vertex(){
    world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    world.y = bottom_at(world.xz);
    VERTEX.y = world.y;
    vec2 e = vec2(.4,0.);
    vec2 slope = vec2(bottom_at(world.xz+e.xy)-bottom_at(world.xz-e.xy),
                      bottom_at(world.xz+e.yx)-bottom_at(world.xz-e.yx));
    up = normalize(vec3(-slope.x,.8,-slope.y));
}

float grain_at(vec2 p){ return texture(grain,p).r; }

void fragment(){
    if(CAMERA_POSITION_WORLD.y < level && world.y < level) discard;
    vec2 p = world.xz;
    vec3 look = normalize(CAMERA_POSITION_WORLD-world);
    float low_angle = pow(1.-abs(look.y),2.);
    float bank = smoothstep(.018,.155,1.-up.y);
    // Long swathes of different sediment. Compress the little runnels across the shore.
    float bed = grain_at(p*.0027);
    float patch = grain_at(p*vec2(.012,.021));
    float lace = grain_at(p*.087);
    vec2 q = p+vec2(lace,patch)*.36;
    float dent = grain_at(q*vec2(.042,.081));
    float crumbs = grain_at(q*.33);
    float grit = grain_at(p*.94);
    float sand = grain_at(p*2.33);
    float fine = 1.-smoothstep(.012,.10,length(fwidth(p)));
    float pits = dent*.48+lace*.19+crumbs*.22+grit*.11;
    float h = world.y+.26*(patch-.5)+.14*(crumbs-.5);
    float exposed = h-level;
    float wet = 1.-smoothstep(.03,.88+.51*ebb,exposed);
    float damp = max(wet,.73*(1.-smoothstep(-.4,.74,h)));
    vec2 uv = (p-shore_start)/(shore_step*(vec2(textureSize(shore_grid,0))-1.));
    vec2 contact = texture(imprint,uv).rg;
    contact *= smoothstep(0.,.012,min(.5-abs(uv.x-.5),.5-abs(uv.y-.5)));
    pits -= contact.r*.246;
    float fill = .298+.13*damp+.142*(patch-.5)-.18*bank;
    float aa = clamp(fwidth(pits)*.51,.008,.055);
    float pool = (1.-smoothstep(fill-aa,fill+aa,pits))*smoothstep(.12,.57,damp);
    float lip = 1.-smoothstep(.006,.066,abs(pits-fill));
    float film = smoothstep(.42,.74,.82-pits+.38*wet+.25*(patch-.5));
    // Oyster grey wet silt, bleached clay, olive algal rafts and banks of shell.
    vec3 wet_silt = mix(vec3(.163,.167,.166),vec3(.352,.316,.282),bed);
    vec3 clay = mix(vec3(.33,.287,.263),vec3(.56,.509,.44),patch);
    vec3 soil = mix(clay,wet_silt,damp);
    soil *= .64+.48*crumbs+.24*grit+.34*(pits-.46)-.23*lip-.31*bank;
    float weeds = smoothstep(.553,.674,.61*patch+.23*bed+.16*grit+.07*bank);
    vec3 algae = mix(vec3(.068,.093,.046),vec3(.26,.303,.083),crumbs);
    soil = mix(soil,algae,weeds*smoothstep(-.51,.24,h));
    // Crumbling seams in the drier clay, interrupted by shell spits.
    float fissure = 1.-smoothstep(.003,.035,abs(.66*dent+.34*crumbs-.5));
    soil *= 1.-fissure*(.16+.26*bank)*fine*(1.-damp);
    float shell = smoothstep(.519,.66,.69*bed+.31*lace+.19*(grit-.5))*smoothstep(.09,.69,h)*(1.-bank);
    float chips = smoothstep(.60,.74,grit)+.42*smoothstep(.62,.73,crumbs);
    vec3 shingle = vec3(.54,.468,.39)*(.61+.71*grit)+vec3(.33,.303,.253)*chips;
    shingle += (sand-.5)*.48*fine;
    soil = mix(soil,shingle,shell);
    float flecks = smoothstep(.64,.707,sand)*smoothstep(.49,.65,grit+.21*shell);
    soil += vec3(.254,.231,.203)*flecks*fine*(.25+.75*shell);
    float turf = smoothstep(.62,1.1,h+.9*(patch-.5)+.55*(lace-.5)-.58*shell)*(1.-bank);
    vec3 grass = mix(vec3(.064,.125,.069),vec3(.37,.347,.112),smoothstep(.28,.79,bed));
    if(regional){
        // Gradual change from rough grass at the wall to sheltered pasture.
        float hay = meadow.w*smoothstep(.24,.75,bed+.18*(lace-.5));
        vec3 spring = mix(vec3(.096,.17,.056),vec3(.26,.356,.092),patch);
        vec3 winter = mix(vec3(.099,.12,.061),vec3(.286,.225,.127),bed);
        vec3 field = mix(winter,grass,clamp(meadow.x-.52*meadow.y,0.,1.));
        field = mix(field,spring,meadow.z*.77);
        field = mix(field,vec3(.39,.321,.129),hay*.61);
        grass = mix(grass,field,smoothstep(2.1,2.76,h));
        vec4 stands = texture(canopy,(p+vec2(lace,crumbs)*2.-1.)/vec2(12000.,8000.));
        vec3 glass = mix(vec3(.18,.26,.048),vec3(.36,.065,.026),marsh_season.y);
        vec3 blades = mix(vec3(.32,.23,.119),vec3(.17,.217,.056),marsh_season.z);
        vec3 flowers = mix(blades,vec3(.38,.25,.48),marsh_season.w*.52);
        stands.r *= marsh_season.x;
        float cover = dot(stands,vec4(1.));
        vec3 mat = (glass*stands.r+blades*stands.g+vec3(.199,.255,.148)*stands.b+flowers*stands.a)/max(.001,cover);
        float colony = smoothstep(.04,.78,cover*(.56+lace*.9));
        turf = mix(turf*smoothstep(1.73,2.67,h),1.-bank,colony);
        grass = mix(grass,mat,colony);
    }
    soil = mix(soil,grass*(.43+.73*crumbs+.44*grit),turf);
    // The thin films have a broken sheen, the pools return a smoother sky.
    soil *= 1.-.58*contact.g-.15*contact.r;
    float water = pool*(1.-turf)*(1.-bank);
    float shine = (1.-bank)*(1.-turf)*film*damp;
    vec2 bump = vec2(crumbs-.5,grit-.5)+fine*(sand-.5)*.52;
    vec3 n = normalize(mix(up+vec3(bump.x,0.,bump.y)*.51,vec3(0.,1.,0.),water));
    // Marconi hard. Paint the actual bed to keep depth, tide and reflection
    // coincident. The wet toe has smaller joints and bands of green growth.
    if(regional && abs(p.x-9187.)<43. && abs(p.y-3100.)<40.){
        vec2 a=p-vec2(9187.,3100.);
        vec2 slab=vec2(.958*a.x-.287*a.y,.287*a.x+.958*a.y);
        float width=32.-25.*clamp((slab.y-9.)/22.,0.,1.);
        float edge=min(width-abs(slab.x-2.),min(slab.y+20.,31.-slab.y));
        float foot=1.-smoothstep(1.,2.54,h+.35*lace);
        vec2 cell=mix(vec2(3.65,4.1),vec2(.81,.58),step(slab.y,-5.));
        vec2 joints=abs(fract(slab/cell+.5)-.5)*cell;
        float aa_m=clamp(length(fwidth(p))*.4,.006,.5);
        float seam=1.-smoothstep(.012,.018+aa_m,min(joints.x,joints.y));
        vec3 concrete=mix(vec3(.58,.505,.425),vec3(.263,.265,.195),foot);
        concrete*=.79+.21*grit+.22*crumbs+.19*(lace-.5)-.26*wet-.43*seam*(1.-smoothstep(.04,.21,aa_m));
        float apron=smoothstep(-aa_m,aa_m,edge+.13*(grit-.5));
        soil=mix(soil,concrete,apron);
        shine=mix(shine,.68*wet,apron);
        water*=1.-apron;
        n=normalize(mix(n,up+.1*vec3(bump.x,0.,bump.y),apron));
    }
    vec3 ray = reflect(-look,n);
    float cloud = grain_at(ray.xz*.095/(max(.0,ray.y)+.15));
    vec3 sky = mix(vec3(.43,.64,.79),vec3(.92,.897,.827),.52*low_angle+.47*cloud);
    float sun = max(0.,dot(ray,sun_dir));
    float spec = pow(sun,96.)*.39+pow(sun,12.)*.16;
    float glimmer = mix(shine*(.18+.28*low_angle),.62+.36*low_angle,water);
    glimmer *= 1.-.47*smoothstep(.66,.995,contact.r);
    glimmer *= 1.-.52*contact.g;
    ALBEDO = soil*(1.-glimmer);
    EMISSION = glimmer*(sky+spec*vec3(1.,.79,.48)*smoothstep(.0,.08,sun_dir.y))*mix(vec3(.11,.17,.32),vec3(1.),smoothstep(-.16,.23,sun_dir.y));
    float silver = pow(max(0.,dot(ray,moon_dir)),260.);
    EMISSION += moon_power*glimmer*vec3(.64,.77,1.)*(.055+.67*silver);
    NORMAL = normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
    ROUGHNESS = mix(.94,.31,max(shine,water));
    SPECULAR = .13;
}
