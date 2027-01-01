## Cloth and instruments. Fixed signals feel the passing air. The ribbon
## moves with Aquarius, so it feels the air relative to the moving deck.
extends RefCounted

enum { BURGEE, SOCK, RIBBON }
const RED := Color("e34b2e")
const CREAM := Color("fff2cb")
const GRAPHITE := Color("2d373a")
const BRASS := Color("ca974b")
const TIE := preload("res://solar.gd").STAFF
var fabric := StandardMaterial3D.new()
var signals_on_water := []
var spinners := []
var ribbon: MeshInstance3D
var rotor: ArrayMesh

func _init():
    fabric.vertex_color_use_as_albedo = true
    fabric.cull_mode = BaseMaterial3D.CULL_DISABLED
    fabric.roughness = .84

func cloth(parent: Node3D,p: Vector3,kind: int,length_m: float,paint: Color) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    part.name = ["Burgee","Windsock","Telltale"][kind]
    part.position = p
    part.mesh = ImmediateMesh.new()
    part.material_override = fabric
    parent.add_child(part)
    signals_on_water.append({"part":part,"kind":kind,"length":length_m,"paint":paint,
        "phase":p.x+p.z,"velocity":Vector2.ZERO})
    return part

func burgee(scene,p: Vector3,span: float,blue:=false,floating:=true):
    cloth(scene.tide if floating else scene,p,BURGEE,span,Color("256e9a") if blue else RED)

func bow(boat):
    var foot := Vector3(-.685,1.57,-3.08)
    rod(boat,foot,TIE,.012,GRAPHITE)
    rod(boat,TIE-Vector3.UP*.034,TIE+Vector3.UP*.012,.025,BRASS)
    ribbon = cloth(boat,TIE,RIBBON,.48,Color("ff5b27"))
    ribbon.top_level = true

func jetty(scene,post: Vector3,other: Vector3):
    for anchor in [post,other]:
        var h := 1.78 if anchor==post else 1.05
        scene.prop(anchor+Vector3.UP*h*.5,Vector3(.078,h,.078),"c7cdc4",Vector3.ZERO,false,true)
        scene.prop(anchor+Vector3.UP*.09,Vector3(.14,.19,.14),"34414a",Vector3.ZERO,false,true)
    var pivot := post+Vector3.UP*1.78
    var sock := cloth(scene,pivot,SOCK,1.74,Color("ff5b26"))
    # A swivelling bridle keeps the mouth clear of the pole in a calm.
    for j in 4:
        var a := j*TAU/4.
        rod(sock,Vector3.ZERO,Vector3(.43,.24*cos(a),.24*sin(a)),.015,GRAPHITE)
    if not rotor: rotor = make_rotor()
    var cups := MeshInstance3D.new()
    cups.name = "Anemometer"
    cups.mesh=rotor
    cups.position=other+Vector3.UP*1.05
    scene.add_child(cups)
    spinners.append({"node":cups,"rate":0.})

func rod(parent: Node3D,a: Vector3,b: Vector3,width: float,colour: Color):
    var bar := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.height=a.distance_to(b)
    mesh.top_radius=width*.5
    mesh.bottom_radius=width*.5
    mesh.radial_segments=8
    var mat := StandardMaterial3D.new()
    mat.albedo_color=colour
    mesh.material=mat
    bar.mesh=mesh
    bar.position=a.lerp(b,.5)
    bar.basis=Basis(Quaternion(Vector3.UP,a.direction_to(b)))
    parent.add_child(bar)

# Three open hemispheres. Spin the one shared mesh rather than nine nodes.
func make_rotor() -> ArrayMesh:
    var st := SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 3:
        var frame := Basis(Vector3.UP,i*TAU/3.)
        var hub := frame.x*.31
        for j in 12:
            var u := j*TAU/12.
            var v := (j+1)*TAU/12.
            var a := frame*Vector3(0,cos(u),sin(u))*.014
            var b := frame*Vector3(0,cos(v),sin(v))*.014
            panel(st,a,b,b+hub,a+hub,BRASS)
            var c := frame*Vector3(cos(u),sin(u),0)*.103
            var d := frame*Vector3(cos(v),sin(v),0)*.103
            for k in 4:
                var t := k*PI/8.
                var s := (k+1)*PI/8.
                var e := hub+frame.z*.103*sin(t)
                var f := hub+frame.z*.103*sin(s)
                panel(st,e+c*cos(t),e+d*cos(t),f+d*cos(s),f+c*cos(s),CREAM if i==0 else GRAPHITE)
    st.generate_normals()
    st.set_material(fabric)
    return st.commit()

