shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://view/bed.gdshaderinc"
uniform float flash = 0.;
uniform vec3 strike_dir = vec3(0.,1.,0.);
uniform vec3 sun_dir;
uniform float sunlight = 1.;
#include "res://view/sun_patch.gdshaderinc"
uniform float transmitted_light = 1.;
uniform vec3 moon_dir;
uniform float moon_power;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
#define SURFACE_FOAM
#include "res://view/swell.gdshaderinc"
#include "res://view/surface_detail.gdshaderinc"
uniform sampler2D mirror : filter_linear, repeat_disable;
uniform float extent = 1610.;
uniform vec2 drift;
uniform sampler2D stream_lo : filter_linear, repeat_disable;
uniform sampler2D stream_hi : filter_linear, repeat_disable;
uniform sampler2D sill_map : filter_nearest, repeat_disable;
uniform vec4 stream_mix;
uniform float stream_level;
uniform vec2 boat;
uniform vec2 wharf;
uniform float course;
uniform vec2 floats[10];
varying vec3 world;
varying vec2 sea_slope;
varying vec3 crest;
varying float displacement;

float noise_at(vec2 p){return texture(grain,p).r;}

vec2 stream_at(vec2 p,float bed){
    vec2 uv = p / vec2(12000.,8000.);
    vec4 gain = mix(texture(stream_lo,uv),texture(stream_hi,uv),stream_mix.x)*255.-128.;
    vec2 v = gain.xy*stream_mix.y + gain.zw*stream_mix.z;
    float sill = (texture(sill_map,uv).r*255.-52.)*.05;
    v *= min(1.,1.45/max(.001,length(v)));
    return v*smoothstep(-.05,.09,stream_level-sill)*smoothstep(.05,.42,stream_level-bed);
}

void vertex(){
    // Concentrate vertices around the launch. Keep all waves in world space.
    vec2 grid = VERTEX.xz;
    vec2 p = floor(boat*4.)*.25 + 42.*grid + extent*grid*pow(abs(grid),vec2(7.));
    VERTEX.xz = p;
    float surface = MODEL_MATRIX[3].y;
    float spacing=(42.+8.*extent*pow(max(abs(grid.x),abs(grid.y)),7.))/180.;
    vec3 steepness;
    vec3 waves=wind_sea(p,spacing,steepness);
    float depth=max(0.,surface-bottom_at(p));
    waves*=smoothstep(.04,.39,depth);
    VERTEX.y = clamp(waves.x,-.48*depth,.48*depth)+wake_height(p);
    sea_slope=waves.yz;
    crest=steepness*smoothstep(.035,.27,depth);
    displacement=waves.x;
    world = vec3(p.x,surface+VERTEX.y,p.y);
}

