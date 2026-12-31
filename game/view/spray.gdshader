shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform mat4 to_hull;
uniform float light;
uniform float tide;
varying vec3 world;
varying vec4 style;

vec3 scatter(float id){
    vec3 h=fract(id*vec3(.1031,.1030,.0973));
    h+=dot(h,h.yzx+33.33);
    return fract((h.xxy+h.yzz)*h.zyx);
}

void vertex(){
    float id=VERTEX.z;
    float amount=MODEL_MATRIX[0].x;
    float seed=MODEL_MATRIX[1].y;
    float age=INSTANCE_CUSTOM.w;
    vec3 rnd=scatter(id+seed*119.);
    vec3 vel=INSTANCE_CUSTOM.xyz;
    vec3 centre=MODEL_MATRIX[3].xyz;
    vec3 spread=(rnd-.5)*vec3(1.34,1.12,1.34)*amount;
    centre+=spread*(age+.065);
    vec3 ray=normalize(CAMERA_POSITION_WORLD-centre);
    vec3 right=cross(ray,vel+spread);
    right=length(right)<.01 ? INV_VIEW_MATRIX[0].xyz : normalize(right);
    vec3 along=cross(right,ray);
    float mist=1.-step(3.,id);
    float diameter=mix(.005+.014*rnd.y*rnd.y,.18+age*.56,mist)*amount;
    float stretch=mix(.0048*min(length(vel),10.),.14*amount,mist);
    world=centre+right*VERTEX.x*diameter+along*VERTEX.y*(diameter+stretch);
    float fade=(1.-smoothstep(.58,1.44,age))*smoothstep(.22,.94,length(CAMERA_POSITION_WORLD-world));
    style=vec4(mist,rnd.x,age,fade*amount);
    POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);
}

void fragment(){
    vec3 q=(to_hull*vec4(world,1.)).xyz;
    if(abs(q.x)<1.05 && q.z> -2.39 && q.z<.58 && q.y<1.58) discard;
    vec2 d=UV*2.-1.;
    float r2=dot(d,d);
    float core=1.-smoothstep(.05,1.,r2);
    // A bright lip on one edge of the larger, translucent drops.
    float alpha=(.49+.27*smoothstep(-.55,.28,d.x))*core;
    if(style.x>.5){
        vec2 uv=UV*.165+vec2(style.y,.05*style.z);
        float cloud=texture(grain,uv).r+.33*texture(grain,uv*3.7).r;
        alpha=.24*core*smoothstep(.38,.89,cloud-.18*r2);
    }
    ALBEDO=mix(vec3(.17,.22,.31),vec3(.91,.975,1.),light)*(.82+.31*style.y);
    ALPHA=alpha*style.w*smoothstep(-.065,.075,world.y-tide);
}
