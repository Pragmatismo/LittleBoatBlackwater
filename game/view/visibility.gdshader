shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
#include "res://view/horizon.gdshaderinc"
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform bool dry_air;
uniform vec2 anchor;
uniform float clearing;
uniform vec2 drift;
uniform float flash = 0.;
uniform vec3 strike_dir = vec3(0.,1.,0.);
uniform vec3 sun_dir;
uniform float direct;
uniform float moonlight;
uniform float local_fog;
uniform float baseline;
uniform float far_plane;
uniform float extinction;
#include "res://view/sun_patch.gdshaderinc"

void vertex(){
    POSITION=vec4(VERTEX.xy,1.,1.);
}

// Same column of air for land, water and empty sky. Sampling the current
// viewport also gives the reflected camera its own, correctly mirrored depth.
void fragment(){
    float depth=textureLod(scene_depth,SCREEN_UV,0.).r;
    vec3 ndc=vec3(SCREEN_UV,depth)*2.-1.; // Compatibility (OpenGL), reverse Z
    if(!OUTPUT_IS_SRGB) ndc.z=depth;
    vec4 eye=INV_PROJECTION_MATRIX*vec4(ndc,1.);
    vec3 ray=mat3(INV_VIEW_MATRIX)*normalize(eye.xyz);
    float range_m=length(eye.xyz)/max(eye.w,.000001);
    float up=max(0.,ray.y);
    // Looking up leaves the shallow mist layer. Preserve the high sky.
    float column=mix(23.,155.,local_fog)/max(.009,up);
    // Beyond four optical depths, distant clear air must not thin
    // a dense bank in front of the observer.
    float distance_in_air=min(range_m,column);
    float path=min(distance_in_air,4.6/max(.0001,extinction));
    vec2 from_camera=CAMERA_POSITION_WORLD.xz-anchor;
    vec3 weather=vec3(0.);
    float billow=0.;
    for(int i=0;i<4;i++){
        vec2 offset=from_camera+ray.xz*(path*(float(i)+.5)*.25);
        vec4 wet=weather_at(offset*.001,.5);
        weather+=vec3(wet.r*wet.r,wet.g,wet.a*wet.a)*.25;
        billow+=textureLod(grain,(anchor+offset-drift)*.0008,1.).r*.25;
    }
    float rain=smoothstep(.0,.6,weather.x);
    float fog=weather.y;
    float density=mix(extinction,weather.z*.014,smoothstep(35.,1250.,path));
    float veil=clamp(.5+(billow-.5)*1.9,0.,1.);
    float optical=distance_in_air*(baseline+density)*(1.+(.15+.55*fog+.32*rain)*(veil-.5));
    float opacity=1.-exp(-optical);
    // Hide finite terrain edges only low down, never veil the whole sky.
    opacity=mix(opacity,1.,smoothstep(.68,1.,range_m/far_plane)*(1.-smoothstep(.008,.031,up)));
    float day=smoothstep(-.105,.24,sun_dir.y);
    float facing=max(0.,dot(ray,sun_dir));
    float dusk=smoothstep(-.24,-.009,sun_dir.y)*(1.-smoothstep(.012,.35,sun_dir.y));
    dusk*=min(1.45,direct+.68*clearing);
    vec3 clear=mix(vec3(.505,.595,.68),vec3(.79,.851,.893),direct);
    vec3 mist=mix(clear,vec3(.36,.425,.505),rain*.87);
    mist=mix(mist,vec3(.72,.77,.79),fog);
    vec3 night=vec3(.064,.094,.153)+moonlight*vec3(.105,.138,.16);
    vec3 air=mix(night,mist,day);
    float glow=dusk*(.24+.76*pow(facing,3.));
    air=mix(air,vec3(1.,.51,.28),min(.96,glow*.87));
    if(!dry_air && up<.12 && range_m>85.){
        vec3 banks=rain_curtains(air,vec3(ray.x,up,ray.z),day,dusk);
        air=mix(air,banks,(1.-smoothstep(.025,.12,up))*smoothstep(85.,600.,path)*(1.-local_fog));
    }
    air+=day*(veil-.5)*(.026+.065*fog+.056*rain);
    if(flash>0.){
        float cone=max(0.,dot(ray,strike_dir));
        air+=vec3(.51,.63,.95)*flash*(.105+.59*pow(cone,6.)+.38*pow(cone,62.))*(.73+.43*veil);
    }
    // Composite the shadow behind the air column. Sky, moonlight and
    // lightning retain their own lighting. Use world coordinates even
    // through the glass and in the mirrored camera.
    float shade=0.;
    if(depth>.000001 && sun_dir.y>0. && opacity<.999){
        vec2 ground=CAMERA_POSITION_WORLD.xz+ray.xz*range_m;
        float dark=1.-sunlight_at(ground);
        shade=.36*dark*smoothstep(.0,.23,sun_dir.y)*(.32+.68*direct);
        shade*=1.-clamp(flash,0.,1.);
    }
    float ink=shade*(1.-opacity);
    float alpha=opacity+ink;
    ALBEDO=(air*opacity+vec3(.016,.039,.068)*ink)/max(.000001,alpha);
    ALPHA=alpha;
}
