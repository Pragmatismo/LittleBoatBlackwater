## Aquarius. Metres from the waterline amidships. Bow -Z, starboard +X.
## Keep the shell, removable cabin top and moving furniture separate.
extends Node3D

const IVORY = "e5d9b8"
const WHITE = "f5ebd2"
const GREEN = "729f57"
const NAVY = "173346"
const RUBBER = "15282e"
const CHROME = "a8b7b1"
const HONEY = "c48a50"
const WOOD = "956242"
const SOLE = "a87854"
const TRIM = "513c33"
const SEAT = "386464"
const PIPING = "c9c09f"
const GLASS = "325c70"
const PV = "1c364e"
const AMBER = "d99036"
const CABIN_FLOOR = -.30
const DECK = .36
# Z, half beam at the gunwale, height, longitudinal setback under the bow.
const STATIONS = [
    [-3.78,.055,1.16,1.02],[-3.49,.43,1.1,.76],[-3.04,.76,1.02,.49],
    [-2.37,1.04,.92,.26],[-1.58,1.19,.84,.11],[-.55,1.265,.77,.03],
    [.64,1.28,.72,0.],[2.18,1.235,.68,0.],[3.23,1.135,.67,-.08],[3.50,.98,.69,-.16]
]
var body := SurfaceTool.new()
var top := SurfaceTool.new()
var glass := SurfaceTool.new()
var geometry := body
var canopy := Node3D.new()
var wheel := Node3D.new()
var lids := {}
var instruments := Label3D.new()
var repeater := Label3D.new()

func _ready():
    canopy.name = "CabinTop"
    add_child(canopy)
    for batch in [body,top,glass]: batch.begin(Mesh.PRIMITIVE_TRIANGLES)
    hull()
    cabin()
    cockpit()
    bake(body,self,"HullAndInterior")
    bake(top,canopy,"Coachroof")
    bake(glass,canopy,"Windows",true)

func bake(batch: SurfaceTool, parent: Node3D, title: String, clear:=false):
    var node := MeshInstance3D.new()
    node.name = title
    batch.index()
    node.mesh = batch.commit()
    var mat := StandardMaterial3D.new()
    mat.vertex_color_use_as_albedo = true
    mat.vertex_color_is_srgb = true
    mat.cull_mode = BaseMaterial3D.CULL_DISABLED
    mat.roughness = .63
    if clear:
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.albedo_color.a = .34
        mat.roughness = .17
        node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    node.material_override = mat
    parent.add_child(node)

func tri(a: Vector3,b: Vector3,c: Vector3,colour: String):
    var n := (c-a).cross(b-a)
    if n.length_squared()<1e-12: return
    geometry.set_normal(n.normalized())
    geometry.set_color(Color(colour))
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

func chine(st: Array,side: float) -> PackedVector3Array:
    var z: float = st[0]
    var w: float = side*st[1]
    var h: float = st[2]
    var rake: float = st[3]
    return PackedVector3Array([
        Vector3(w*.84,h,z),Vector3(w,h-.025,z),Vector3(w*1.006,h-.068,z+.036*rake),
        Vector3(w*.99,h-.166,z+.13*rake),Vector3(w*.985,h-.181,z+.14*rake),
        Vector3(w*.903,.105,z+.82*rake),Vector3(w*.874,.032,z+.90*rake),
        Vector3(w*.89,-.27,z+rake*.65),Vector3(w*.845,-.425,z+rake*.52),
        Vector3(0,-.66,z+rake*.52)])

