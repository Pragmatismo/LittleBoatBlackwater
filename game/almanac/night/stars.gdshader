shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform mat3 star_frame;
uniform vec4 planets[7];
uniform vec3 moon_dir;
uniform float moon_radius;
uniform float moon_power;
uniform float darkness;
uniform vec3 town;
#include "res://view/clouds.gdshaderinc"
varying vec3 tint;
void vertex(){
    vec3 dir = star_frame*VERTEX;
    float mag = UV2.x;
    if (UV2.y>=0.) {
        vec4 body = planets[int(UV2.y+.5)];
        dir = body.xyz;
        mag = body.w;
    }
    float zoom = max(1.,PROJECTION_MATRIX[1][1]*.81);
    float city = town.z*(.48+1.6*pow(max(0.,dot(dir.xz,town.xy)),3.));
    float glare = moon_power*(.95+4.*pow(max(0.,dot(dir,moon_dir)),14.));
    float limit = 6.1-8.*(1.-darkness)-city-glare-1.55*(1.-smoothstep(0.,.42,dir.y));
    limit += min(1.7,zoom*.19);
    float contrast = smoothstep(-.2,.85,limit-mag)*smoothstep(.0,.25,darkness);
    float bright = clamp(1.18-.16*mag+.029*(zoom-1.),.16,1.45);
    float mask = smoothstep(.003,.065,dir.y)*smoothstep(moon_radius,moon_radius+.0007,distance(dir,moon_dir));
    vec3 view = mat3(VIEW_MATRIX)*dir;
    vec4 clip = PROJECTION_MATRIX*vec4(view*1350.,1.);
    float radius = (2.36+2.32*bright*bright+.11*(zoom-1.))*max(.88,VIEWPORT_SIZE.y/950.);
    clip.xy += UV*radius*2.*clip.w/VIEWPORT_SIZE;
    if (view.z>=0. || contrast*mask<.002) clip=vec4(2.,2.,0.,1.);
    float through=1.;
    if (abs(clip.x)<clip.w && abs(clip.y)<clip.w) {
        vec2 sheets=layers(dir);
        through=(1.-sheets.x)*(1.-sheets.y);
        float t=cloud_start(dir.y);
        float stop=cloud_stop(dir.y);
        for(int i=0;i<48;i++){
            if (no_deck || t>stop || through<.012) break;
            float stride=t*(STEP_RATIO-1.);
            vec3 sample_p=dir*(t+.5*stride);
            vec4 field=weather_at(sample_p.xz,0.);
            if(field.r>.06) through*=extinction(mass_at(sample_p,field),stride);
            t+=stride;
        }
    }
    tint = COLOR.rgb*bright*mask*contrast*through;
    POSITION = clip;
}
void fragment(){
    float r2=dot(UV,UV);
    ALBEDO=tint*(exp(-r2*10.5)+.13*exp(-r2*3.));
    ALPHA=1.;
}
