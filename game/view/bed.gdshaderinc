uniform sampler2D height_grid : filter_linear, repeat_disable;
uniform sampler2D shore_grid : filter_linear, repeat_disable;
uniform vec2 shore_start;
uniform float shore_step;
uniform bool regional = false;

float bottom_at(vec2 p){
    vec2 cell = (p-shore_start)/shore_step;
    vec2 dims = vec2(textureSize(shore_grid,0));
    if(all(greaterThanEqual(cell,vec2(0.))) && all(lessThan(cell,dims-1.))){
        return textureLod(shore_grid,(cell+.5)/dims,0.).r;
    }
    if(regional) return textureLod(height_grid,p/vec2(12000.,8000.),0.).r;
    return textureLod(height_grid,((p+vec2(600.,420.))/20.+.5)/vec2(81.,45.),0.).r;
}