func hull():
    var shades := [IVORY,RUBBER,NAVY,"dfb164",GREEN,"57854d","34584b","243c3a",RUBBER]
    for side in [-1,1]:
        var prev := PackedVector3Array()
        for i in STATIONS.size():
            var now := chine(STATIONS[i],side)
            if i>0:
                for k in shades.size(): quad(prev[k],now[k],now[k+1],prev[k+1],shades[k])
                if i<4:
                    quad(prev[0],now[0],Vector3(0,now[0].y,now[0].z),Vector3(0,prev[0].y,prev[0].z),IVORY)
                elif i<6:
                    var a := prev[0]
                    var b := now[0]
                    quad(a,b,Vector3(side*.883,b.y,b.z),Vector3(side*.883,a.y,a.z),IVORY)
                else:
                    quad(prev[0],now[0],Vector3(now[0].x,.31,now[0].z),
                        Vector3(prev[0].x,.31,prev[0].z),"baad91")
            if i==0 or i==STATIONS.size()-1:
                for k in range(1,shades.size()):
                    var a := now[k]
                    var b := now[k+1]
                    quad(a,b,Vector3(0,b.y,b.z),Vector3(0,a.y,a.z),shades[k])
            prev = now
        # Short pulpit, stern grabs and angled quarter flashes.
        var tip := Vector3(side*.115,1.74,-3.92)
        var aft := Vector3(side*.685,1.57,-3.08)
        bar(tip,aft,.032,CHROME)
        bar(tip,Vector3(side*.19,1.12,-3.62),.032,CHROME)
        bar(aft,Vector3(side*.73,.99,-2.98),.032,CHROME)
        bar(Vector3(side*1.09,.66,2.59),Vector3(side*1.09,1.02,2.77),.03,CHROME)
        bar(Vector3(side*1.09,1.02,2.77),Vector3(side*.96,1.02,3.34),.03,CHROME)
        bar(Vector3(side*.96,1.02,3.34),Vector3(side*.96,.67,3.34),.03,CHROME)
        # Swept cockpit sides rising out of the belt line.
        var skin := [Vector3(side*1.085,.69,.41),Vector3(side*1.076,1.28,.45),
            Vector3(side*1.08,1.12,1.43),Vector3(side*1.039,.94,2.45),Vector3(side*.9,.88,3.37)]
        for i in range(1,skin.size()-1):
            var a: Vector3 = skin[i]
            var b: Vector3 = skin[i+1]
            quad(a,b,Vector3(b.x,.62,b.z),Vector3(a.x,.62,a.z),IVORY)
            bar(a,b,.044,WHITE)
        for j in 3:
            var pos := Vector3(side*1.097,.85,1.09+j*.108)
            bar(pos,pos+Vector3(0,.18,-.08),.044,NAVY)
        text_plate(Label3D.new(),Vector3(side*1.093,.825,1.91),side*PI/2,"A Q U A R I U S",.00179,NAVY)
    bar(Vector3(-.115,1.74,-3.92),Vector3(.115,1.74,-3.92),.032,CHROME)
    # Flush array on the foredeck follows its rake.
    solar(Vector3(0,1.025,-2.84),1.19,.84,.147,6,4)
    slab(Vector3(0,.769,3.363),Vector3(1.86,.315,.248),IVORY,.08)
    text_plate(Label3D.new(),Vector3(0,.363,3.48),0,"A Q U A R I U S",.0032,WHITE)
    slab(Vector3(0,.108,3.58),Vector3(1.94,.093,.39),NAVY,.12)
    slab(Vector3(0,.164,3.59),Vector3(1.86,.036,.33),SOLE,.09)

func solar(p: Vector3,w: float,d: float,rake: float,cols: int,rows: int):
    var t := Basis(Vector3.RIGHT,rake)
    slab(p,Vector3(w,.034,d),RUBBER,.025,t)
    slab(p+t.y*.019,Vector3(w-.039,.009,d-.039),"78909a",.014,t)
    var dx := (w-.056)/cols
    var dz := (d-.056)/rows
    for i in cols:
        for j in rows:
            var q := p+t*Vector3((i-(cols-1)*.5)*dx,.025,(j-(rows-1)*.5)*dz)
            var x := t.x*(dx*.5-.004)
            var z := t.z*(dz*.5-.004)
            quad(q-x-z,q+x-z,q+x+z,q-x+z,PV if (i+j)%3 else "233e5c")

