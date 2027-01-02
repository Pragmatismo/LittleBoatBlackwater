## Calendar-driven regional trees, hedges and verges. All dimensions in metres.
extends RefCounted

const Salt = preload("res://view/saltmarsh.gd")
const Paint = preload("res://view/inland.gdshader")
const NAMES = ["Pedunculate oak","Willow","Blackthorn","Hawthorn","Red fescue","Cock’s-foot","Wild carrot","Common reed"]
const GREEN = ["536b33","80965c","53622e","526e33","87934e","728544","68803f","88944c"]
const FALL = ["bf7224","d3b74b","b27d30","a75629"]
const FRUIT = ["806137","ac945b","39374e","bf3826","ad945b","bc995a","89673e","c49b66"]
const BLOOM = ["958345","bdb280","f5ede2","f4e7d4","c6b174","b3a476","fff6d9","83644e"]
const HEIGHT = [1.,1.,2.4,2.85,.32,.65,.83,1.85]
const WIDTH = [1.,1.,3.1,3.35,.53,.46,.36,.59]
var cells: PackedByteArray
var trees := {}
var curves: Dictionary
var materials: Array[ShaderMaterial] = []
var models: Array[Mesh] = []
var states: Array[Vector4] = []
var day := -1
var st: SurfaceTool
var rng := RandomNumberGenerator.new()

func register(p: Vector3,h: float):
    # Use a separate seed so changes in foliage never move the town's props.
    rng.seed = hash(p)
    var k := 1 if p.y<3.1 and rng.randf()<.58 else 0
    var key := Vector3i(floori(p.x/384),k,floori(p.z/384))
    if not trees.has(key): trees[key] = []
    var width := h*rng.randf_range(.81,1.15)
    var axes := Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(width,h,width))
    trees[key].append(Transform3D(axes,p))

func install(view):
    cells = view.water.margin.unpack("inland")
    curves = JSON.parse_string(FileAccess.get_file_as_string("res://book/inland.json"))
    for k in NAMES.size():
        var mat := ShaderMaterial.new()
        mat.shader = Paint
        mat.set_shader_parameter("summer",Color(GREEN[k]))
        mat.set_shader_parameter("fruit",Color(FRUIT[k]))
        mat.set_shader_parameter("bloom",Color(BLOOM[k]))
        mat.set_shader_parameter("woody",k<4)
        mat.set_shader_parameter("reed",k==7)
        if k<4: mat.set_shader_parameter("autumn",Color(FALL[k]))
        materials.append(mat)
        view.materials.append(mat)
        models.append(model(k))
    for key in trees: batch(view,key.y,trees[key],0.)
    trees.clear()
    season(view.water.clock.date,view.ground)

func season(at: Dictionary,ground: ShaderMaterial):
    if day==at.midnight: return
    day = at.midnight
    var spring := Salt.sample_curve("001332000000",at)
    var autumn := Salt.sample_curve("000000001330",at)
    states.clear()
    for k in NAMES.size():
        var growth := Vector4.ZERO
        for c in 4: growth[c] = Salt.sample_curve(curves[NAMES[k]][c],at)
        states.append(growth)
        materials[k].set_shader_parameter("growth",growth)
        materials[k].set_shader_parameter("fall",autumn)
        materials[k].set_shader_parameter("flush",spring)
    ground.set_shader_parameter("meadow",Vector4(states[4].x,states[5].w,spring,Salt.sample_curve("000001232000",at)))

func update(view):
    season(view.water.clock.date,view.ground)
    for mat in materials:
        mat.set_shader_parameter("clock",view.clock)
        mat.set_shader_parameter("breeze",view.launch.air)

func batch(parent,k: int,poses: Array,distance: float):
    var group := MultiMesh.new()
    group.transform_format = MultiMesh.TRANSFORM_3D
    group.mesh = models[k]
    group.instance_count = poses.size()
    for i in poses.size(): group.set_instance_transform(i,poses[i])
    var node := MultiMeshInstance3D.new()
    node.multimesh = group
    node.visibility_range_end = distance
    node.extra_cull_margin = 1.
    if k>=2: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(node)

func cell(p: Vector2) -> int:
    if p.x<0 or p.y<0 or p.x>=12000 or p.y>=8000: return 0
    return cells[int(p.y/4.)*3000+int(p.x/4.)]

func scatter(parent: Node3D,tile: Vector2,water):
    var stands := {}
    for z in 10:
        for x in 10:
            var a := tile+Vector2(x,z)*4.
            var k := cell(a)-1
            if k<2: continue
            rng.seed = hash(Vector2i(a))
            var count := 3 if k<4 else (15 if k==7 else 9)
            for n in count:
                var p := a+Vector2(rng.randf(),rng.randf())*3.6+Vector2(.2,.2)
                var y: float = water.bottom(p)
                if y<1.6 or water.margin.blocks(p) or preload("res://fleet/hard.gd").contains(p): continue
                var size: float = rng.randf_range(.65,1.17)
                var dims := Vector3(WIDTH[k],HEIGHT[k],WIDTH[k])*size
                var pose := Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled_local(dims),Vector3(p.x,y-.04,p.y))
                if not stands.has(k): stands[k] = []
                stands[k].append(pose)
    for k in stands: batch(parent,k,stands[k],181.)

# Part 0 wood, 1 leaves, 2 blossom or seed head, 3 berries.
func face(a: Vector3,b: Vector3,c: Vector3,part: int,anchor: Vector3,phase: float):
    var normal := (b-a).cross(c-a).normalized()
    for p: Vector3 in [a,b,c]:
        var shade := clampf(.48+.53*p.y+.11*phase,.3,1.)
        st.set_color(Color(shade,shade,shade,anchor.y))
        st.set_uv(Vector2(part,phase))
        st.set_uv2(Vector2(anchor.x,anchor.z))
        st.set_normal(normal)
        st.add_vertex(p)

