## Samphire cushions, salt grass and scattered flints. Batch by patch so
## small details around the bend cost no draw calls from the launch.
extends RefCounted

var inland := preload("res://view/inland.gd").new()
var marsh := preload("res://view/saltmarsh.gd").new()
const ShaderAsset = preload("res://view/strand.gdshader")
const PLANTS = ["315337","597534","264937","48703b","6c8038","526b3a"]
const GRASS = ["7b803e","6f833f","58683c","889059","9b8849"]
const FLINT = ["49443e","515145","343535","686455","37332f"]
const ALGAE = ["474d2b","34402b","515826","525738"]
const RES = 5 # contact samples per metre
var rng := RandomNumberGenerator.new()
var cover := FastNoiseLite.new()
var foliage := ShaderMaterial.new()
var stone := ShaderMaterial.new()
var meshes: Array[Mesh] = []
var distant: Array[Mesh] = []
var spots := {}
var contact := PackedByteArray()
var width: int
var height: int
var origin: Vector2

func install(view):
    rng.seed = 4701
    cover.seed = 308
    cover.frequency = .085
    cover.fractal_octaves = 3
    foliage.shader = ShaderAsset
    foliage.set_shader_parameter("plant",true)
    stone.shader = ShaderAsset
    view.materials.append_array([foliage,stone])
    meshes = [tuft(false),tuft(true),pebble()]
    distant = [simplified(meshes[0]),simplified(meshes[1])]
    if view.water.regional:
        marsh.install(view)
        inland.install(view)
        var blank := Image.create(1,1,false,Image.FORMAT_RG8)
        blank.fill(Color.BLACK)
        view.ground.set_shader_parameter("imprint",ImageTexture.create_from_image(blank))
        return
    var shore = view.water.margin
    width = int(shore.SIZE.x)*RES
    height = int(shore.SIZE.y)*RES
    origin = shore.START
    contact.resize(2*width*height)
    for z in range(int(origin.y),int(origin.y+shore.SIZE.y),40):
        for x in range(int(origin.x),int(origin.x+shore.SIZE.x),40):
            scatter(Vector2(x,z),view.water)
            batch(view)
    # Red hollows under stones, green contact shade below clumps.
    var imprint := Image.create_from_data(width,height,false,Image.FORMAT_RG8,contact)
    imprint.generate_mipmaps()
    view.ground.set_shader_parameter("imprint",ImageTexture.create_from_image(imprint))
    contact.clear()

# Keep the same silhouette and colours at range with a subset of blades.
func simplified(mesh: Mesh) -> Mesh:
    var data := mesh.surface_get_arrays(0)
    var indices := PackedInt32Array()
    var stride := 30 if data[Mesh.ARRAY_VERTEX].size()>200 else 12
    for i in range(0,data[Mesh.ARRAY_VERTEX].size(),stride):
        indices.append_array(PackedInt32Array([i,i+1,i+2]))
    data[Mesh.ARRAY_INDEX]=indices
    var sparse := ArrayMesh.new()
    sparse.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
    sparse.surface_set_material(0,foliage)
    return sparse

func point(st: SurfaceTool, p: Vector3, light: float, normal:=Vector3.UP):
    st.set_color(Color(light,light,light))
    st.set_normal(normal)
    st.add_vertex(p)

func tuft(grass: bool) -> Mesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    # A dark skirt closes the bottom of the samphire. Looser, taller salt grass.
    var count := 24 if grass else 48
    for i in count:
        var r := sqrt(rng.randf())
        var axis := Vector3.RIGHT.rotated(Vector3.UP,i*2.39996)
        var stem := axis*r*.70
        var spread := axis*.25*r+Vector3(.18 if grass else .04,0,0)
        var across := Vector3.RIGHT.rotated(Vector3.UP,rng.randf()*TAU)*(.082 if grass else .15)
        var h := rng.randf_range(.68,1.13)*(1.-.43*r*r)
        var top := stem+spread+Vector3.UP*h
        var light := rng.randf_range(.72,1.33)
        var n := (Vector3.UP+axis*.72).normalized()
        point(st,stem-across-Vector3.UP*.26,.36,n)
        point(st,stem+across-Vector3.UP*.26,.44,n)
        point(st,top,light,n)
        if not grass and i<18:
            var l := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/18.)
            var u := l.rotated(Vector3.UP,TAU/18.)
            point(st,l*.68-Vector3.UP*.31,.44,n)
            point(st,u*.68-Vector3.UP*.31,.40,n)
            point(st,Vector3.UP*.79,.84,n)
        # Pairs of side shoots give glasswort a softer, branched outline.
        if not grass:
            var elbow := stem.lerp(top,.36)
            for sign_x in [-1,1]:
                point(st,elbow-across*.52,.51,n)
                point(st,elbow+across*.52,.57,n)
                point(st,top+across*sign_x-Vector3.UP*.15,light*.93,n)
    st.set_material(foliage)
    return st.commit()

