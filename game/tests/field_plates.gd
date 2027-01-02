## Orthographic study prints, from live posed meshes. No GPU or display required.
extends SceneTree
const W := 1280
const H := 768
var eye := Vector3(.21,.17,1.).normalized()
var right := Vector3.UP.cross(eye).normalized()
var up := eye.cross(right)
var vertices := PackedVector3Array()
var inks := PackedColorArray()
var depth := PackedFloat32Array()
var image: Image

func capture(mesh: ArrayMesh,frame: Transform3D):
    var a := mesh.surface_get_arrays(0)
    var points: PackedVector3Array = frame*a[Mesh.ARRAY_VERTEX]
    var colours: PackedColorArray = a[Mesh.ARRAY_COLOR]
    for index in a[Mesh.ARRAY_INDEX]:
        var p := points[index]
        vertices.append(Vector3(p.dot(right),-p.dot(up),p.dot(eye)))
        inks.append(colours[index])

func triangle(a: Vector3,b: Vector3,c: Vector3,colour: Color):
    var e := b-a
    var f := c-a
    var normal := e.cross(f)
    if absf(normal.z)<.01: return
    var lit := normal.normalized()*signf(normal.z)
    var light := .70+.30*lit.dot(Vector3(.36,-.76,.54))
    var ink := Color(colour.r*light,colour.g*light,colour.b*light,1.)
    for y in range(floori(minf(a.y,minf(b.y,c.y))),ceili(maxf(a.y,maxf(b.y,c.y)))+1):
        for x in range(floori(minf(a.x,minf(b.x,c.x))),ceili(maxf(a.x,maxf(b.x,c.x)))+1):
            var u := ((x-a.x)*f.y-(y-a.y)*f.x)/normal.z
            var v := ((y-a.y)*e.x-(x-a.x)*e.y)/normal.z
            if u<0 or v<0 or u+v>1: continue
            var z := a.z+e.z*u+f.z*v
            var i := x+y*W
            if z<=depth[i]: continue
            image.set_pixel(x,y,ink)
            depth[i] = z

func print_study(form: String) -> Error:
    image = Image.create(W,H,false,Image.FORMAT_RGB8)
    image.fill(Color("b4ccca"))
    depth.resize(W*H)
    depth.fill(-INF)
    var box := AABB(vertices[0],Vector3.ZERO)
    for p in vertices: box = box.expand(p)
    var size := .92*minf(W/box.size.x,H/box.size.y)
    for i in vertices.size():
        vertices[i] = (vertices[i]-box.get_center())*size+Vector3(W*.5,H*.5,0)
    for i in range(0,vertices.size(),3):
        triangle(vertices[i],vertices[i+1],vertices[i+2],inks[i])
    image.resize(W/2,H/2,Image.INTERPOLATE_LANCZOS)
    vertices.clear()
    inks.clear()
    return image.save_webp("res://book/june/"+form+".webp",false,.95)

func _initialize():
    var forms = JSON.parse_string(FileAccess.get_file_as_string("res://book/june.json"))
    var actions := {"curlew":"walk","lapwing":"walk","mallard":"swim","oystercatcher":"walk",
        "kingfisher":"perch","harrier":"glide","peregrine":"glide","egret":"stalk","tern":"flypatrol","cormorant":"perch","shelduck":"wade",
        "greylag":"watch","swan":"swim","knot":"walk","starling":"walk","pintail":"swim","brent":"walk","blackhead":"walk","grebe":"swim"}
    for key in actions:
        var only := OS.get_cmdline_user_args()
        if not only.is_empty() and key not in only: continue
        for form in forms[key].forms:
            if key in ["egret","tern","cormorant","shelduck"] and form==key: continue
            var parent := Node3D.new()
            var rig = preload("res://birds/pose.gd").new(parent,key,null,1,form)
            rig.capture = capture
            var b = preload("res://birds/bird.gd").new()
            b.key = key
            b.action = actions[key]
            b.duration = 5.
            if key in ["harrier","peregrine"]:
                b = preload("res://birds/raptor.gd").new(key)
                b.bank = -.72
                b.action = "glide"
            var yaw := -.74 if form=="kingfisher_male" else 0.
            rig.pose(b,Vector3.ZERO,yaw,.045 if key=="greylag" else .44,.48,true)
            parent.free()
            if print_study(form)!=OK:
                quit(1)
                return
    quit()