func cabin():
    # The lower tub remains visible in the cutaway.
    slab(Vector3(0,CABIN_FLOOR-.03,-.744),Vector3(1.59,.06,2.295),TRIM)
    slab(Vector3(0,CABIN_FLOOR+.006,-.74),Vector3(.86,.012,2.19),SOLE)
    slab(Vector3(0,.297,-1.905),Vector3(1.67,1.24,.12),IVORY)
    slab(Vector3(0,.881,-2.13),Vector3(1.706,.082,.506),IVORY)
    for side in [-1,1]:
        slab(Vector3(side*.884,.31,-.669),Vector3(.076,1.22,2.443),IVORY)
        slab(Vector3(side*.687,.31,.504),Vector3(.535,1.22,.109),IVORY)
        slab(Vector3(side*.72,.94,.51),Vector3(.641,.66,.13),IVORY)
    for i in 3:
        slab(Vector3(0,-.215+i*.22,.458+.182*i),Vector3(.855,.23,.19),TRIM)
        slab(Vector3(0,-.095+i*.22,.458+.182*i),Vector3(.85,.026,.196),SOLE)
    # Port settee, long enough to lie along. The whole bunk top lifts.
    locker("Sofa",Vector3(-.607,-.104,-.697),Vector3(.626,.394,2.096),false)
    slab(Vector3(-.86,.39,-.692),Vector3(.138,.52,2.08),SEAT,.06,Basis(Vector3.BACK,.11))
    # Starboard sideboard below the entertainment screen.
    for i in 2:
        var z := -.565+i*.63
        cabinet("Cupboard"+str(i),z)
    slab(Vector3(.715,.513,-.253),Vector3(.545,.056,1.327),HONEY,.042)
    slab(Vector3(.815,.831,-.287),Vector3(.077,.515,.927),RUBBER,.026)
    slab(Vector3(.772,.831,-.287),Vector3(.013,.45,.86),NAVY)
    text_plate(Label3D.new(),Vector3(.763,.83,-.287),-PI/2,"A Q U A R I U S",.00176,IVORY)
    slab(Vector3(0,.475,-1.811),Vector3(.763,.445,.09),RUBBER,.022)
    text_plate(repeater,Vector3(0,.475,-1.758),0,"",.00141,"a3edcb")
    geometry = top
    # Wraparound screen and two side lights between swept pillars.
    for side in [-1,1]:
        var a := Vector3(side*.83,.905,-2.37)
        var b := Vector3(side*.792,1.46,-1.528)
        var c := Vector3(side*.953,1.539,.56)
        var d := Vector3(side*1.068,.74,.56)
        var e := Vector3(side*1.002,.837,-1.55)
        quad(a,e,Vector3(side*.887,.49,-1.55),Vector3(side*.756,.49,-2.37),IVORY)
        quad(e,d,Vector3(side*.923,.34,.56),Vector3(side*.887,.49,-1.55),IVORY)
        var low := Vector3(side*1.052,.842,-.072)
        var high := Vector3(side*.902,1.518,-.20)
        var lower_post := a.lerp(low,.387)
        var upper_post := b.lerp(high,.34)
        geometry = glass
        quad(a,b,Vector3(0,1.46,-1.528),Vector3(0,.905,-2.37),GLASS)
        quad(a,b,upper_post,lower_post,GLASS)
        quad(lower_post,upper_post,high,low,GLASS)
        geometry = top
        quad(high,c,d,low,IVORY)
        quad(a,low,Vector3(low.x,.7,low.z),Vector3(a.x,.83,a.z),IVORY)
        for pair in [[a,b],[lower_post,upper_post],[high,low],[a,low],[b,c]]:
            bar(pair[0],pair[1],.061,NAVY)
        bar(c,d,.084,IVORY)
        # Circular portlight inset in the solid aft cheek.
        var centre := Vector3(side*1.007,1.15,.203)
        var u := Vector3(side*-.028,.177,0)
        var v := Vector3(0,0,.177)
        for j in 20:
            var p := centre+u*cos(j*PI/10)+v*sin(j*PI/10)
            var q := centre+u*cos((j+1)*PI/10)+v*sin((j+1)*PI/10)
            tri(centre,p,q,NAVY)
            bar(p,q,.026,CHROME)
        # Narrow companionway returns. Open to the sky over the steps.
        quad(Vector3(side*.419,.739,.56),d,c,Vector3(side*.419,1.541,.56),IVORY)
        bar(Vector3(side*.424,.346,.58),Vector3(side*.424,1.555,.58),.053,WOOD)
    bar(Vector3(0,.906,-2.37),Vector3(0,1.46,-1.528),.056,NAVY)
    bar(Vector3(-.835,.906,-2.37),Vector3(.835,.906,-2.37),.072,NAVY)
    # Flat central roof with a shallow rake and twin panel strips.
    var tilt := Basis(Vector3.RIGHT,-.038)
    slab(Vector3(0,1.515,-.492),Vector3(2.012,.106,2.276),IVORY,.167,tilt)
    for side in [-1,1]:
        solar(Vector3(.456*side,1.594,-.548),.863,2.023,-.038,4,10)
    geometry = body

func hinge(key: String,p: Vector3) -> Node3D:
    var pivot := Node3D.new()
    pivot.name = key
    pivot.position = p
    add_child(pivot)
    lids[key] = pivot
    geometry = SurfaceTool.new()
    geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
    return pivot

func locker(key: String,p: Vector3,s: Vector3,athwart: bool):
    var half := s*.5
    slab(p-Vector3.UP*(half.y-.019),Vector3(s.x,.038,s.z),TRIM)
    for sign_x in [-1,1]:
        slab(p+Vector3(sign_x*(half.x-.017),0,0),Vector3(.034,s.y,s.z),WOOD)
        slab(p+Vector3(0,0,sign_x*(half.z-.017)),Vector3(s.x,s.y,.034),WOOD)
    var offset := Vector3(0,0,-half.z) if athwart else Vector3(half.x,0,0)
    var pivot := hinge(key,p+Vector3.UP*half.y-offset)
    slab(offset+Vector3.UP*.021,Vector3(s.x,.042,s.z),PIPING,.038)
    var pieces := 3 if athwart else 2
    for j in pieces:
        var t := (j+.5)/pieces-.5
        var cushion := Vector3(s.x/pieces-.013,.141,s.z) if athwart else Vector3(s.x,.141,s.z/pieces-.012)
        slab(offset+Vector3(0,.11,0)+(Vector3(s.x*t,0,0) if athwart else Vector3(0,0,s.z*t)),cushion,SEAT,.044)
    slab(offset*1.93+Vector3.UP*.024,Vector3(.136,.052,.12),HONEY,.012)
    if not athwart:
        slab(offset+Vector3(.027,.25,-.87),Vector3(.53,.15,.30),IVORY,.064,Basis(Vector3.RIGHT,.20))
    bake(geometry,pivot,"Cushions")
    geometry = body