func pebble() -> Mesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var ring := PackedVector3Array()
    for i in 8:
        var p := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/8)*rng.randf_range(.82,1.08)
        ring.append(p+Vector3.UP*rng.randf_range(-.22,.11))
    for i in 8:
        var a := ring[i]
        var b := ring[(i+1)%8]
        var c := a*.61+Vector3.UP*.83
        var d := b*.61+Vector3.UP*.83
        for v in [a,b,c,c,b,d,c,d,Vector3(.06,1.,.14),b,a,Vector3.DOWN]:
            point(st,v,.51+v.y*.48,v.normalized())
    st.set_material(stone)
    return st.commit()

func mark(p: Vector2, radius: float, layer: int):
    var q := (p-origin)*RES-Vector2.ONE*.5
    var r := maxf(1.4,radius*RES)
    for y in range(maxi(0,floori(q.y-r)),mini(height,ceili(q.y+r))):
        for x in range(maxi(0,floori(q.x-r)),mini(width,ceili(q.x+r))):
            var k := (y*width+x)*2+layer
            var f := 1.-q.distance_squared_to(Vector2(x,y))/(r*r)
            contact[k]=maxi(contact[k],int(f*255))

func scatter(tile: Vector2, water):
    for i in 330:
        var centre := tile+Vector2(rng.randf(),rng.randf())*40
        var base: float = water.bottom(centre)
        if base<-.94 or base>2.78: continue
        var colony := cover.get_noise_2dv(centre)
        var plants := base>.29 and i<277
        if plants and water.regional and (marsh.cell(centre)!=0 or inland.cell(centre)!=0): continue
        if plants and colony<-.22: continue
        if not plants and (base>1.1 or i%3==0): continue
        var kind := (1 if rng.randf()<.46 else 0) if plants else 2
        var colors: Array = GRASS if kind==1 else PLANTS
        if not plants:
            colors = ALGAE if base>-.17 and rng.randf()<.53 else FLINT
        var paint := Color(colors[rng.randi()%colors.size()])
        var radius := rng.randf_range(.56,1.16) if plants else rng.randf_range(.09,.37)
        var count := rng.randi_range(5,11) if plants else rng.randi_range(2,6)
        for j in count:
            var t := float(j)/count
            var p := centre+Vector2.RIGHT.rotated(j*2.4)*radius*sqrt(t)*2.55*Vector2(1.36,.79)
            var h: float = water.bottom(p)
            if water.regional and preload("res://fleet/hard.gd").contains(p): continue
            if plants and water.regional and (marsh.cell(p)!=0 or inland.cell(p)!=0): continue
            if plants and (h<.28 or absf(h-base)>.38): continue
            var scale := radius*rng.randf_range(.78,1.18)*(1.-.65*t)
            var y := scale*rng.randf_range(.48,.88)
            if kind==1: y*=1.21
            if kind==2: y*=.64
            var size := Vector3(scale,y,scale*rng.randf_range(.56,1.))
            var pose := Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled_local(size),Vector3(p.x,h-.022,p.y))
            var tint := paint*rng.randf_range(.81,1.22)
            if not spots.has(kind): spots[kind]=[]
            spots[kind].append([pose,tint])
            if j<4 and width>0:
                var offset := Vector2(-.29,.14)*y if plants else Vector2.ZERO
                mark(p+offset,scale*(1.44 if plants else 2.25),1 if plants else 0)

