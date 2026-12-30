## Visuals for Dot and Jean's errand. All shore positions are in metres.
extends Node3D
const Sheet = preload("res://view/sightings.gd")
const TINT = ["f02a57","ffbb10"]
const RIBBON = ["ffe382","164288"]
var page := SubViewport.new()
var stock := Node3D.new()
var pole := Node3D.new()
var hats: Array[MeshInstance3D] = []
var wet := ShaderMaterial.new()
var b
var job
var view

func setup(estuary,run):
    view = estuary
    b = view.boat
    job = run
    paper()
    aft_kit()
    wet.shader = preload("res://view/millinery.gdshader")
    wet.set_shader_parameter("wake_field",view.wake.viewport.get_texture())
    wet.set_shader_parameter("wake_span",view.wake.SPAN)
    view.buoy_paints.append(wet)
    for i in 2:
        begin()
        millinery(i)
        b.bake(b.geometry,self,"Hat"+str(i))
        var hat := get_child(-1) as MeshInstance3D
        hat.extra_cull_margin = .2
        hats.append(hat)
    b.geometry = b.body
    sync()

func begin():
    b.geometry = SurfaceTool.new()
    b.geometry.begin(Mesh.PRIMITIVE_TRIANGLES)

func paper():
    page.size = Sheet.PAGE
    page.disable_3d = true
    page.render_target_update_mode = SubViewport.UPDATE_ONCE
    add_child(page)
    var drawing := Sheet.new()
    page.add_child(drawing)
    drawing.setup(view.water.margin)
    var mount := Node3D.new()
    b.add_child(mount)
    mount.name = "WeddingNote"
    mount.position = job.PAPER
    mount.rotation = Vector3(-1.425,.058,0)
    begin()
    b.slab(Vector3.ZERO,Vector3(.653,.45,.009),"d6bd86",.003)
    b.slab(Vector3(.004,.002,.005),Vector3(.645,.445,.002),"fff3cc")
    for side in [-1,1]:
        b.slab(Vector3(side*.244,.209,.009),Vector3(.053,.044,.01),b.STEEL,.004)
        b.slab(Vector3(side*.244,.21,.016),Vector3(.035,.024,.008),b.NAVY)
    b.bake(b.geometry,mount,"Backing")
    var face := MeshInstance3D.new()
    var quad := QuadMesh.new()
    quad.size = Vector2(.638,.441)
    var print_mat := StandardMaterial3D.new()
    print_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    print_mat.albedo_texture = page.get_texture()
    quad.material = print_mat
    face.mesh = quad
    face.position.z = .007
    mount.add_child(face)

func aft_kit():
    # A low tray behind the shaft leaves two dry spots for the hats.
    begin()
    for j in 4:
        var centre := Vector3(-.669,.426+.022*j,2.955)
        for i in 28:
            var a := centre+Vector3(.137*cos(i*TAU/28),0,.105*sin(i*TAU/28))
            var c := centre+Vector3(.137*cos((i+1)*TAU/28),0,.105*sin((i+1)*TAU/28))
            b.tube(a,c,.012,"ccb27c" if (i+j)%3 else "ac9262")
    b.tube(Vector3(-.66,.505,2.856),Vector3(-.538,.501,3.073),.012,"ccb27c")
    b.slab(Vector3(.661,.424,2.968),Vector3(.381,.037,.299),b.SLATE,.027)
    # Flare pistol, signal cartridges and a wrapped dressing. Set dressing only.
    b.tube(Vector3(.53,.486,2.903),Vector3(.809,.486,2.903),.039,"ff5e20")
    b.tube(Vector3(.778,.486,2.903),Vector3(.804,.486,2.903),.042,b.STEEL)
    b.slab(Vector3(.551,.475,2.987),Vector3(.083,.066,.152),b.RUBBER,.014,Basis(Vector3.UP,-.269))
    b.slab(Vector3(.635,.462,2.957),Vector3(.078,.026,.03),b.STEEL)
    for j in 2:
        b.tube(Vector3(.705,.465,2.991+j*.058),Vector3(.816,.465,2.991+j*.058),.021,"dc4124")
    b.slab(Vector3(.644,.472,3.046),Vector3(.083,.056,.102),"ede4ca",.009)
    for s in [Vector3(.048,.002,.016),Vector3(.016,.002,.048)]:
        b.slab(Vector3(.644,.501,3.046),s,"b33823")
    b.bake(b.geometry,b,"AftGear")
    b.add_child(stock)
    stock.name = "HookInClips"
    stock.position = Vector3(-.79,.531,2.721)
    stock.rotation.y = -PI/2
    begin()
    # Local -Z runs from rubber grip to fork. Telescoping ferrules.
    b.tube(Vector3.ZERO,Vector3(0,0,-1.448),.019,b.CHROME)
    b.tube(Vector3.ZERO,Vector3(0,0,-.352),.028,b.NAVY)
    for z in [-.06,-.292,-.34,-.838,-1.39]:
        b.tube(Vector3(0,0,z),Vector3(0,0,z-.031),.029,"f28029")
    b.tube(Vector3(0,0,-1.425),Vector3(0,0,-1.593),.017,b.RUBBER)
    b.tube(Vector3(0,0,-1.531),Vector3(.067,0,-1.473),.014,b.RUBBER)
    b.tube(Vector3(.067,0,-1.473),Vector3(.084,0,-1.394),.014,b.RUBBER)
    b.bake(b.geometry,stock,"Boathook")
    add_child(pole)
    pole.name = "InHand"
    pole.add_child(stock.get_child(0).duplicate())

