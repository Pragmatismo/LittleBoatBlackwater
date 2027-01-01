// A plan view of daylight over the local reach. Use the actual sky march,
// including its logarithmic spacing, texture coordinates and optical depth.
shader_type canvas_item;
render_mode unshaded, blend_disabled;
#include "res://view/clouds.gdshaderinc"
uniform vec3 sun_dir;
uniform vec2 centre_offset;
uniform float span_km;
void fragment(){
    vec2 ground=(UV-.5)*span_km+centre_offset;
    float beam=1.;
    if (!no_deck && sun_dir.y>0.){
        float t=cloud_start(sun_dir.y);
        float end_ray=cloud_stop(sun_dir.y);
        for(int i=0;i<48;i++){
            if(t>=end_ray || beam<.012) break;
            float stride=t*(STEP_RATIO-1.);
            vec3 p=sun_dir*(t+.5*stride);
            p.xz+=ground;
            vec4 field=weather_at(p.xz,0.);
            if(field.r>.06){
                float mass=mass_at(p,field);
                if(mass>.001) beam*=extinction(mass,stride);
            }
            t*=STEP_RATIO;
        }
    }
    vec2 slope=sun_dir.xz/max(.09,sun_dir.y);
    float mid=weather_at(ground+slope*bases.y,0.).g;
    float high=weather_at(ground+slope*bases.z,0.).b;
    vec2 wet=weather_at(ground,.5).rg;
    float veil=(1.-.78*mid)*(1.-.32*high)*(1.-.90*wet.g)/(1.+6.*wet.x*wet.x);
    COLOR=vec4(beam*veil,beam,veil,1.);
}
