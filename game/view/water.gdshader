shader_type spatial;
render_mode unshaded, cull_disabled;
#include "res://view/bed.gdshaderinc"
uniform vec3 sun_dir;
uniform vec3 moon_dir;
uniform float moon_power;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
#include "res://view/swell.gdshaderinc"
uniform sampler2D mirror : filter_linear, repeat_disable;
uniform float extent = 1610.;
uniform vec2 drift;
uniform vec2 boat;
uniform vec2 wharf;
uniform float course;
uniform vec2 floats[10];
varying vec3 world;

float noise_at(vec2 p){return texture(grain,p).r;}

void vertex(){
    // Concentrate vertices around the launch. Keep all waves in world space.
    vec2 grid = VERTEX.xz;
    vec2 p = floor(boat*4.)*.25 + 42.*grid + extent*grid*pow(abs(grid),vec2(7.));
    VERTEX.xz = p;
    float surface = MODEL_MATRIX[3].y;
    VERTEX.y = wave_at(p);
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
    vec2 ripples = vec2(a+b-1.,b-c);
    vec2 slope = ripples*.23 + lift*.66 + vec2(.03,.018)*cos(dot(p,vec2(.78,.36))+clock*1.48)
               + vec2(-.012,.036)*cos(dot(p,vec2(-.51,1.6))+clock*2.03);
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
    tint += vec3(.16,.19,.17)*(n-.5);
    // Mirror the rippled sky and shore. Reduce distortion at contact edges.
    vec2 jitter = (VIEW_MATRIX*vec4(slope.x,0.,slope.y,0.)).xz;
    vec2 coord = vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
    coord += vec2(jitter.x*.116,jitter.y*.33)*(mix(.52,1.,detail)*smoothstep(.0,.34,h));
    vec3 reflected = texture(mirror,clamp(coord,vec2(.002),vec2(.998))).rgb;
    float reflectance = (.16+.76*fresnel)*smoothstep(0.,.33,h);
    tint = mix(tint,reflected*vec3(.91,.99,1.0),reflectance);
    vec3 light = sun_dir;
    float spec = max(0.,dot(reflect(-look,normal),light));
    float path = pow(max(0.,dot(normalize(-look.xz+vec2(.0001)),normalize(light.xz))),22.);
    float sparkle = smoothstep(.696-.077*path,.754-.077*path,n);
    float glint = pow(spec,420.)*.71 + pow(spec,37.)*.11;
    tint += vec3(1.,.86,.58)*smoothstep(-.008,.09,sun_dir.y)*(glint+sparkle*(.22+.65*path)+path*fresnel*.26);
    tint += vec3(.14,.26,.24)*smoothstep(.61,.72,n)*detail;
    // Let wet silt show through the last few centimetres around the banks.
    float shallows = 1.-smoothstep(.0,.16,h+.06*(b-.5));
    tint = mix(tint,vec3(.365,.349,.318)+.24*(a-.5)+.2*reflected,shallows*.68);
    // A ragged line of foam follows the moving waterline.
    float edge = 1.-smoothstep(.015,.065,abs(h-.078-.145*(a-.5)));
    float swash = smoothstep(.46,.68,b+.12*sin(h*29.-clock*2.7+c*4.));
    tint = mix(tint,vec3(.77,.82,.68),edge*(.21+.51*swash));
    // Soft bubbles at the prop, a thin white cap and a darker back slope.
    float flecks = noise_at(q*.44+vec2(.019,.024)*clock+.067*vec2(b,a));
    float lace = .48*foam_noise+.31*flecks+.21*b;
    float cap = field.r*smoothstep(.416,.672,lace);
    float bubbles = field.g*smoothstep(.32,.69,lace+.086*field.g);
    float froth = clamp(1.01*bubbles+.43*cap+.225*field.b,0.,.94);
    tint += vec3(.092,.141,.122)*field.r + vec3(.095,.16,.18)*dot(lift,normalize(vec2(.81,-.42)));
    tint += max(0.,ring)*vec3(.17,.23,.21);
    tint = mix(tint,vec3(.89,.972,.914),froth*smoothstep(.0,.18,h));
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
    ALBEDO = mix(night_water,tint,day);
}
