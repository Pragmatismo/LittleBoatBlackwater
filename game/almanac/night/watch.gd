## One mesh for fixed catalogue positions. Rotate the frame once per clock
## sample. The glass searches the same J2000 vectors and seven moving points.
extends MeshInstance3D
const A = preload("res://almanac/sky.gd")
const Orbits = preload("res://almanac/night/planets.gd")
const DISC = "res://almanac/night/lroc.jpg"
const GROUPS := {
    "Ori":"Orion","UMa":"Ursa Major","UMi":"Ursa Minor","CMa":"Canis Major",
    "CMi":"Canis Minor","Gem":"Gemini","Aur":"Auriga","Cyg":"Cygnus","Leo":"Leo",
    "Lyr":"Lyra","Tau":"Taurus","Cas":"Cassiopeia","Aql":"Aquila","Per":"Perseus",
    "And":"Andromeda","Boo":"Boötes","Vir":"Virgo","Peg":"Pegasus","Sco":"Scorpius"
}
const PLOUGH := [54061,53910,58001,59774,62956,65378,67301]
const BELT := [25930,26311,26727]
var stars: Array = JSON.parse_string(FileAccess.get_file_as_string("res://almanac/night/stars.json"))
var bands := {}
var vectors := PackedVector3Array()
var clouds
var paint := ShaderMaterial.new()
var frame := Basis.IDENTITY
var orbits := Orbits.new()
var planets := []
var moon := {}
var strength := 0.
var dark := 0.
var glow := Vector3.ZERO
var last_orbit := -1
var inertial := PackedVector3Array()

static func texture_map() -> Texture2D:
    if ResourceLoader.exists(DISC): return load(DISC)
    return ImageTexture.create_from_image(Image.load_from_file(DISC))

func install(view):
    view.add_child(self)
    name = "NightWatch"
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    view.sky_paint.set_shader_parameter("lroc",texture_map())
    paint.shader = preload("res://almanac/night/stars.gdshader")
    clouds=view.clouds
    var points := PackedVector3Array()
    var corners := PackedVector2Array()
    var values := PackedVector2Array()
    var colours := PackedColorArray()
    var indices := PackedInt32Array()
    # One-degree declination strips keep the glass search local even near Polaris.
    for row in stars:
        var band := floori(row[2])
        if not bands.has(band): bands[band] = []
        bands[band].append(vectors.size())
        vectors.append(A.sphere(deg_to_rad(row[1]),deg_to_rad(row[2])))
    const QUAD := [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]
    for i in stars.size()+7:
        var index := i-stars.size()
        var tint: Color
        if index<0:
            var bv: float = stars[i][4]
            tint = Color("afceff").lerp(Color("fffaec"),smoothstep(-.35,.55,bv)).lerp(Color("ffad70"),smoothstep(.55,1.65,bv))
        else:
            tint = Color(Orbits.COLOURS[index if index<2 else index+1])
        for v in QUAD:
            points.append(vectors[i] if index<0 else Vector3.FORWARD)
            corners.append(v)
            values.append(Vector2(stars[i][3],-1) if index<0 else Vector2(0,index))
            colours.append(tint)
        for j in [0,1,2,0,2,3]: indices.append(4*i+j)
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = points
    arrays[Mesh.ARRAY_TEX_UV] = corners
    arrays[Mesh.ARRAY_TEX_UV2] = values
    arrays[Mesh.ARRAY_COLOR] = colours
    arrays[Mesh.ARRAY_INDEX] = indices
    var sky := ArrayMesh.new()
    sky.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    mesh = sky
    material_override = paint
    custom_aabb = AABB(Vector3(-15000,-15000,-15000),Vector3.ONE*30000.)

var transmission := 1.

