shader_type spatial;
render_mode cull_disabled;
uniform float waterline;
varying float elevation;
varying flat int style;

const int BRICK = 1;
const int BOARD = 2;
const int SHED = 3;
const int VAN = 4;
const int HUT = 5;
const int INN = 6;
const int CLUB = 7;
const int TILE = 8;
const int METAL = 9;
const int TRIM = 10;
const int LOFT = 11;
const int MANOR = 12;

void vertex() {
    elevation = (MODEL_MATRIX*vec4(VERTEX,1.)).y;
    style = int(round(COLOR.a*16.));
}

// All distances are in metres. Soften the smaller details as they recede.
float rect(vec2 p, vec2 extent, float aa) {
    vec2 edge = abs(p)-extent;
    return 1.-smoothstep(-aa,aa,max(edge.x,edge.y));
}

float courses(vec2 p, vec2 scale, float aa) {
    vec2 cell = p/scale;
    cell.x += .5*mod(floor(cell.y),2.);
    vec2 st = fract(cell);
    float bed = smoothstep(.78,1.,st.y)+.48*smoothstep(.88,1.,st.x);
    float tone = fract(dot(floor(cell),vec2(.329,.721)));
    return (tone-.5-bed)*(1.-smoothstep(.012,.10,aa));
}

void fragment() {
    if (CAMERA_POSITION_WORLD.y<waterline && elevation<waterline) discard;
    if (!FRONT_FACING) NORMAL = -NORMAL;
    vec3 col = COLOR.rgb;
    float aa = clamp(max(fwidth(UV.x),fwidth(UV.y))*.52,.006,1.6);
    float fine = 1.-smoothstep(.035,.19,aa);
    float glass = 0.;
    vec3 ivory = vec3(.86,.815,.69);
    vec3 tar = vec3(.13,.17,.17);
    if (style==METAL || style==TILE) {
        float grain = style==TILE ? courses(UV,vec2(.32,.21),aa) :
            (sin(UV.x*31.)*.44-smoothstep(.92,1.,fract(UV.x*.83)))*fine;
        col *= .88+.22*grain;
        col *= .69+.31*smoothstep(0.,.36,UV.y);
    } else if (style!=TRIM) {
        float w = UV2.x;
        float height = abs(UV2.y);
        float y = UV.y;
        float edge = w*.5-abs(UV.x);
        bool shed = style==SHED;
        bool hut = style==HUT;
        bool van = style==VAN;
        bool door_side = style==INN || hut;
        if ((style==INN && y<height*.49) || (style==MANOR && y<height*.5)) {
            col = vec3(.52,.29,.205)*(1.+.16*courses(UV,vec2(.26,.11),aa));
        } else if (style==BRICK) {
            col *= 1.+.16*courses(UV,vec2(.26,.11),aa);
        } else if (style!=0 && style!=INN) {
            float groove = fract((shed ? UV.x : y)*5.8);
            col *= 1.-fine*(.18*smoothstep(.72,1.,groove)+.07*(1.-groove));
            if (!shed) col = mix(col,ivory,.85*(1.-smoothstep(.08,.12+aa,edge)));
        }
        if (style==MANOR) col = mix(col,ivory,1.-smoothstep(.09,.14+aa,abs(y-height*.5)));
        // The shadow under the projecting roof and a damp masonry plinth.
        col *= .80+.20*smoothstep(0.,.58,abs(height-y));
        col *= .69+.31*smoothstep(-.1,1.24,y);
        col = mix(col,van ? tar : vec3(.28,.24,.21),1.-smoothstep(.22,.32+aa,y));
        float bays = max(1.,round(w/(shed ? 5.7 : 3.27)));
        if (hut) bays = 2.;
        if (style==INN) bays = w>16. ? 5. : 3.;
        if (style==CLUB) bays = max(2.,round(w/2.45));
        float spacing = w/bays;
        if (style==MANOR && w>7. && w<8.) bays=3.;
        float floors = style==MANOR ? 2. : max(1.,round(height/3.));
        float level = height/floors;
        float row = clamp(floor(y/level),0.,floors-1.);
        float index = floor((UV.x+w*.5)/spacing);
        float x = UV.x+w*.5-(index+.5)*spacing;
        float seed = fract(index*.354+row*.573+w*.135+height*.65);
        bool door = UV2.y>0. && row==0. && index==floor(bays*.5) && (bays>=2. || style==LOFT)
            && (door_side || style!=CLUB);
        vec2 size = vec2(min(spacing*.305,van ? .96 : .67),min(level*.245,.83));
        vec2 p = vec2(x,y-level*(row+.54));
        if (style==CLUB || (van && w<6.) || (style==INN && row==0.)) size.x=spacing*.395;
        if (style==LOFT) {
            size = vec2(min(.54,spacing*.28),.39);
            p.y = y-1.55;
        }
        if (door) {
            p.y = y-1.19;
            size = vec2(min(spacing*.32,.61),1.14);
        }
        if (shed) {
            door = index==floor(bays*.5) || (bays>=4. && index==floor(bays*.5)-1.);
            size = vec2(spacing*.39,door ? height*.40 : height*.098);
            p.y = y-(door ? height*.407 : height*.68);
            col *= 1.-.27*(1.-smoothstep(.06,.15+aa,spacing*.5-abs(x)));
        }
        float frame = rect(p,size+vec2(.105),aa);
        float inside = rect(p,size,aa);
        vec3 trim = shed ? tar : ivory;
        col = mix(col,col*.54,rect(p+vec2(-.05,.1),size+vec2(.17),aa));
        col = mix(col,trim,frame);
        if (door) {
            vec3 paint = seed>.58 ? vec3(.38,.17,.12) : vec3(.11,.24,.235);
            if (style==INN) paint=vec3(.12,.24,.18);
            if (shed) paint = COLOR.rgb*.62;
            col = mix(col,paint*(.86+.14*fract((shed ? y : x)*6.)*fine),inside);
            if (!shed) {
                p.y-=.49;
                size *= vec2(.63,.29);
                inside = rect(p,size,aa);
            } else inside=0.;
        } else {
            col = mix(col,trim,rect(p+vec2(0.,size.y+.11),vec2(size.x+.19,.074),aa));
        }
        float bar = rect(p,vec2(.036,size.y),aa)+rect(p-vec2(0.,.087),vec2(size.x,.04),aa);
        glass = inside*(1.-clamp(bar,0.,1.)*fine);
        vec3 pane = mix(vec3(.085,.128,.15),vec3(.28,.385,.425),smoothstep(-.75,.9,p.y));
        if (seed>.84 && !shed) pane=mix(pane,vec3(.79,.545,.265),.69);
        pane += .065*max(0.,dot(NORMAL,VIEW));
        col = mix(col,trim,inside);
        col = mix(col,pane,glass);
        col *= .94;
    }
    ALBEDO = col;
    ROUGHNESS = mix(.9,.27,glass);
    SPECULAR = mix(.16,.36,glass);
}