func millinery(i: int):
    # Floppy asymmetric brim, piped edge, ribbon, a little flower and bow.
    var tint: String = TINT[i]
    var band: String = RIBBON[i]
    var profile := [Vector2(.268,0),Vector2(.259,.008),Vector2(.178,.017),Vector2(.127,.029),
        Vector2(.126,.078),Vector2(.119,.14),Vector2(.094,.161),Vector2(.002,.172)]
    for j in 36:
        var last: Vector3
        var other: Vector3
        for k in profile.size():
            var u: Vector2 = profile[k]
            var a := brim(u,j,i)
            var c := brim(u,j+1,i)
            if k: b.quad(last,a,c,other,band if k in [1,4] else tint)
            last = a
            other = c
    for side in [-1,1]:
        b.pad(Vector3(.133,.081,.047*side),Vector3(.054,.042,.091),band,Basis(Vector3.RIGHT,.38*side))
    for j in 7:
        var d := Vector3(0,.036,0).rotated(Vector3.RIGHT,j*TAU/7.)
        b.pad(Vector3(.153,.104,0)+d,Vector3(.027,.041,.041),"fff7dd")
    b.tube(Vector3(.16,.104,0),Vector3(.18,.104,0),.021,tint)

func brim(u: Vector2,j: int,i: int) -> Vector3:
    var a := TAU*j/36.
    var curl := smoothstep(.13,.27,u.x)*(.024*sin(3.*a+i)+.014*cos(2.*a))
    return Vector3(cos(a)*u.x,u.y+curl,sin(a)*u.x*(1.09-.13*i))

func point_pole(start: Vector3,end: Vector3):
    var dir := end-start
    var basis := Basis.looking_at(dir,Vector3.UP)
    basis.z *= dir.length()/1.54
    pole.global_transform = Transform3D(basis,start)

func sync():
    var crew = view.aboard
    var camera: Transform3D = view.camera.global_transform
    var hands: bool = crew.mode==crew.WALK and not (crew.binoculars or job.reading)
    stock.visible = not job.hook
    pole.visible = hands and job.hook
    var hand := camera*Vector3(.226,-.262,-.225)
    var tip := camera*Vector3(.594,-.41,-1.46)
    # Tuck the shaft in by the cushions and cupboards.
    if not crew.topside: tip = camera*Vector3(.281,-.147,-.49)
    var left := camera*Vector3(-.239,-.247,-.39)
    var lift: float = 1.-job.lift/job.LIFT_TIME
    if job.lift>0.:
        var catch_at: Vector3 = job.lift_from.lerp(left,smoothstep(.26,1.,lift))
        catch_at.y += sin(smoothstep(.26,1.,lift)*PI)*.42
        left = catch_at
        tip = tip.lerp(catch_at,smoothstep(0.,.24,lift)*(1.-smoothstep(.69,1.,lift)))
    if pole.visible: point_pole(hand,tip)
    for i in 2:
        var hat := hats[i]
        hat.visible = true
        if job.stowed[i]:
            hat.material_override = b.finish
            hat.global_transform = b.global_transform*Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.64),Vector3((i-.5)*.412,.449,2.964))
        elif job.carrying==i:
            hat.visible = hands
            hat.material_override = b.finish
            var scale_hat := lerpf(1.,.37,smoothstep(.26,1.,lift))
            var raised := camera.basis*Basis(Vector3.RIGHT,.38)
            var tilt := Basis(Vector3.UP,job.elapsed*.067+i).slerp(raised,smoothstep(.28,.99,lift))
            hat.global_transform = Transform3D(tilt.scaled(Vector3.ONE*scale_hat),left)
        else:
            hat.material_override = wet
            var p: Vector2 = job.position(i)
            hat.position = Vector3(p.x,maxf(view.water.level,view.water.bottom(p))+.016,p.y)
            hat.rotation = Vector3(.047*sin(view.clock*1.7+i),job.elapsed*.067+i,.051*cos(view.clock*1.53+i))
