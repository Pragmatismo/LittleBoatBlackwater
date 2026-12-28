shader_type spatial;
render_mode unshaded;
uniform sampler2D chart : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 centre;
uniform vec2 extent;
uniform vec2 heading;
void fragment(){
    vec2 uv = UV-.5;
    vec2 at = centre+uv*extent;
    vec3 c = texture(chart,at).rgb*.81;
    vec2 grid = abs(fract(at/extent*vec2(8.,4.))-.5);
    c += vec3(.075,.094,.083)*(1.-smoothstep(.001,.016,min(grid.x,grid.y)));
    vec2 p = uv*vec2(2.,1.);
    float r = length(p);
    if(abs(r-.088)<.004) c=vec3(.94,.91,.62);
    float x = dot(heading,p);
    float y = abs(dot(vec2(-heading.y,heading.x),p));
    if(x>0. && x<.28 && y<.004) c=vec3(1.,.87,.52);
    if(x>-.052 && y<(.077-x)*.4) c=vec3(1.,.32,.065);
    ALBEDO = c;
}
