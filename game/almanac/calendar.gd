## A brass-topped pad set on the right as you step below.
extends Node3D
const Leaf = preload("res://almanac/leaf.gd")
var page := SubViewport.new()
var leaf := Leaf.new()
var hinge := Node3D.new()
var reading := false
var weather_key := []

func fit(boat,clock):
    boat.add_child(self)
    name = "BlackwaterCalendar"
    transform = Transform3D(Basis(Vector3.UP,-PI/2),Vector3(.596,.54,.206))
    page.size = Leaf.SIZE
    page.disable_3d = true
    page.render_target_update_mode = SubViewport.UPDATE_ONCE
    add_child(page)
    leaf.clock = clock
    page.add_child(leaf)
    var tilt := Basis(Vector3.RIGHT,-.49)
    var centre := Vector3(0,.131,0)
    var old = boat.geometry
    boat.geometry = SurfaceTool.new()
    boat.geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
    boat.slab(Vector3(0,.008,0),Vector3(.248,.016,.183),boat.WOOD,.008)
    boat.slab(centre,Vector3(.236,.284,.024),boat.NAVY,.008,tilt)
    boat.slab(centre+tilt.z*.021,Vector3(.211,.266,.022),"e8d4aa",.002,tilt)
    boat.slab(centre+tilt.y*.137+tilt.z*.025,Vector3(.241,.019,.037),"b88b43",.004,tilt)
    for side in [-1,1]:
        boat.slab(centre+tilt.y*.137+tilt.z*.045+Vector3(side*.087,0,0),Vector3(.009,.009,.004),boat.GRAPHITE,.002,tilt)
    boat.bake(boat.geometry,self,"Pad")
    boat.geometry = old
    hinge.name = "TopBinding"
    hinge.transform = Transform3D(tilt,centre+tilt.y*.13+tilt.z*.033)
    add_child(hinge)
    var face := MeshInstance3D.new()
    var quad := QuadMesh.new()
    quad.size = Vector2(.206,.262)
    var ink := StandardMaterial3D.new()
    ink.albedo_texture = page.get_texture()
    ink.emission_enabled = true
    ink.emission_texture = ink.albedo_texture
    ink.emission_energy_multiplier = .26
    ink.emission = Color.WHITE
    quad.material = ink
    face.mesh = quad
    face.position.y = -.131
    hinge.add_child(face)
    sync()

func sync():
    var day: int = leaf.clock.date.midnight
    var surge = leaf.clock.surge
    if surge.wind: surge.sync()
    if day==leaf.printed and leaf.anchor==leaf.clock.replay_start and weather_key==surge.signature: return
    weather_key=surge.signature
    leaf.printed = day
    leaf.anchor = leaf.clock.replay_start
    leaf.queue_redraw()
    page.render_target_update_mode = SubViewport.UPDATE_ONCE

func in_view(crew) -> bool:
    if crew.mode!=crew.WALK or crew.topside or crew.binoculars or crew.climb_time>0.: return false
    if crew.feet.y>.54: return false
    var local := (transform*hinge.transform).affine_inverse()
    var eye: Vector3 = local*crew.eye()
    var ray: Vector3 = local.basis*(-crew.look().z)
    if ray.z>=-.01: return false
    var reach := -eye.z/ray.z
    var p := eye+ray*reach
    return reach>0 and reach<1.35 and absf(p.x)<.14 and absf(p.y+.131)<.17
