// One world-space field for both eyes, the planar mirror and the night watch.
// Map channels and repeating tile widths are paired with clouds.gd.
uniform sampler3D vapour : filter_linear, repeat_enable;
uniform sampler2D filaments : filter_linear_mipmap, repeat_enable;
uniform sampler2D weather_map : filter_linear, repeat_disable;
uniform vec2 low_shift;
uniform float rise;
uniform vec2 mid_shift;
uniform vec2 high_shift;
uniform vec2 station;
uniform vec3 bases;
uniform float map_scale;
uniform bool no_deck;

vec4 weather_at(vec2 km, float row) {
    vec2 uv=clamp(.5+(station+km)*map_scale,vec2(.025),vec2(.975));
    return textureLod(weather_map,vec2(uv.x,uv.y*.5+row),0.);
}

float fibre(vec2 uv) {
    return textureLod(filaments,uv,0.).r;
}

// Ice fibres are stretched and bent by shear. The gaps fill with a milky
// veil as the warm boundary approaches. A separate sheet forms below it.
vec2 layers(vec3 ray) {
    vec2 slope=ray.xz/max(.055,ray.y+.027);
    vec2 q=bases.z*slope;
    vec2 t=(q+high_shift)/48.;
    vec2 ice=vec2(weather_at(q,0.).b,weather_at(q,.5).b);
    vec2 curve=vec2(fibre(t),fibre(t+vec2(.37,.18)))-.5;
    vec2 feather=t*vec2(1.,5.)+curve*.13;
    float blur=1.-smoothstep(.06,.4,ray.y);
    float streaks=.56*textureLod(filaments,feather,2.*blur).r
        +.29*textureLod(filaments,feather*vec2(2.,3.),3.5*blur).r
        +.15*textureLod(filaments,t*vec2(4.,37.),4.5*blur).r;
    float high=ice.x*smoothstep(.38,.67,streaks+.84*curve.x)*.87*(1.-.52*blur);
    high+=ice.y*(.49+.26*streaks)*(1.-high);
    q=bases.y*slope;
    t=(mid_shift+q)/24.;
    float sheet=weather_at(q,0.).g;
    float folds=.51*fibre(t)+.32*fibre(t*vec2(2.,4.))+.17*textureLod(filaments,t*9.,2.5*blur).r;
    float mid=sheet*(.61+.38*folds)+.17*(folds-.5)*smoothstep(0.,.2,sheet);
    return clamp(vec2(high,mid),vec2(0.),vec2(1.))*smoothstep(.0,.075,ray.y);
}

float puff(vec3 p) {
    vec3 uv=vec3((low_shift+p.xz)/12.,p.y*.115-rise);
    float body=textureLod(vapour,uv,0.).r;
    float edge=textureLod(vapour,uv*3.+vec3(.36,.73,.24),0.).r;
    float curl=textureLod(vapour,uv*11.+vec3(.14,.25,.66),0.).r;
    return body+.24*(edge-.5)+.11*(curl-.5);
}

// Flat condensation base, lobed top and a deep column in rising air.
float mass_at(vec3 p,vec4 field) {
    float cover=field.r;
    float lift=field.a;
    float h=p.y-bases.x;
    float top=1.8+cover*.48+lift*3.2;
    float shape=smoothstep(-.19,.2,h)*(1.-smoothstep(.26*top,top,h));
    float water=puff(p)+cover*.455-.729;
    return max(0.,water-(1.-shape)*.53)*smoothstep(.06,.18,cover);
}

// March on shells of equal distance from the observer. Equal heights
// would leave horizontal stripes at grazing incidence.
const float STEP_RATIO=1.12;
float cloud_start(float y) {
    float first=max(.105,bases.x-.15)/max(.012,y);
    return .145*pow(STEP_RATIO,floor(log(first/.145)/log(STEP_RATIO)));
}

float cloud_stop(float y) {
    return min(23.,(bases.x+4.8)/max(.012,y));
}

float extinction(float water,float stride) {
    return exp(-water*min(.42,stride)*49.);
}
