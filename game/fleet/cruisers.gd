## Fixed scenery stations. Game X/Z, heading in radians from +X towards +Z.
## Mesh and shading shared between copies, no rigid bodies or navigation AI.
extends RefCounted
const C1 := preload("res://fleet/bilge_cruiser.gd")
var meshes := {}
var finish := ShaderMaterial.new()
var afloat := []

func install(scene):
    finish.shader=preload("res://view/front.gdshader")
    scene.materials.append(finish)
    # Deep water west of the jetty, and a level apron on the river side of the wall.
    moor(scene,Vector2(9162,2896),-.16)
    ashore(scene,Vector2(9193,3112),-.18,"236362")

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
        "floor":scene.water.bottom(p)+C1.DRAUGHT})
    update(scene.water.level,scene.wind_sea,scene.launch.position)
    return boat

func update(level: float,sea,observer: Vector2):
    for row in afloat:
        var boat: MeshInstance3D=row.boat
        var p: Vector2=row.p
        var axis: Vector2=row.axis
        var across := -axis.orthogonal()
        var near_boat := p.distance_squared_to(observer)<2600.*2600.
        row.ball.visible=near_boat
        row.line.visible=near_boat
        if not near_boat: continue
        var bow := p+axis*5.74
        # Sample the rendered wind sea across the waterplane. A short chop
        # can pass under a long hull without lifting the entire mast with it.
        var fore: float=sea.sample(p+axis*2.35).x
        var aft: float=sea.sample(p-axis*2.35).x
        var port: float=sea.sample(p-across*.94).x
        var star: float=sea.sample(p+across*.94).x
        var height := level+(fore+aft+port+star)*.25
        var freedom := smoothstep(0.,.24,height-row.floor)
        boat.position.y=maxf(height,row.floor)
        var yaw := Basis(Vector3.UP,-axis.angle())
        var pitch := atan2(fore-aft,4.7)*freedom
        var roll := atan2(port-star,1.88)*freedom
        boat.basis=yaw*Basis(Vector3.BACK,pitch)*Basis(Vector3.RIGHT,roll)
        row.flag.position=boat.transform*C1.MAST
        var ball := Vector3(bow.x,level+.065+sea.sample(bow).x,bow.y)
        row.ball.position=ball
        var start := boat.transform*Vector3(3.735,1.166,0)
        var span := ball-start
        var frame := Basis(Quaternion(Vector3.UP,span.normalized()))
        row.line.transform=Transform3D(frame.scaled_local(Vector3(1,span.length(),1)),(start+ball)*.5)
