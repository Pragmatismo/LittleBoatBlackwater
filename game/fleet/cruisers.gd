## Fixed scenery stations. Game X/Z, heading in radians from +X towards +Z.
## Mesh and shading shared between copies, no rigid bodies or navigation AI.
extends RefCounted
const C1 := preload("res://fleet/bilge_cruiser.gd")
const Dinghy := preload("res://fleet/dinghy.gd")
var meshes := {}
var finish := ShaderMaterial.new()
var afloat := []

func install(scene):
    finish.shader=preload("res://fleet/weathered.gdshader")
    scene.materials.append(finish)
    var port:=preload("res://fleet/marconi.gd").new()
    var masonry:=ShaderMaterial.new()
    masonry.shader=preload("res://view/front.gdshader")
    scene.materials.append(masonry)
    port.install(scene,masonry)
    var rng:=RandomNumberGenerator.new()
    rng.seed=11457
    # Staggered moorings west of the landing. Preserve an open approach.
    moor(scene,Vector2(9162,2896),-.16)
    for i in 2:
        for j in 5:
            if (i==0 and j==2) or (i==1 and j==3): continue
            moor(scene,Vector2(9044+59*j+21*i,2916+57*i-10*j),-.16+rng.randf_range(-.07,.07),PAINT[rng.randi()%PAINT.size()])
    # East of the office, bows towards the curved track. Empty bays for
    # larger cruisers and the launch. Avoid the stores and the sea wall.
    for row in 2:
        for i in (23 if row==0 else 20):
            if i in [5,14] or (row==1 and i in [6,7,8]): continue
            var x:=9254.+5.8*i
            var z:=3126.-.127*(x-9254.)+.0011*pow(x-9316.,2.)+row*12.
            ashore(scene,Vector2(x,z),-1.74+.002*(x-9254.)+rng.randf_range(-.064,.064),
                "236362" if i==0 else PAINT[rng.randi()%PAINT.size()])
    # Western field and the second park east of the access lane.
    for block in 2:
        var start:=Vector2(9143,3174) if block==0 else Vector2(9216,3156)
        var yaw:=-.198 if block==0 else -.122
        for row in 5:
            var cat:=row in [0,3] if block==0 else row==2
            var pitch:=3.48 if cat else 2.57
            for i in floori((38. if block==0 else 51.)/pitch):
                if i>1 and (rng.randf()<.105 or i==6): continue
                var p:=start+Vector2(i*pitch,8.4*row+rng.randf_range(-.45,.45)).rotated(yaw)
                var angle:=yaw-PI*.5+rng.randf_range(-.078,.078)
                if row<2 and i%3==0:
                    park_dinghy(scene,cat,p,angle)
                else:
                    var paint:String=COVERS[rng.randi()%COVERS.size()]
                    var key:=("K1" if cat else "D1")+paint
                    if not meshes.has(key): meshes[key]=preload("res://fleet/covered.gd").new().build(cat,paint)
                    group(key,trolley(scene,cat,p,angle))
    # Trolleys left at the west edge, with the launching line clear.
    var trolley_mesh:=Dinghy.new()
    trolley_mesh.st.begin(Mesh.PRIMITIVE_TRIANGLES)
    trolley_mesh.launching_gear(false)
    trolley_mesh.st.index()
    meshes["EmptyTrolley"]=trolley_mesh.st.commit()
    for i in 3:
        group("EmptyTrolley",trolley(scene,false,Vector2(9166+i*2.21,3110-i*.8),1.22+.051*i))
    tenders(scene)
    for key in groups:
        var batch:=MultiMesh.new()
        batch.transform_format=MultiMesh.TRANSFORM_3D
        batch.mesh=meshes[key]
        batch.instance_count=groups[key].size()
        for i in batch.instance_count: batch.set_instance_transform(i,groups[key][i])
        var display:=MultiMeshInstance3D.new()
        display.name=key
        display.multimesh=batch
        display.material_override=finish
        display.visibility_range_end=1550.
        port.site.add_child(display)
    groups.clear()

const PAINT:=["ede9d8","f5f5ed","173f58","dee4dc","236362","ede9d8","803d32"]
const COVERS:=["365980","245b85","435872","226b89","bfc3bf","778b9d","285583"]
var groups:={}

func group(key:String,pose:Transform3D):
    if not groups.has(key): groups[key]=[]
    groups[key].append(pose)