func cabinet(key: String,z: float):
    slab(Vector3(.848,.09,z),Vector3(.027,.76,.58),WOOD)
    for sign_z in [-1,1]:
        slab(Vector3(.654,.09,z+sign_z*.293),Vector3(.34,.76,.022),WOOD)
    for y in [-.27,.096,.46]: slab(Vector3(.65,y,z),Vector3(.36,.029,.59),HONEY)
    var pivot := hinge(key,Vector3(.462,-.246,z))
    slab(Vector3(0,.343,0),Vector3(.031,.689,.56),WOOD,.012)
    slab(Vector3(-.024,.578,0),Vector3(.044,.045,.192),HONEY,.016)
    bake(geometry,pivot,"Door")
    geometry = body

func cockpit():
    slab(Vector3(0,.288,2.104),Vector3(2.082,.144,2.449),SOLE,.14)
    for side in [-1,1]:
        slab(Vector3(side*.743,.29,.723),Vector3(.632,.14,.376),SOLE)
        slab(Vector3(side*.84,.883,3.211),Vector3(.13,.25,.24),IVORY,.037)
    locker("Bench",Vector3(0,.497,2.936),Vector3(1.83,.276,.576),true)
    slab(Vector3(0,.863,3.249),Vector3(1.873,.365,.136),SEAT,.067)
    solar(Vector3(0,.944,3.411),1.72,.18,0.,9,1)
    # A low port lounger and a higher bucket seat at the helm.
    slab(Vector3(-.776,.502,1.387),Vector3(.521,.299,1.472),IVORY,.05)
    slab(Vector3(-.773,.68,1.39),Vector3(.566,.152,1.491),PIPING,.076)
    slab(Vector3(-.994,.858,1.397),Vector3(.104,.413,1.469),SEAT,.046)
    slab(Vector3(-.776,.832,.736),Vector3(.522,.386,.133),SEAT,.056)
    slab(Vector3(.719,.672,1.729),Vector3(.24,.628,.27),NAVY,.054)
    slab(Vector3(.719,.973,1.707),Vector3(.6,.11,.599),IVORY,.084)
    slab(Vector3(.719,1.081,1.712),Vector3(.55,.132,.551),SEAT,.082)
    slab(Vector3(.719,1.301,1.964),Vector3(.575,.54,.126),PIPING,.061,Basis(Vector3.RIGHT,.16))
    slab(Vector3(.719,1.31,1.926),Vector3(.493,.45,.135),SEAT,.059,Basis(Vector3.RIGHT,.16))
    # Compact binnacle above the companionway shoulder.
    slab(Vector3(.734,.918,.702),Vector3(.617,.755,.294),IVORY,.061)
    slab(Vector3(.735,1.29,.809),Vector3(.618,.226,.397),NAVY,.056)
    slab(Vector3(.719,1.5,.768),Vector3(.595,.265,.108),RUBBER,.024)
    text_plate(instruments,Vector3(.719,1.5,.827),0,"",.00099,"9cf7cd")
    bar(Vector3(.719,1.249,.918),Vector3(.719,1.307,1.084),.074,CHROME)
    wheel.position = Vector3(.719,1.307,1.084)
    add_child(wheel)
    geometry = SurfaceTool.new()
    geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 24:
        var a := Vector3.RIGHT.rotated(Vector3.BACK,i*TAU/24.)*.193
        var b := Vector3.RIGHT.rotated(Vector3.BACK,(i+1)*TAU/24.)*.193
        bar(a,b,.031,RUBBER)
        if i%8==2: bar(Vector3.ZERO,a,.028,CHROME)
    slab(Vector3.ZERO,Vector3(.074,.074,.05),HONEY,.013)
    bake(geometry,wheel,"Rim")
    geometry = body

func display(craft):
    var heading := roundi(rad_to_deg(craft.angle)+450)%360
    var speed: float = craft.velocity.length()*craft.KNOTS
    var line := "%03d°    %.1f kn\n%.2f m    %d%%" % [heading,speed,craft.clearance,roundi(100.*craft.wh/craft.CAPACITY)]
    if line!=instruments.text:
        instruments.text = line
        repeater.text = line
    wheel.rotation.z = -craft.helm*1.9