func update_sky(view,clear:=1.):
    transmission=clear
    var clock = view.water.clock
    var site: Vector2 = clock.site
    var utc: int = clock.utc
    frame = A.horizon(utc,site)*A.precession(utc)
    moon = A.lunar(utc,site)
    # Cache the slow orbital motion in the inertial frame, never the local horizon.
    if last_orbit<0 or abs(utc-last_orbit)>=60:
        last_orbit = utc
        planets = orbits.positions(utc,site)
        inertial.clear()
        for body in planets: inertial.append(frame.transposed()*body.direction)
    var moving := PackedVector4Array()
    for i in planets.size():
        var dir := frame*inertial[i]
        planets[i].direction = dir
        moving.append(Vector4(dir.x,dir.y,dir.z,planets[i].mag))
    dark = (1.-smoothstep(-.25,-.025,clock.sun.direction.y))*transmission
    visible = dark>0.
    strength = pow(moon.lit,2.6)*smoothstep(0.,.18,moon.direction.y)*sqrt(maxf(0.,moon.direction.y))*dark
    if strength>0.: strength*=clouds.through(moon.direction)
    var town: Vector2 = Vector2(1230,2090)-view.launch.position
    glow = Vector3(town.normalized().x,town.normalized().y,1./(1.+pow(town.length()/2250.,2.))) if view.water.regional else Vector3.ZERO
    for material in [view.sky_paint,paint,view.surface,view.ground,view.lake_material]:
        if not material: continue
        material.set_shader_parameter("moon_dir",moon.direction)
        material.set_shader_parameter("moon_power",strength)
    for material in [view.sky_paint,paint]:
        material.set_shader_parameter("town",glow)
        material.set_shader_parameter("moon_radius",moon.radius)
    paint.set_shader_parameter("star_frame",frame)
    paint.set_shader_parameter("planets",moving)
    paint.set_shader_parameter("darkness",dark)
    view.sky_paint.set_shader_parameter("moon_map",moon.texture_frame)
    view.sky_paint.set_shader_parameter("moon_sun",moon.sunlight)
    view.sky_paint.set_shader_parameter("moon_lit",moon.lit)

func limit(dir: Vector3,power: float) -> float:
    var city := glow.z*(.48+1.6*pow(maxf(0.,dir.x*glow.x+dir.z*glow.y),3.))
    var glare := strength*(.95+4.*pow(maxf(0.,dir.dot(moon.direction)),14.))
    return 6.1-8.*(1.-dark)-city-glare-1.55*(1.-smoothstep(0.,.42,dir.y))+minf(1.7,power*.19)

func identify(aim: Vector3,power: float) -> String:
    if transmission<.09 or moon.is_empty() or aim.y<=.005: return ""
    var reach := deg_to_rad(2.3/power)
    if moon.direction.y>0 and aim.angle_to(moon.direction)<moon.radius+reach and moon.lit>.006:
        if clouds.through(moon.direction)<.12: return ""
        return "Moon   ·   %s   ·   %d%% lit"%[A.PHASES[roundi(moon.phase*8)%8],roundi(100.*moon.lit)]
    if dark<.07: return ""
    var cutoff := limit(aim,power)-.2
    var best := cos(reach)
    var target := aim
    var label := ""
    for obj in planets:
        var dot := aim.dot(obj.direction)
        if dot>best and obj.mag<=cutoff and obj.direction.y>.005:
            target=obj.direction
            label = obj.name+"   ·   Planet"
            best = dot
    var ray := frame.transposed()*aim
    var dec := rad_to_deg(asin(clampf(ray.z,-1.,1.)))
    for band in range(floori(dec-2.3/power),floori(dec+2.3/power)+1):
        for i in bands.get(band,[]):
            var dot := ray.dot(vectors[i])
            if dot<=best: continue
            var row: Array = stars[i]
            if row[3]>cutoff or (frame*vectors[i]).y<=.005: continue
            target=frame*vectors[i]
            var hip := int(row[0])
            var group: String = GROUPS.get(row[6],row[6])
            if hip in BELT: group = "Orion’s Belt"
            if hip in PLOUGH: group = "The Plough"
            if hip==11767: group = "The North Star"
            label = row[5] if row[5]!="" else "HIP %d"%hip
            if group!="": label += "   ·   "+group
            best = dot
    if not label.is_empty() and clouds.through(target)<.12: return ""
    return label
