uniform sampler2D sun_patch : filter_linear, repeat_disable;
uniform vec2 patch_centre;
uniform float patch_span;
float sunlight_at(vec2 world_xz){
    if(patch_span<=0.) return 1.;
    vec2 uv=(world_xz-patch_centre)/patch_span+.5;
    return textureLod(sun_patch,uv,0.).r;
}