func tenders(scene):
    const Tender=preload("res://fleet/tender.gd")
    meshes["T1"]=Tender.new().build(false)
    meshes["T1Open"]=Tender.new().build()
    var axis:=Vector2.from_angle(-.19)
    var lean:=Basis(Vector3.UP,.19)*Basis(Vector3.RIGHT,.28)*Basis(Vector3.BACK,PI/2.)*Basis(Vector3.RIGHT,PI/2.)
    var rack_floor:=contact_points(meshes.T1,lean)
    for i in 16:
        var p:=Vector2(9231,3143)+axis*i*1.46
        var base:=Vector3(p.x,scene.water.bottom(p),p.y)
        if i%3==0: scene.prop(base+Vector3(0,.82,.66),Vector3(.13,2.12,.14),"665641",Vector3(0,.19,0))
        if i<15: scene.prop(base+Vector3(.72,1.68,.51),Vector3(1.5,.12,.12),"836e54",Vector3(0,.19,0))
        if i not in [4,12]:
            group("T1",resting_pose(scene.water,lean,p,rack_floor))
    for i in 3:
        var p:=Vector2(9205,3128)+Vector2(.58,2.04)*i
        var frame:=Basis(Vector3.UP,.23+i*.057)
        group("T1Open",resting_pose(scene.water,frame,p,contact_points(meshes.T1Open,frame)))

# Sample only the underside, once per orientation. A tender on end rests on
# its transom. Lying flat, the rocker can touch the slope away from midships.
func contact_points(mesh:Mesh,frame:Basis) -> PackedVector3Array:
    var points:=PackedVector3Array()
    var floor_y:=INF
    for vertex in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
        var q:Vector3=frame*vertex
        points.append(q)
        floor_y=minf(floor_y,q.y)
    var low:=PackedVector3Array()
    for q in points:
        if q.y<floor_y+.32: low.append(q)
    return low

func resting_pose(water,frame:Basis,p:Vector2,points:PackedVector3Array) -> Transform3D:
    var y:=-INF
    for q in points:
        y=maxf(y,water.bottom(p+Vector2(q.x,q.z))-q.y)
    return Transform3D(frame,Vector3(p.x,y,p.y))

func hull(scene,p: Vector2,heading: float,paint: String) -> MeshInstance3D:
    if not meshes.has(paint): meshes[paint]=C1.new().build(paint)
    var boat := MeshInstance3D.new()
    boat.mesh=meshes[paint]
    boat.material_override=finish
    boat.position=Vector3(p.x,0,p.y)
    boat.rotation.y=-heading
    boat.visibility_range_end=2600.
    scene.add_child(boat)
    return boat

func ashore(scene,p: Vector2,heading: float,paint:="173f58") -> MeshInstance3D:
    var boat := hull(scene,p,heading,paint)
    boat.name="C1Yard"
    var axis := Vector2.from_angle(heading)
    var bed := -INF
    # Set a common level for the two pads and bury their bases in the yard.
    for x in [-.75,0.,.75]:
        for z in [-C1.FOOT,C1.FOOT]:
            bed=maxf(bed,scene.water.bottom(p+axis*x-axis.orthogonal()*z))
    boat.position.y=bed+.092+C1.DRAUGHT
    for side in [-1.,1.]:
        var offset := Vector3(.02,-C1.DRAUGHT-.117,side*C1.FOOT)
        scene.prop(boat.transform*offset,Vector3(1.61,.234,.245),"795137",boat.rotation)
    return boat

func moor(scene,p: Vector2,heading: float,paint:="173f58") -> MeshInstance3D:
    var boat := hull(scene,p,heading,paint)
    boat.name="C1Mooring"
    var axis := Vector2.from_angle(heading)
    var ball := MeshInstance3D.new()
    var sphere := SphereMesh.new()
    sphere.radius=.245
    sphere.height=.46
    sphere.radial_segments=14
    sphere.rings=7
    ball.mesh=sphere
    var orange := StandardMaterial3D.new()
    orange.albedo_color=Color("eb8334")
    ball.material_override=orange
    scene.add_child(ball)
    var line := MeshInstance3D.new()
    var rope := CylinderMesh.new()
    rope.top_radius=.016
    rope.bottom_radius=.016
    rope.radial_segments=6
    rope.height=1.
    line.mesh=rope
    var hemp := StandardMaterial3D.new()
    hemp.albedo_color=Color("c4b88e")
    line.material_override=hemp
    scene.add_child(line)
    var flag = scene.signals.cloth(scene,boat.transform*C1.MAST,scene.signals.BURGEE,.65,Color("da5735"))
    afloat.append({"boat":boat,"p":p,"axis":axis,"ball":ball,"line":line,"flag":flag,
        "pose":Vector3.ZERO,"rate":Vector3.ZERO,"last":-1.,
        "floor":scene.water.bottom(p)+C1.DRAUGHT})
    update(scene.water.level,scene.wind_sea,scene.launch.position)
    return boat