func batch(view):
    for kind in spots:
        if kind==2:
            section(view,spots[kind],meshes[kind],0,100)
        else:
            section(view,spots[kind],meshes[kind],0,78)
            section(view,spots[kind],distant[kind],78,182)
    spots.clear()

func section(view, list: Array, mesh: Mesh, near_m: float, far_m: float):
    var group := MultiMesh.new()
    group.transform_format = MultiMesh.TRANSFORM_3D
    group.use_colors = true
    group.mesh = mesh
    group.instance_count = list.size()
    for i in list.size():
        group.set_instance_transform(i,list[i][0])
        group.set_instance_color(i,list[i][1])
    var inst := MultiMeshInstance3D.new()
    inst.multimesh = group
    inst.visibility_range_begin = near_m
    inst.visibility_range_end = far_m
    inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    view.add_child(inst)

# Reuse the Fleet clumps in a small window. Keep seeded patches fixed in the
# world. Generate at most one new cell per frame when cruising.
var patches := {}
var magnified := false
var pending: Array[Vector2i] = []
var previous := Vector2i(-999,-999)

func follow(view, p: Vector2):
    marsh.update(view)
    inland.update(view)
    foliage.set_shader_parameter("verge",inland.states[5].x)
    if magnified!=view.aboard.binoculars:
        magnified = view.aboard.binoculars
        for patch in patches.values():
            if patch.has_meta("colony_start"): focus_plants(patch)
    var cell := Vector2i((p/40.).floor())
    if cell!=previous:
        previous=cell
        pending.clear()
        for key: Vector2i in patches.keys():
            if key.distance_squared_to(cell)>30:
                patches[key].queue_free()
                patches.erase(key)
        for z in range(-5,6):
            for x in range(-5,6):
                var key := cell+Vector2i(x,z)
                if x*x+z*z<=25 and not patches.has(key): pending.append(key)
        pending.sort_custom(func(a,b):return a.distance_squared_to(cell)>b.distance_squared_to(cell))
    if pending.is_empty(): return
    var key: Vector2i = pending.pop_back()
    var group := Node3D.new()
    view.add_child(group)
    patches[key]=group
    rng.seed=hash(key)
    scatter(Vector2(key)*40,view.water)
    batch(group)
    inland.scatter(group,Vector2(key)*40,view.water)
    var stands := salt_colonies(Vector2(key)*40,view.water)
    if not stands.is_empty():
        group.set_meta("colony_start",group.get_child_count())
        for k in stands:
            section(group,stands[k],marsh.close[k],0,66)
            section(group,stands[k],marsh.far[k],66,184)
        if magnified: focus_plants(group)

# Keep the same placements on both sides of the detail change.
func focus_plants(group: Node3D):
    var limit := 128. if magnified else 66.
    for i in range(group.get_meta("colony_start"),group.get_child_count(),2):
        group.get_child(i).visibility_range_end = limit
        group.get_child(i+1).visibility_range_begin = limit

func salt_colonies(tile: Vector2,water) -> Dictionary:
    var stands := {}
    for z in 10:
        for x in 10:
            var origin_m := tile+Vector2(x,z)*4.
            var code := marsh.cell(origin_m)
            var k := (code&7)-1
            if k<0 or k>=6: continue
            var density := (code>>3)/31.
            rng.seed = hash(Vector2i(origin_m))
            for i in ceili(4.*density):
                var centre := origin_m+Vector2(rng.randf(),rng.randf())*4.
                var phase := rng.randf()*TAU
                for j in 5:
                    var p := centre+Vector2.from_angle(phase+j*2.4)*sqrt(j)*.43
                    if (marsh.cell(p)&7)!=k+1: continue
                    var h: float = water.bottom(p)
                    if h<.7 or h>2.92 or water.margin.blocks(p) or preload("res://fleet/hard.gd").contains(p): continue
                    var radius: float = marsh.WIDTH[k]*rng.randf_range(.87,1.57)
                    var height_m: float = marsh.HEIGHT[k]*rng.randf_range(.74,1.23)
                    var size := Vector3(radius,height_m,radius*rng.randf_range(.73,1.))
                    var pose := Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled_local(size),Vector3(p.x,h-.018,p.y))
                    if not stands.has(k): stands[k]=[]
                    stands[k].append([pose,Color.WHITE*rng.randf_range(.73,1.)])
    return stands
