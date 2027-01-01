## One draw per flock. Each instance is a small patch of 3-D birds with
## separate wing phases. Local positions also serve the telescope picker.
extends MultiMeshInstance3D
const Flight = preload("res://birds/flock.gd")
const MATERIAL = preload("res://birds/flock.gdshader")
var flight
var offsets := PackedVector3Array()
var centres := PackedVector3Array()
var serials := PackedInt32Array()
var ink: ShaderMaterial
var mesh_builder := SurfaceTool.new()
var local := Vector3.ZERO
var seed_phase := 0.

func _init(id: String,water):
    flight = Flight.new(id,water)
    name = id.capitalize()+"Flight"
    cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    multimesh = MultiMesh.new()
    multimesh.transform_format = MultiMesh.TRANSFORM_3D
    multimesh.use_custom_data = true
    multimesh.mesh = flock_mesh(id=="knot")
    multimesh.instance_count = Flight.LIMIT
    multimesh.visible_instance_count = 0
    multimesh.custom_aabb = AABB(Vector3(flight.centre.x-530.,-10.,flight.centre.y-530.),Vector3(1060,180,1060))
    ink = ShaderMaterial.new()
    ink.shader = MATERIAL
    ink.set_shader_parameter("wader",id=="knot")
    material_override = ink

func facet(a: Vector3,b: Vector3,c: Vector3):
    mesh_builder.set_normal((b-a).cross(c-a).normalized())
    mesh_builder.set_uv(Vector2(local.x,local.z))
    mesh_builder.set_uv2(Vector2(local.y,seed_phase))
    mesh_builder.add_vertex(a)
    mesh_builder.add_vertex(c)
    mesh_builder.add_vertex(b)

func flock_mesh(wader: bool) -> ArrayMesh:
    mesh_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
    var rng := RandomNumberGenerator.new()
    rng.seed = 9811
    for n in Flight.SECTION:
        var p := Vector2.from_angle(n*2.399963)*sqrt((n+.35)/Flight.SECTION)
        local = Vector3(p.x,rng.randf_range(-.94,.94),p.y)
        offsets.append(local)
        seed_phase = rng.randf()*TAU
        var nose := Vector3(.14 if wader else .113,.013,0.)
        var tail := Vector3(-.136 if wader else -.107,.006,0.)
        var back := Vector3(.026,.039,0.)
        var breast := Vector3(.018,-.037,0.)
        for side in [-1.,1.]:
            var shoulder := Vector3(.042,.003,.035*side)
            var elbow := Vector3(.052,.025,.119*side)
            var tip := Vector3(-.082,.008,(.252 if wader else .198)*side)
            var trailing := Vector3(-.061,.007,.138*side)
            facet(nose,back,shoulder)
            facet(nose,shoulder,breast)
            facet(back,tail,shoulder)
            facet(tail,breast,shoulder)
            facet(back,elbow,trailing)
            facet(back,trailing,tail)
            facet(elbow,tip,trailing)
    return mesh_builder.commit()

func update(water,viewer: Vector2):
    flight.update(water,viewer)
    centres.clear()
    serials.clear()
    if flight.sections>0:
        ink.set_shader_parameter("beat_clock",fposmod(flight.seconds,120.))
        for i in flight.sections:
            var volume: Vector3 = flight.spread[i]
            if volume==Vector3.ZERO: continue
            var frame: Transform3D = flight.frames[i]
            var n := centres.size()
            multimesh.set_instance_transform(n,frame)
            multimesh.set_instance_custom_data(n,Color(volume.x,volume.y,volume.z,flight.rhythm[i]))
            centres.append(frame.origin)
            serials.append(i)
    multimesh.visible_instance_count = centres.size()

func identify(wildlife,view,max_range: float,threshold: float,closest: float) -> float:
    var camera: Camera3D = view.camera
    var look := -camera.basis.z
    var subject := Vector3.ZERO
    var selected := -1
    for n in centres.size():
        var ray := centres[n]-camera.position
        var along := ray.dot(look)
        if along<=0. or along>max_range+18.: continue
        var i := serials[n]
        var extent: Vector3 = flight.spread[i]
        var radius := extent.length()+along*threshold*.067+.2
        if (ray-look*along).length_squared()>radius*radius: continue
        var frame: Transform3D = flight.frames[i]
        for delta in offsets:
            var at := frame*(delta*extent)
            var v := at-camera.position
            var z := v.dot(look)
            if z<.1 or z>max_range: continue
            var miss := (v-look*z).length()
            if miss>.16+z*threshold*.067 or miss/z>=closest: continue
            closest = miss/z
            subject = at
            selected = i
    if selected<0: return INF
    var eye: Vector3 = view.aboard.eye()
    if AABB(Vector3(-1.,1.52,-1.62),Vector3(2.,.09,2.1)).intersects_segment(eye,view.boat.to_local(subject))!=null: return INF
    if not wildlife.exposed(camera.position,subject): return INF
    var id: String = flight.key
    var reach = wildlife.reach
    var data: Dictionary = reach.species[id]
    var action: String = flight.stage
    if flight.reacting[selected]: action = "evade"
    elif id=="knot" and flight.spread[selected].y==0.:
        action = "roost" if subject.y>flight.shelf+.6 else "probe"
    var position := Vector2(subject.x,subject.z)
    wildlife.sighting = {"individual":"","flock":id,"species":id,"name":data.name,
        "plumage":"","dress":"Flock","action":action,"caption":data.verbs[action],
        "page":int(data.page),"month":reach.water.clock.date.month,"utc":reach.water.clock.utc,
        "minute":reach.water.minutes,"position":subject,"place":reach.water.margin.area(position)}
    wildlife.last_seen = id
    return closest