# Critically damped responses to elevation (m) and two slopes (rad).
# Exact constant-target step. Rates in 1/s are scenery tuning, not measured
# yacht periods. Roll is slowest so the mast doesn't chase every ripple.
const RESPONSE := Vector3(5.6,4.5,3.6)

func respond(row: Dictionary,target: Vector3,now: float):
    var dt: float=now-row.last
    if row.last<0. or dt<0. or dt>.2:
        row.pose=target
        row.rate=Vector3.ZERO
    elif dt>0.:
        var d: Vector3=row.pose-target
        var c: Vector3=row.rate+RESPONSE*d
        var decay := Vector3(exp(-RESPONSE.x*dt),exp(-RESPONSE.y*dt),exp(-RESPONSE.z*dt))
        row.pose=target+(d+c*dt)*decay
        row.rate=(row.rate-RESPONSE*c*dt)*decay
    row.last=now

func update(level: float,sea,observer: Vector2):
    for row in afloat:
        var boat: MeshInstance3D=row.boat
        var p: Vector2=row.p
        var axis: Vector2=row.axis
        var across := -axis.orthogonal()
        var near_boat := p.distance_squared_to(observer)<2600.*2600.
        row.ball.visible=near_boat
        row.line.visible=near_boat
        if not near_boat:
            row.last=-1.
            continue
        var bow := p+axis*5.74
        # Sample the rendered wind sea across the waterplane. A short chop
        # can pass under a long hull without lifting the entire mast with it.
        var fore: float=sea.sample(p+axis*2.35).x
        var aft: float=sea.sample(p-axis*2.35).x
        var port: float=sea.sample(p-across*.94).x
        var star: float=sea.sample(p+across*.94).x
        var target:=Vector3((fore+aft+port+star)*.25,atan2(fore-aft,4.7),atan2(port-star,1.88))
        respond(row,target,sea.last)
        var height: float=level+row.pose.x
        var freedom := smoothstep(0.,.24,height-row.floor)
        boat.position.y=maxf(height,row.floor)
        var yaw := Basis(Vector3.UP,-axis.angle())
        var pitch: float=row.pose.y*freedom
        var roll: float=row.pose.z*freedom
        boat.basis=yaw*Basis(Vector3.BACK,pitch)*Basis(Vector3.RIGHT,roll)
        row.flag.position=boat.transform*C1.MAST
        var ball := Vector3(bow.x,level+.065+sea.sample(bow).x,bow.y)
        row.ball.position=ball
        var start := boat.transform*Vector3(3.735,1.166,0)
        var span := ball-start
        var frame := Basis(Quaternion(Vector3.UP,span.normalized()))
        row.line.transform=Transform3D(frame.scaled_local(Vector3(1,span.length(),1)),(start+ball)*.5)

# Roll the axle to match both tyre contact points, then pitch down the
# slope to the third support (Laser drawbar or Dart rear beam stand).
func park_dinghy(scene,cat: bool,p: Vector2,heading: float) -> MeshInstance3D:
    var key := "K1" if cat else "D1"
    if not meshes.has(key): meshes[key]=Dinghy.new().build(cat,false)
    var boat:=MeshInstance3D.new()
    boat.name=key+"Yard"
    boat.mesh=meshes[key]
    boat.material_override=finish
    boat.transform=trolley(scene,cat,p,heading)
    boat.visibility_range_end=1550.
    scene.add_child(boat)
    return boat

func trolley(scene,cat:bool,p:Vector2,heading:float) -> Transform3D:
    var forward:=Vector2.from_angle(heading)
    var side:=-forward.orthogonal()
    var half:=1.19 if cat else .79
    var length_m:=-1.53 if cat else 2.41
    var port: float=scene.water.bottom(p-side*half)
    var starboard: float=scene.water.bottom(p+side*half)
    var mid:=(port+starboard)*.5
    var along: float=(scene.water.bottom(p+forward*length_m)-mid)/length_m
    var across:=(starboard-port)/(2.*half)
    var z:=Vector3(side.x,across,side.y).normalized()
    var x:=Vector3(forward.x,along,forward.y)
    var y:=z.cross(x).normalized()
    var origin:=Vector3(p.x,mid,p.y)+y*(Dinghy.WHEEL-(Dinghy.CAT_AXLE if cat else Dinghy.AXLE))
    return Transform3D(Basis(y.cross(z),y,z),origin)
