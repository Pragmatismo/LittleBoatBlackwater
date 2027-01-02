## Local metres, +Y up. Six colony meshes shared by all regional tiles.
extends RefCounted

const Civil = preload("res://almanac/sky.gd")
const Paint = preload("res://view/strand.gdshader")
const NAMES = ["Annual glasswort","Common cord-grass","Common saltmarsh-grass","Sea purslane","Common sea-lavender","Sea aster"]
const LEAF = ["86a43c","859346","809144","829875","527148","6d893f"]
const BLOOM = ["b18d42","ad925d","baa566","b7a05b","af85ce","ac93db"]
const HEIGHT = [.24,.76,.29,.47,.43,.56]
const WIDTH = [.29,.41,.48,.51,.38,.34]
var materials: Array[ShaderMaterial] = []
var close: Array[Mesh] = []
var far: Array[Mesh] = []
var cells: PackedByteArray
var curves: Dictionary
var date_id := -1
var rng := RandomNumberGenerator.new()
var st: SurfaceTool
var states: Array[Vector4] = []

func install(view):
    curves = JSON.parse_string(FileAccess.get_file_as_string("res://book/flora.json"))
    cells = view.water.margin.unpack("flora")
    var canopy := Image.create_from_data(1500,1000,false,Image.FORMAT_RGBA8,view.water.margin.unpack("canopy"))
    canopy.generate_mipmaps()
    view.ground.set_shader_parameter("canopy",ImageTexture.create_from_image(canopy))
    for k in 6:
        var mat := ShaderMaterial.new()
        mat.shader = Paint
        mat.set_shader_parameter("plant",true)
        mat.set_shader_parameter("species",k+1)
        mat.set_shader_parameter("leaf",Color(LEAF[k]))
        mat.set_shader_parameter("petal",Color(BLOOM[k]))
        materials.append(mat)
        view.materials.append(mat)
        close.append(model(k,false))
        far.append(model(k,true))
    season(view.water.clock.date,view.ground)

static func sample_curve(curve: String,at: Dictionary) -> float:
    var i: int = at.month-1
    var f: float = (at.day-.5)/Civil.last_day(at.year,at.month)-.5
    var j := posmod(i+int(signf(f)),12)
    return lerpf(float(curve[i]),float(curve[j]),absf(f))/3.

func season(at: Dictionary,ground: ShaderMaterial):
    if at.midnight==date_id: return
    date_id = at.midnight
    states.clear()
    for k in 6:
        var state := Vector4.ZERO
        for c in 4:
            var curve: String = curves[NAMES[k]][c]
            state[c] = sample_curve(curve,at)
        states.append(state)
        materials[k].set_shader_parameter("growth",state)
    var red := "000000013300"
    var blush := sample_curve(red,at)
    materials[0].set_shader_parameter("blush",blush)
    ground.set_shader_parameter("marsh_season",Vector4(states[0].x,blush,states[2].x,(states[4].y+states[5].y)*.5))

func update(view):
    season(view.water.clock.date,view.ground)
    for mat in materials:
        mat.set_shader_parameter("clock",view.clock)
        mat.set_shader_parameter("breeze",view.launch.air)

func cell(p: Vector2) -> int:
    if p.x<0 or p.y<0 or p.x>=12000 or p.y>=8000: return 7
    return cells[floori(p.y*.25)*3000+floori(p.x*.25)]

# UV.x distinguishes foliage, flower, seed and the aster's gold disc.
func vertex(p: Vector3, part: int):
    st.set_uv(Vector2(part,0))
    st.set_normal((Vector3.UP+p*.6).normalized())
    var light := clampf(.35+p.y*.77,.27,1.14)
    st.set_color(Color(light,light,light))
    st.add_vertex(p)

func strip(a: Vector3,b: Vector3,side: Vector3,taper:=.1,part:=0):
    vertex(a-side,part)
    vertex(a+side,part)
    vertex(b-side*taper,part)
    vertex(b-side*taper,part)
    vertex(a+side,part)
    vertex(b+side*taper,part)

func model(k: int,sparse: bool) -> Mesh:
    rng.seed = 229+k
    st = SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var count: int = [10,24,22,12,7,7][k]
    for n in (5 if sparse else count):
        var ray := Vector3.RIGHT.rotated(Vector3.UP,2.4*n)
        var side := ray.cross(Vector3.UP)
        var r := sqrt(rng.randf())
        var h := rng.randf_range(.76,1.12)*(1.-.37*r*r)
        var foot := ray*r*.44-Vector3.UP*.12
        var top := ray*r*.91+Vector3.UP*h
        var wide := 2.6 if sparse else 1.
        match k:
            0: # Fleshy forks with narrow joints.
                strip(foot,top,side*.067*wide,.46)
                if sparse: continue
                for j in 4:
                    var a := foot.lerp(top,.36+j*.115)
                    var b := a+side*(.18 if j%2 else -.18)+Vector3.UP*.26
                    strip(a,b,ray*.041,.71)
                    strip(a.lerp(b,.65),b+Vector3.UP*.064,side*.038,.47)
            1,2: # Upright cord-grass and a shorter, splayed turf.
                var knee := foot.lerp(top,.58)+Vector3.UP*.16
                if k==2: top.y *= .71
                var edge := side*(.056 if k==1 else .043)*wide
                strip(foot,knee,edge,.76)
                strip(knee,top,edge*.76)
                if n%5==0:
                    var tip := knee+Vector3.UP*.42
                    strip(knee,tip,side*.014,.55)
                    strip(tip-Vector3.UP*.19,tip,side*.032,.28,1)
                    strip(tip-Vector3.UP*.16,tip+ray*.06,ray*.026,.31,2)
            3: # Woody cushion with pairs of fleshy, silver leaves.
                strip(foot,top,side*.12*wide,.7)
                if sparse: continue
                for j in 5:
                    var a := foot.lerp(top,.38+j*.127)
                    var b := a+side*(.24 if j%2 else -.24)+Vector3.UP*.083
                    strip(a,b,ray*.084,.48)
                    strip(a,b,Vector3.UP*.044,.5)
            4,5:
                strip(foot,foot+ray*.49+Vector3.UP*.43,side*.12*wide,.28)
                strip(foot,top,side*.022*wide,.62)
                for j in (1 if sparse else 3):
                    var a := foot.lerp(top,.66+.13*j)
                    var b := top+side*(j-1)*.21-Vector3.UP*.073*absf(j-1)
                    strip(a,b,ray*.013,.53)
                    if k==4:
                        strip(b-Vector3.UP*.14,b+ray*.12,side*.082*wide,.32,1)
                        strip(b-Vector3.UP*.12,b-side*.11,ray*.063*wide,.38,1)
                    else:
                        var tilt := (ray+Vector3.UP).normalized()
                        for m in (2 if sparse else 6):
                            var axis := side.rotated(tilt,TAU*m/6.)
                            strip(b,b+axis*.092,axis.cross(tilt)*.026*wide,.65,1)
                        strip(b-side*.042+tilt*.01,b+side*.042+tilt*.01,tilt.cross(side)*.037,.97,3)
                    strip(b-Vector3.UP*.063,b+Vector3.UP*.058,side*.049,.62,2)
    st.set_material(materials[k])
    return st.commit()
