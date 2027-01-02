## Static waterfront furniture. All linework uses the same east/south metre
## frame as the bed. Earth defences are already in the terrain raster.
extends RefCounted

const PATH_COLOURS = {"hard":"aea697","earth":"b3a07e","grass":"999455","steps":"979083"}
const TIMBER = "493e32"
const METAL = "344347"
const STONE = "827869"
const CAP = "bdb39e"
const PALE = "eee5d0"
class PathTile:
    var mesh := SurfaceTool.new()
    var vertices := 0

    func _init():
        mesh.begin(Mesh.PRIMITIVE_TRIANGLES)

var f
var paths := {}
var origin: Vector2
var axis: Vector2
var side: Vector2
var yaw: Vector3

func build(front):
    f = front
    var region = f.v.water.margin
    var db: Dictionary = region.banks
    origin = region.lock_outer
    axis = region.lock_axis
    side = Vector2(-axis.y,axis.x)
    yaw = Vector3(0,-axis.angle(),0)
    for path in db.paths:
        # The three foot crossings are carried on the gates.
        if path[0] not in ["w43123095","w43123097","w143620029"]:
            ribbon(path[4],path[3],PATH_COLOURS[path[2]])
    for track in preload("res://fleet/marconi.gd").TRACKS:
        ribbon(track,3.65,"c6b590")
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://view/front.gdshader")
    f.v.materials.append(mat)
    for tile in paths.values():
        var part := MeshInstance3D.new()
        part.mesh=tile.mesh.commit()
        part.material_override=mat
        part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        part.visibility_range_end=1800.
        f.v.add_child(part)
    paths.clear()
    for wall in db.walls:
        boundary(wall[4],wall[1],wall[2],wall[3])
    for fence in db.fences: boundary(fence[2],fence[1])
    for bench in db.benches: seat(bench)
    for gate in db.barriers: crossing(gate)
    for arm in db.arms: boundary(arm,"breakwater",3.35,3.35)
    lock(db.lock)

# Batch by 512 m square so a narrow track on the far side of Osea costs
# nothing at Hythe. Sample the crown too, or paths sink into convex crests.
func path_tile(key: Vector2i) -> PathTile:
    if not paths.has(key):
        paths[key]=PathTile.new()
    return paths[key]

func ribbon(line: Array,width: float,paint: String):
    var a: Vector2 = f.point(line[0])
    var tangent: Vector2 = a.direction_to(f.point(line[1]))
    var edge := tangent.orthogonal()*width*.5
    var left: Vector3 = f.at(a+edge,.06)
    var mid: Vector3 = f.at(a,.075)
    var right: Vector3 = f.at(a-edge,.06)
    var surface := Color(paint)
    var verge := surface.darkened(.17)
    for i in range(1,line.size()):
        var b: Vector2 = f.point(line[i])
        var dir := a.direction_to(b)
        var after: Vector2 = b.direction_to(f.point(line[i+1])) if i+1<line.size() else dir
        var join := (dir+after).normalized()
        var end := join.orthogonal()*width*.5/maxf(.68,join.dot(dir))
        var count := ceili(a.distance_to(b)/(1. if f.v.water.Region.HYTHE.has_point(a) else 2.))
        if count==0: continue
        var tile := path_tile(Vector2i(a/512.))
        var mesh := tile.mesh
        var first := tile.vertices
        tile.vertices+=3*(count+1)
        for j in count:
            var u := float(j+1)/count
            var p := a.lerp(b,u)
            var n := edge.lerp(end,u)
            var l: Vector3 = f.at(p+n,.06)
            var m: Vector3 = f.at(p,.075)
            var r: Vector3 = f.at(p-n,.06)
            var normal := (right-left).cross(m-mid).normalized()
            mesh.set_normal(normal)
            if j==0:
                mesh.set_color(verge)
                mesh.add_vertex(left)
                mesh.set_color(surface)
                mesh.add_vertex(mid)
                mesh.set_color(verge)
                mesh.add_vertex(right)
            mesh.set_color(verge)
            mesh.add_vertex(l)
            mesh.set_color(surface)
            mesh.add_vertex(m)
            mesh.set_color(verge)
            mesh.add_vertex(r)
            for k in [0,3,1,1,3,4,1,4,2,2,4,5]: mesh.add_index(first+k)
            first+=3
            left=l
            mid=m
            right=r
        edge=end
        a=b

func boundary(line: Array,kind: String,up:=0.,down:=0.):
    var length := 0.
    for i in range(1,line.size()):
        length += f.point(line[i]).distance_to(f.point(line[i-1]))
    var distance := 0.
    var piles := kind=="breakwater"
    var flood := kind=="Flood Gate"
    var paint := TIMBER if piles else ("596961" if flood else STONE)
    for i in range(1,line.size()):
        var a: Vector2 = f.point(line[i-1])
        var b: Vector2 = f.point(line[i])
        var angle := Vector3(0,-(b-a).angle(),0)
        var count := ceili(a.distance_to(b)/(1.1 if piles else 3.))
        for j in count:
            var p: Vector3 = f.at(a.lerp(b,float(j)/count))
            var q: Vector3 = f.at(a.lerp(b,float(j+1)/count))
            var dx := a.distance_to(b)/count
            var t := (distance+dx*.5)/length
            distance+=dx
            if kind=="fence":
                f.box(p+Vector3.UP*.5,Vector3(.11,1.28,.11),TIMBER)
                for y in [.54,1.]:
                    f.rod(p+Vector3.UP*y,q+Vector3.UP*y,.072,"756857")
                continue
            var c := (p+q)*.5
            var crest := lerpf(up,down,t) if up>0 and down>0 else c.y+1.05
            var toe := minf(minf(p.y,q.y)-.75,crest-.25)
            var thick := .85 if piles else (.26 if kind=="wall" else .48)
            c.y=crest
            f.v.prop(c-Vector3.UP*(crest-toe)*.5,Vector3(dx+.09,crest-toe,thick),paint,angle)
            f.v.prop(c,Vector3(dx+.12,.13,thick+.1),METAL if flood or piles else CAP,angle)
            if piles or flood:
                f.v.prop(c-Vector3.UP*((crest-toe)*.5-.12),Vector3(.18,crest-toe,thick+.24),METAL,angle)