func panel(st: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,d: Vector3,colour: Color):
    st.set_color(colour)
    for point in [a,b,c,a,c,d]: st.add_vertex(point)

func update(scene,dt: float):
    var w = scene.water
    var boat = scene.launch
    if ribbon: ribbon.global_position = scene.boat.to_global(TIE)
    for item in signals_on_water:
        var part: MeshInstance3D = item.part
        var p := Vector2(part.global_position.x,part.global_position.z)
        part.visible = p.distance_squared_to(boat.position)<2100.*2100.
        if not part.visible: continue
        var velocity: Vector2 = boat.apparent if part==ribbon else w.air(p)
        item.velocity = velocity
        var speed := velocity.length()
        if speed>.04: part.rotation.y=-velocity.angle()
        item.phase=fposmod(item.phase+dt*(4.+minf(speed,11.)*1.6),TAU)
        var mesh: ImmediateMesh = part.mesh
        mesh.clear_surfaces()
        if item.kind==SOCK:
            sleeve(mesh,speed,item.phase,item.paint,item.length)
        else:
            streamer(mesh,speed,item.phase,item.paint,item.length,item.kind==RIBBON)
    for spinner in spinners:
        var cups: MeshInstance3D = spinner.node
        var air: Vector2 = w.air(Vector2(cups.position.x,cups.position.z))
        spinner.rate = lerpf(spinner.rate,maxf(0.,air.length()-.25)*1.12,1.-exp(-dt*2.6))
        cups.rotate_y(-dt*spinner.rate)

# Local +X is downwind. Integrate tangents of constant length, so the free
# end falls under gravity as the cloth loses tension without shrinking.
func streamer(mesh: ImmediateMesh,speed: float,phase: float,paint: Color,span: float,tape: bool):
    var lift := maxf(.115,atan(speed*speed/(1.2 if tape else 2.3)))
    var centre := Vector3.ZERO
    var width := .043 if tape else .205
    var bottom := Vector3.DOWN*width*span
    var top := -bottom
    mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 16:
        var u := (i+1)/16.
        var wave := phase-u*9.
        var bend := lift*(1.-.12*u+.075*u*sin(wave))
        var flap := sin(lift)*(.26*sin(wave)+.13*sin(wave*2.))*u
        centre += Vector3(sin(bend),-cos(bend),flap).normalized()*(span/16.)
        var twist := sin(wave)*u*sin(lift)*.62 + .9*(1.-sin(lift))*u
        var edge := Vector3(0,cos(twist),sin(twist))*width*span
        if not tape: edge *= 1.-u*.96
        var ink := CREAM if (i in [12,13] if tape else i in [3,4,5]) else paint
        facet(mesh,bottom,top,centre+edge,centre-edge,ink)
        bottom=centre-edge
        top=centre+edge
    mesh.surface_end()

func sleeve(mesh: ImmediateMesh,speed: float,phase: float,paint: Color,span: float):
    var lift := atan(speed*speed/5.8)
    var centre := Vector3(.43,0,0)
    var last := PackedVector3Array()
    mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 16:
        var u := i/15.
        var wave := phase-u*6.
        var bend := lift*(1.-.12*u+.065*u*sin(wave))
        # The open hoop holds the first few folds out even in a dead calm.
        bend = lerpf(PI/2.,bend,smoothstep(0.,.38,u))
        var tangent := Vector3(sin(bend),-cos(bend),.11*u*sin(lift)*sin(wave)).normalized()
        if i>0: centre+=tangent*(span/15.)
        var up := Vector3(cos(bend),sin(bend),0)
        var ring := PackedVector3Array()
        var radius := lerpf(.24,.105,u)
        for j in 12:
            var a := TAU*j/12.
            ring.append(centre+radius*(up*cos(a)+Vector3.BACK*sin(a)*(1.-.5*u*(1.-sin(lift)))))
        if i>0:
            var ink := CREAM if i in [4,5,6,10,11,12] else paint
            for j in 12: facet(mesh,last[j],last[(j+1)%12],ring[(j+1)%12],ring[j],ink)
        last=ring
    mesh.surface_end()

func facet(mesh: ImmediateMesh,a: Vector3,b: Vector3,c: Vector3,d: Vector3,paint: Color):
    mesh.surface_set_color(paint)
    mesh.surface_set_normal((c-a).cross(b-a).normalized())
    for point in [a,b,c,a,c,d]: mesh.surface_add_vertex(point)