func shoot(a: Vector3,b: Vector3,edge: Vector3,tip: float,part:=0):
    var phase := fposmod(a.x*2.41+a.z*3.13,.99)
    face(a-edge,a+edge,b-edge*tip,part,Vector3.ZERO,phase)
    face(a+edge,b+edge*tip,b-edge*tip,part,Vector3.ZERO,phase)

func limb(a: Vector3,b: Vector3,r: float):
    var axis := (b-a).normalized()
    var edge := axis.cross(Vector3.BACK).normalized()*r
    shoot(a,b,edge,.49)
    shoot(a,b,axis.cross(edge),.49)

func cluster(p: Vector3,r: Vector3,part: int):
    var phase := rng.randf()
    var top := p+Vector3.UP*r.y
    var base := p-Vector3.UP*r.y
    var count := 5 if part==1 else 4
    var ring := PackedVector3Array()
    for n in count:
        var ray := Vector3.RIGHT.rotated(Vector3.UP,TAU*n/count+phase)
        ring.append(p+(ray+Vector3.UP*rng.randf_range(-.32,.35))*r)
    for n in count:
        var a := ring[n]
        var b := ring[(n+1)%count]
        if part==1:
            var u := a.lerp(top,.53)+(a-p)*.32
            var v := b.lerp(top,.53)+(b-p)*.32
            face(a,b,u,part,p,phase)
            face(b,v,u,part,p,phase)
            face(u,v,top,part,p,phase)
        else:
            face(a,b,top,part,p,phase)
        face(b,a,base,part,p,phase)

func tree(k: int):
    var hedge := k>=2
    var trunk := Vector3(.036,.214 if hedge else .68,0)
    var bend := trunk*.5+Vector3(-.04,0,.018)
    limb(Vector3.DOWN*.1,bend,.041)
    limb(bend,trunk,.026)
    for i in 10:
        var ray := Vector3.RIGHT.rotated(Vector3.UP,i*2.4+rng.randf_range(-.23,.23))
        var t := i/10.
        var fraction := .41+t*.57
        var start := bend.lerp(trunk,fraction*2.-1.) if fraction>.5 else Vector3(0,-.1,0).lerp(bend,(fraction*trunk.y+.1)/(bend.y+.1))
        var tip := ray*(.31-.19*t)+Vector3.UP*(.53+.37*t)
        if hedge:
            tip = ray*(.38-.18*t)+Vector3.UP*(.28+.59*t)
        tip += Vector3.UP*rng.randf_range(-.071,.056)+ray*rng.randf_range(-.045,.061)
        var elbow := start.lerp(tip,.52)+ray*.05-Vector3.UP*rng.randf_range(.01,.084)
        limb(start,elbow,.016)
        limb(elbow,tip,.009)
        var fork := elbow+ray.cross(Vector3.UP)*.13+Vector3.UP*.19
        limb(elbow,fork,.009)
        var r := Vector3(.218,.184,.206)*rng.randf_range(.84,1.13)
        var twig := tip+ray*.085+Vector3.UP*rng.randf_range(.097,.16)
        limb(tip,twig,.005)
        limb(twig,twig+Vector3.UP*.073-ray*.034,.003)
        limb(twig,twig+ray*.059+Vector3.UP*.055,.003)
        limb(fork,fork+Vector3.UP*.128-ray*.062,.005)
        if k==1:
            var end := tip-Vector3.UP*.23+ray*.049
            limb(tip,end,.006)
            cluster(end,r*Vector3(.48,1.26,.48),1)
        cluster(tip,r,1)
        cluster(fork,r*.76,1)
        if hedge:
            for j in 3:
                var bud := tip+ray*.196+ray.cross(Vector3.UP)*(j-1)*.11+Vector3.UP*rng.randf_range(-.085,.14)
                limb(tip,bud,.006)
                cluster(bud,Vector3(.078,.06,.065),2)
                cluster(bud,Vector3.ONE*.028,3)

func grass(k: int):
    for i in (8 if k==7 else 12):
        var ray := Vector3.RIGHT.rotated(Vector3.UP,i*2.4)
        var edge := ray.cross(Vector3.UP)
        var foot := ray*rng.randf_range(.05,.58)-Vector3.UP*.14
        var end := foot+Vector3.UP*rng.randf_range(.83,1.29)
        if k==7:
            shoot(foot,end,edge*.027,.44,1)
            for j in 3:
                var a := foot.lerp(end,.31+j*.16)
                shoot(a,a+ray*.38+Vector3.UP*.16,edge*.071,.06,1)
            shoot(end-Vector3.UP*.12,end+ray*.12+Vector3.UP*.12,edge*.083,.28,2)
        else:
            var knee := foot.lerp(end,.52)+ray*.19
            shoot(foot,knee,edge*.051,.72,1)
            shoot(knee,end+ray*.46-Vector3.UP*.23,edge*.037,.06,1)
            if i%4==0:
                shoot(foot,end,edge*.017,.4,1)
                if k==6:
                    for j in 5:
                        var side := ray.rotated(Vector3.UP,TAU*j/5.)
                        shoot(end-Vector3.UP*.07,end+side*.136,side.cross(Vector3.UP)*.015,4.,2)
                else: shoot(end-Vector3.UP*.2,end+ray*.09,edge*.043,.32,2)

func model(k: int) -> Mesh:
    rng.seed = 310+k
    st = SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    if k<4: tree(k)
    else: grass(k)
    st.set_material(materials[k])
    st.index()
    return st.commit()