func seat(item: Array):
    var base: Vector3 = f.at(f.point(item[1]))
    var turn := Vector3(0,-item[2],0)
    var width := 2.16 if item[4] else 1.72
    for d in [-1,1]:
        var foot := base+Vector3(d*width*.39,0,0).rotated(Vector3.UP,turn.y)
        f.v.prop(foot+Vector3.UP*.11,Vector3(.09,.65,.35),METAL,turn)
        f.v.prop(foot+Vector3.UP*.4,Vector3(.11,.07,.57),METAL,turn)
        if item[3]:
            f.v.prop(foot+Vector3(0,.64,-.26).rotated(Vector3.UP,turn.y),Vector3(.08,.64,.08),METAL,turn)
    for i in (7 if item[3] else 4):
        var off := Vector3(0,.46,i*.135-.2) if i<4 else Vector3(0,.61+(i-4)*.14,-.2)
        var size := Vector3(width,.055,.119) if i<4 else Vector3(width,.119,.055)
        f.v.prop(base+off.rotated(Vector3.UP,turn.y),size,"8f6645",turn)

func crossing(item: Array):
    var base: Vector3 = f.at(f.point(item[1]))
    var across := Vector3(0,0,.9).rotated(Vector3.UP,-item[2])
    for sign_x in [-1,1]:
        f.box(base+across*sign_x+Vector3.UP*.51,Vector3(.15,1.52,.15),TIMBER)
    for h in [.42,.75,1.08]:
        f.rod(base-across+Vector3.UP*h,base+across+Vector3.UP*h,.095,TIMBER)
    if item[3]=="stile":
        f.v.prop(base+Vector3.UP*.49,Vector3(1.25,.12,.3),CAP,Vector3(0,-item[2],0))
    else:
        f.rod(base-across+Vector3.UP*.4,base+across+Vector3.UP*1.08,.09,TIMBER)

func local(x: float,y: float,z: float) -> Vector3:
    var p := origin+axis*x+side*z
    return Vector3(p.x,y,p.y)

func lock(gates: Array):
    var pool := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size=Vector2(55,7.5)
    pool.mesh=plane
    pool.rotation=yaw
    pool.position=local(-27.5,3.45,0)
    pool.material_override=f.v.lake_material
    f.v.add_child(pool)
    for s in [-1,1]:
        f.v.prop(local(-25,1.42,4.3*s),Vector3(60,5.4,1.1),"705344",yaw)
        f.v.prop(local(-25,4.15,4.3*s),Vector3(60,.18,1.24),CAP,yaw)
        for j in 10:
            var bollard := local(3.-j*6.2,4.24,4.4*s)
            f.box(bollard+Vector3.UP*.15,Vector3(.25,.33,.25),METAL)
            f.box(bollard+Vector3.UP*.34,Vector3(.37,.07,.37),PALE)
        for x in [-38.,-10.]:
            for rail in [x-.25,x+.25]:
                f.rod(local(rail,3.4,s*3.62),local(rail,4.91,s*3.62),.055,METAL)
            for j in 5:
                f.rod(local(x-.25,3.51+j*.28,s*3.62),local(x+.25,3.51+j*.28,s*3.62),.05,METAL)
    for gate in gates:
        var x := axis.dot(f.point(gate)-origin)
        for s in [-1,1]:
            var hinge := local(x-.92,4.23,s*3.77)
            var mitre := local(x,4.23,0)
            var turn := Vector3(0,-Vector2(mitre.x-hinge.x,mitre.z-hinge.z).angle(),0)
            var centre := (hinge+mitre)*.5
            f.v.prop(centre-Vector3.UP*2.72,Vector3(3.94,5.42,.42),TIMBER,turn)
            f.v.prop(centre,Vector3(3.96,.1,.84),"97866a",turn)
            var forward := Vector3(axis.x,0,axis.y)
            for h in [.28,1.24,2.32,3.44,4.6]:
                f.v.prop(centre-Vector3.UP*h,Vector3(3.98,.19,.64),METAL,turn)
            f.rod(hinge+forward*.34-Vector3.UP*3.4,mitre+forward*.34-Vector3.UP*.3,.16,"766350")
            var beam := hinge+(hinge-mitre)*.79
            f.v.prop((hinge+beam)*.5+Vector3.UP*.28,Vector3(3.1,.36,.36),PALE,turn)
            f.v.prop(beam+Vector3.UP*.28,Vector3(.74,.46,.43),METAL,turn)
            for j in 4:
                var foot := hinge.lerp(mitre,j/3.)+forward*.32
                f.rod(foot,foot+Vector3.UP*1.04,.055,METAL)
            for h in [.56,1.04]:
                var off: Vector3 = forward*.32+Vector3.UP*h
                f.rod(hinge+off,mitre+off,.06,PALE)
