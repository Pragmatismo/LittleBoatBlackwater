## Shared mesh tools for Aquarius. Furniture, lids and trim use local metres.
extends Node3D

const IVORY = "d8ceb6"
const WHITE = "f5ebd2"
const GREEN = "729f57"
const NAVY = "173346"
const RUBBER = "171a1f"
const CHROME = "a8b7b1"
const HONEY = "c48a50"
const WOOD = "56372d"
const SOLE = "976348"
const TRIM = "332725"
const SEAT = "91452d"
const PIPING = "e5ac70"
const GLASS = "325c70"
const PV = "1c364e"
const AMBER = "d99036"
const CABIN_FLOOR = -.30
const DECK = .36
var a1 := false
var body := SurfaceTool.new()
var top := SurfaceTool.new()
var glass := SurfaceTool.new()
var geometry := body
var canopy := Node3D.new()
var wheel := Node3D.new()
var lids := {}
var instruments := Label3D.new()

func bake(batch: SurfaceTool, parent: Node3D, title: String, clear:=false):
    var node := MeshInstance3D.new()
    node.name = title
    batch.index()
    node.mesh = batch.commit()
    if clear:
        var mat := StandardMaterial3D.new()
        mat.vertex_color_use_as_albedo = true
        mat.vertex_color_is_srgb = true
        mat.cull_mode = BaseMaterial3D.CULL_DISABLED
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.render_priority = 92 # Cabin glass in front of the air and precipitation.
        mat.albedo_color.a = .34
        mat.roughness = .17
        node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        node.material_override = mat
    else:
        node.material_override = finish
    parent.add_child(node)

func tri(a: Vector3,b: Vector3,c: Vector3,colour: String):
    var n := (c-a).cross(b-a)
    if n.length_squared()<1e-12: return
    geometry.set_normal(n.normalized())
    var pigment := Color(colour)
    pigment.a = float(SURFACES.get(colour,0))/8. if geometry!=glass else 1.
    geometry.set_color(pigment)
    for p in [a,b,c]: geometry.add_vertex(p)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,colour: String):
    tri(a,b,c,colour)
    tri(a,c,d,colour)

# Extrude a convex ring. A small corner cut keeps the upholstery angular.
func slab(p: Vector3,size: Vector3,colour: String,cut:=0.,turn:=Basis.IDENTITY):
    var s := size*.5
    var r := minf(cut,minf(s.x,s.z))
    var ring := [Vector3(-s.x+r,0,-s.z),Vector3(s.x-r,0,-s.z),Vector3(s.x,0,-s.z+r),
        Vector3(s.x,0,s.z-r),Vector3(s.x-r,0,s.z),Vector3(-s.x+r,0,s.z),
        Vector3(-s.x,0,s.z-r),Vector3(-s.x,0,-s.z+r)]
    var u := turn.y*s.y
    for i in 8:
        var a: Vector3 = p+turn*ring[i]
        var b: Vector3 = p+turn*ring[(i+1)%8]
        if a==b: continue
        quad(a-u,a+u,b+u,b-u,colour)
        tri(p+u,a+u,b+u,colour)
        tri(p-u,b-u,a-u,colour)

func bar(a: Vector3,b: Vector3,width: float,colour: String):
    slab((a+b)*.5,Vector3(width,a.distance_to(b),width),colour,0.,
        Basis(Quaternion(Vector3.UP,a.direction_to(b))))

func text_plate(label: Label3D,p: Vector3,yaw: float,words: String,scale_m: float,colour: String):
    label.position = p
    label.rotation.y = yaw
    label.text = words
    label.pixel_size = scale_m
    label.font_size = 60
    label.modulate = Color(colour)
    label.outline_size = 0
    label.double_sided = false
    add_child(label)

func hinge(key: String,p: Vector3) -> Node3D:
    var pivot := Node3D.new()
    pivot.name = key
    pivot.position = p
    add_child(pivot)
    lids[key] = pivot
    geometry = SurfaceTool.new()
    geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
    return pivot

const GRAPHITE = "25282d"
const SLATE = "41454a"
const INSET = "111419"
const SADDLE = "ae6040"
const STEEL = "858987"
const SIGNAL = "ff5724"
const LIGHT = "ffbc68"
const PALE = "b7ae97"
const SURFACES = {CHROME:1,STEEL:1,SEAT:2,SADDLE:2,PIPING:2,WOOD:3,SOLE:3,
    TRIM:3,SIGNAL:4,LIGHT:4,GRAPHITE:5,SLATE:5,RUBBER:5,NAVY:5,INSET:5}
var finish := ShaderMaterial.new()

# Rounded rectangular section in XZ, swept in Y. Inset rings give the
# upholstery a rolled shoulder and a narrow contrasting welt.
func pad(p: Vector3,s: Vector3,paint: String,turn:=Basis.IDENTITY,welt:=false):
    var r := minf(.058,minf(s.x,s.z)*.23)
    var bevel := minf(r*.79,s.y*.33)
    var last := PackedVector3Array()
    var heights := [-s.y*.5,-s.y*.5+bevel*.35,-s.y*.5+bevel,s.y*.5-bevel,
        s.y*.5-bevel*.72,s.y*.5-bevel*.3,s.y*.5]
    var insets := [bevel,bevel*.2,0.,0.,bevel*.075,bevel*.32,bevel]
    for layer in heights.size():
        var ring := PackedVector3Array()
        var centre: Vector3 = p+turn.y*heights[layer]
        for corner in 4:
            var offset := Vector3((s.x*.5-r)*(1 if corner in [0,3] else -1),0,
                (s.z*.5-r)*(1 if corner<2 else -1))
            for j in 5:
                var angle := (corner+j*.25)*PI*.5
                ring.append(centre+turn*(offset+Vector3(cos(angle),0,sin(angle))*(r-insets[layer])))
        for j in ring.size():
            var k := (j+1)%ring.size()
            if layer>0:
                quad(last[j],ring[j],ring[k],last[k],PIPING if welt and layer==4 else paint)
            if layer==0: tri(centre,ring[k],ring[j],paint)
            if layer==heights.size()-1: tri(centre,ring[j],ring[k],paint)
        last = ring

func tube(a: Vector3,b: Vector3,radius: float,paint: String):
    var turn := Basis(Quaternion(Vector3.UP,a.direction_to(b)))
    for j in 10:
        var u := turn*Vector3.RIGHT.rotated(Vector3.UP,j*TAU/10)*radius
        var v := turn*Vector3.RIGHT.rotated(Vector3.UP,(j+1)*TAU/10)*radius
        quad(a+u,b+u,b+v,a+v,paint)
        tri(a,a+u,a+v,paint)
        tri(b,b+v,b+u,paint)

func legend(p: Vector3,words: String,height: float,ink: String,turn:=Basis.IDENTITY):
    var l := Label3D.new()
    text_plate(l,p,0.,words,height/45.,ink)
    l.basis = turn
    l.visibility_range_end = 7.
    l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

func planks(p: Vector3,width: float,length_m: float,count: int):
    var dx := width/count
    for i in count:
        var centre := p+Vector3(dx*(i-(count-1)*.5),0,0)
        slab(centre,Vector3(dx-.004,.014,length_m),SOLE,.003)

# Common recessed hardware, facing local +Z.
func pull(p: Vector3,t:=Basis.IDENTITY):
    slab(p,Vector3(.13,.052,.008),INSET,.004,t)
    slab(p+t*Vector3(0,.009,.008),Vector3(.103,.016,.013),STEEL,.004,t)
    slab(p+t*Vector3(.041,.009,.016),Vector3(.013,.012,.004),SIGNAL,0.,t)