void fragment(){
    vec2 p = world.xz;
    // Keep the lowered cabin sole dry. This cut stays inside the hull
    // even at the extremes of the visual pitch and roll.
    vec2 f = vec2(cos(course),sin(course));
    vec2 offset = p-boat;
    vec2 local = vec2(dot(offset,f),dot(offset,vec2(-f.y,f.x)));
    if (local.x > -.81 && local.x < 2.04 && abs(local.y) < .946) discard;
    // Narrow extension for the recessed forward electronics bay.
    if (local.x >= 2.04 && local.x < 2.30 && abs(local.y) < .47) discard;
    float bed = bottom_at(p);
    float h = max(0.,world.y-bed);
    vec2 q = p-drift;
    vec3 look = normalize(CAMERA_POSITION_WORLD-world);
    float dist = distance(CAMERA_POSITION_WORLD,world);
    float detail = 1.-smoothstep(30.,170.,dist);
    // Two crossed trains of small wind ripples and a slow modulation.
    float c = noise_at(q*vec2(.016,.012)+clock*.001);
    float a = noise_at(q*vec2(.074,.026)+clock*vec2(.009,.006)+c*.045);
    float b = noise_at(q*vec2(.133,.033)-clock*vec2(.016,.011)+a*.029);
    // Crossfade two short, staggered advections to avoid long-term stretching
    // at bends. Wind, hull waves and reflections keep their own coordinates.
    float fleck = 0.;
    if(regional && dist<240.){
        vec2 velocity = stream_at(p,bed);
        vec2 phase = fract(stream_mix.ww+vec2(0.,.5));
        vec2 first = p - velocity*(phase.x-.5)*12.;
        vec2 second = p - velocity*(phase.y-.5)*12.;
        float blend = abs(2.*phase.x-1.);
        float trace = mix(noise_at(first*.095),noise_at(second*.095),blend);
        float grains = mix(noise_at(first*.89),noise_at(second*.89),blend);
        float influence = (1.-smoothstep(100.,240.,dist))*smoothstep(.01,.35,length(velocity));
        a = mix(a,trace,.33*influence);
        fleck = smoothstep(.63,.79,trace)*smoothstep(.56,.73,grains)*influence;
    }
    float n = a*.42+b*.3+c*.28;
    // Distort bubbles and breaking crests in water coordinates, never
    // in the hull's current frame. Avoid a ruler-straight edge to the foam.
    vec2 eddy = vec2(b-c,a+c-1.)*.36;
    vec2 wake = wake_uv(p+eddy);
    vec3 field = texture(wake_field,wake).rgb*mask_field(wake);
    vec2 step_uv = vec2(.14/wake_span,0.);
    vec2 lift = vec2(texture(wake_field,wake+step_uv.xy).r-texture(wake_field,wake-step_uv.xy).r,
                     texture(wake_field,wake+step_uv.yx).r-texture(wake_field,wake-step_uv.yx).r)*mask_field(wake);
    float foam_noise = noise_at(q*.16+vec2(.019,-.034)*clock+.038*b);
    float speed=length(breeze);
    vec2 downwind=breeze/max(speed,.05);
    vec2 acrosswind=vec2(-downwind.y,downwind.x);
    float chop=smoothstep(.1,9.,speed);
    float gale=smoothstep(8.,21.,speed);
    // A dark advancing catspaw and small ridges running across the wind.
    // Move sample points with the wind rather than rotating a UV grid.
    vec2 moving=p-wind_drift*.14;
    float gust=noise_at(moving*.015+.024*vec2(c,a));
    float rough=(.1+.76*chop+.30*gale)*(.64+.65*gust);
    vec2 fine_uv=(p-wind_drift*.035)*.68+vec2(b,c)*.16;
    float ridge=noise_at(fine_uv+acrosswind*.054)+noise_at(fine_uv-acrosswind*.054)-1.;
    vec2 ripples=vec2(a+b-1.,b-c)*(.064+.18*rough);
    ripples+=rough*downwind*(.24*ridge+.135*(a-.5))*mix(.55,1.,detail);
    vec3 drops=vec3(0.);
    if(rain>.025 && dist<26.){
        drops=impact(p*2.87,clock*2.3,rain*.88)+impact(p*3.71+19.47,clock*3.1,rain*.71);
        drops*=1.-smoothstep(8.,26.,dist);
    }
    vec2 slope=ripples+lift*.66+sea_slope+.115*drops.xy;
    slope+=rain*vec2(foam_noise-.5,ridge)*.093;
    slope += field.b*(vec2(foam_noise,n)-.5)*.45;
    // Small, broken concentric ripples where waves meet the mooring buoys.
    float ring = 0.;
    vec2 radial = vec2(0.);
    if(dist<95.){
        for(int i=0;i<10;i++){
            vec2 dp = p-floats[i];
            float r2 = dot(dp,dp);
            if(r2<11.){
                float r = sqrt(r2);
                float env = (1.-smoothstep(.3,3.3,r)) * (.38+.62*a);
                ring = sin(10.5*r-4.2*clock+2.6*b)*env;
                radial = dp/max(.15,r);
            }
        }
    }
    slope += .18*ring*radial;
    vec3 normal = normalize(vec3(-slope.x,1.,-slope.y));
    float fresnel = pow(1.-clamp(dot(look,normal),.0,1.),3.4);
    float coast = 1.-smoothstep(0.,.69,h);
    vec3 tint = mix(vec3(.25,.465,.386),vec3(.043,.221,.254),smoothstep(0.,3.2,h+.39*c));
    tint = mix(tint,vec3(.46,.381,.224),.56*coast);
    // Muddy olive in the shallows, colder bottle green in the troughs.
    tint=mix(tint,vec3(.189,.318,.304),(.29*gale+.23*rain)*smoothstep(.08,1.,h));
    tint+=vec3(.125,.17,.153)*(n-.5);
    tint+=vec3(.059,.132,.113)*clamp(crest.x*3.,-.39,.73);
    tint+=vec3(.105,.156,.15)*smoothstep(.015,.17,displacement);
    tint*=1.-.13*chop*smoothstep(.46,.74,gust);
    // Mirror the rippled sky and shore. Reduce distortion at contact edges.
    vec2 jitter = (VIEW_MATRIX*vec4(slope.x,0.,slope.y,0.)).xz;
    vec2 coord = vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
    coord += vec2(jitter.x*.116,jitter.y*.33)*(mix(.52,1.,detail)*smoothstep(.0,.34,h));
    vec3 reflected = texture(mirror,clamp(coord,vec2(.002),vec2(.998))).rgb;
    float reflectance = (.16+.76*fresnel)*smoothstep(0.,.33,h);
    reflectance*=1.-.20*rain-.095*gale;
    tint = mix(tint,reflected*vec3(.91,.99,1.0),reflectance);
    vec3 light = sun_dir;
    float spec = max(0.,dot(reflect(-look,normal),light));
    float path = pow(max(0.,dot(normalize(-look.xz+vec2(.0001)),normalize(light.xz))),22.);
    float sparkle = smoothstep(.696-.077*path,.754-.077*path,n);
    float glint = pow(spec,420.)*.71 + pow(spec,37.)*.11;
    tint += sunlight*sunlight_at(world.xz)*vec3(1.,.86,.58)*smoothstep(-.008,.09,sun_dir.y)*(glint+sparkle*(.22+.65*path)+path*fresnel*.26);
    tint += vec3(.14,.26,.24)*smoothstep(.61,.72,n)*detail*rough;
    tint+=vec3(.55,.65,.69)*drops.z;
    tint=mix(tint,reflected*.78+vec3(.075,.084,.088),.15*rain);
    // Let wet silt show through the last few centimetres around the banks.
    float shallows = 1.-smoothstep(.0,.16,h+.06*(b-.5));
    tint = mix(tint,vec3(.365,.349,.318)+.24*(a-.5)+.2*reflected,shallows*.68);
    // A ragged line of foam follows the moving waterline.
    float edge = 1.-smoothstep(.015,.065,abs(h-.078-.145*(a-.5)));
    float swash = smoothstep(.46,.68,b+.12*sin(h*29.-clock*2.7+c*4.));
    tint = mix(tint,vec3(.77,.82,.68),edge*(.21+.51*swash));
    tint = mix(tint,vec3(.75,.86,.80),.38*fleck);
    // Soft bubbles at the prop, a thin white cap and a darker back slope.
    float flecks = noise_at(q*.44+vec2(.019,.024)*clock+.067*vec2(b,a));
    float lace = .48*foam_noise+.31*flecks+.21*b;
    // Steepening crests, shoal breaks and little islands of spent foam.
    // Depth and steepness drive the break, wind shreds the remnant.
    float windsea=smoothstep(.035,.22,significant);
    float shoal=smoothstep(.23,.75,significant/max(.12,h))*smoothstep(.025,.17,h);
    float limit=mix(.255,.097,gale)-.040*shoal;
    float live=smoothstep(limit-.036,limit+.052,crest.x+.15*(lace-.5));
    float spent=smoothstep(limit-.012,limit+.084,max(crest.y,crest.z*.91));
    float brash=noise_at((p-wind_drift*.02)*.84+eddy*.15);
    float torn=smoothstep(.39,.61,lace*.32+brash*.68+.18*ridge);
    float breaking=windsea*(live*(.23+.77*torn)+spent*torn*.74);
    breaking+=shoal*smoothstep(.052,.165,crest.x+displacement*.27)*torn;
    float cap = field.r*smoothstep(.416,.672,lace);
    float bubbles = field.g*smoothstep(.32,.69,lace+.086*field.g);
    float froth = clamp(1.01*bubbles+.43*cap+.225*field.b,0.,.94);
    tint += vec3(.092,.141,.122)*field.r + vec3(.095,.16,.18)*dot(lift,normalize(vec2(.81,-.42)));
    tint += max(0.,ring)*vec3(.17,.23,.21);
    tint=mix(tint,vec3(.66,.805,.754),min(.94,breaking)*smoothstep(.018,.14,h));
    tint=mix(tint,vec3(.93,.965,.91),min(.97,froth+.94*windsea*live*torn)*smoothstep(.0,.18,h));
    tint *= 1.-.57*(1.-smoothstep(.62,1.44,length(local*vec2(.286,.755))));
    vec2 pier = abs(p-wharf)-vec2(11.,1.5);
    tint *= .64+.36*smoothstep(0.,1.4,length(max(pier,vec2(0.))));
    float day = smoothstep(-.16,.23,sun_dir.y);
    // Successive wave facets pick out the Moon. Keep the long path aligned
    // with its bearing and let the wake break up the narrow silver core.
    float error = length(reflect(-look,normal)-moon_dir);
    vec2 across = vec2(-moon_dir.z,moon_dir.x);
    float side = abs(dot(look.xz,across));
    float alignment = max(0.,dot(-look.xz,moon_dir.xz));
    float trail = exp(-side*side*170.)*alignment;
    float flakes = smoothstep(.45,.67,n+.14*(foam_noise-.5));
    float shine = 1.58*exp(-error*error*1050.)+.42*exp(-error*error*105.);
    shine += trail*(.032+.29*flakes)*(.35+.65*fresnel);
    vec3 night_water = tint*vec3(.12,.18,.30)+reflected*reflectance*.48;
    night_water += moon_power*(.27*tint+vec3(.74,.87,1.)*shine*smoothstep(.0,.22,h));
    // Unshaded water needs its own response under the rain sheet.
    tint *= mix(vec3(.60,.69,.77),vec3(1.),transmitted_light);
    ALBEDO = mix(night_water,tint,day);
    if(flash>0.){
        vec3 bounce=reflect(-look,normal);
        float streak=pow(max(0.,dot(bounce,strike_dir)),57.);
        vec2 bearing=strike_dir.xz/max(.001,length(strike_dir.xz));
        float stripe=pow(max(0.,dot(-look.xz,bearing)),102.);
        float glint=.15+streak*1.1+stripe*(.12+flakes*.74);
        ALBEDO+=vec3(.44,.63,.92)*flash*glint*smoothstep(0.,.18,h);
    }
}
