## Waterfront silhouettes, scaled for recognition from a small boat.
extends RefCounted

const Town = preload("res://maldon.gd")
const CREAM = "f3e5c7"
const SLATE = "394346"
const TAR = "232d32"
const BRICK = "934e38"
const GLASS = "314d58"
const CLAY = "875241"
const IRON = "36484b"
const BRONZE = "385048"
const OAK = "805634"
var v
var offset := Vector3.ZERO
var rng := RandomNumberGenerator.new()
var land := SurfaceTool.new()
var afloat := SurfaceTool.new()

func build(scene):
    v = scene
    rng.seed = 1791
    for mesh in [land,afloat]: mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
    skyline()
    hythe()
    promenade()
    haven()
    # The east berth is a game convenience for comparing tides.
    box(Vector3(323,.21,34),Vector3(22,.47,3.9),TAR,true)
    for i in 73:
        box(Vector3(312.2+i*.3,.465,34),Vector3(.287,.1,3.9),["9e785a","936f50","a47a57"][i%3],true)
    for x in [313,333]:
        box(Vector3(x,1,32.2),Vector3(.25,7,.25),TAR)
        box(Vector3(x,4.6,32.2),Vector3(.28,.36,.28),CREAM)
    for i in 5:
        var p: Vector2 = Town.ROUTE[i]
        var side_offset := Vector3(9,0,0) if i>=3 else Vector3(0,0,10)
        for side in [-1,1]:
            var at: Vector3 = Vector3(p.x,0,p.y)+side_offset*side
            v.buoy(Vector2(at.x,at.z),"257254" if side==1 else "c54125")
    finish()

func finish():
    var mat := ShaderMaterial.new()
    mat.shader = preload("res://view/front.gdshader")
    v.materials.append(mat)
    for mesh in [land,afloat]:
        var node := MeshInstance3D.new()
        node.mesh = mesh.commit()
        node.material_override = mat
        var parent: Node3D = v.tide if mesh==afloat else v
        parent.add_child(node)

func box(p: Vector3, size: Vector3, paint: String, floating:=false):
    v.prop(p+offset,size,paint,Vector3.ZERO,floating)

func rod(a: Vector3,b: Vector3,w: float,paint: String,floating:=false):
    var axis := (b-a).normalized()
    v.prop((a+b)*.5+offset,Vector3(w,a.distance_to(b),w),paint,Basis(Quaternion(Vector3.UP,axis)).get_euler(),floating,true)

func face(a: Vector3,b: Vector3,c: Vector3,paint: String,floating:=false):
    var st := afloat if floating else land
    var normal := (c-a).cross(b-a).normalized()
    st.set_normal(normal)
    st.set_color(Color(paint))
    for p in [a,b,c]: st.add_vertex(p+offset)

func quad(a,b,c,d,paint,f:=false):
    face(a,b,c,paint,f)
    face(a,c,d,paint,f)

func cone(p: Vector3,r: float,h: float,count: int,paint: String):
    for i in count:
        var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*i/count)*r
        var b := a.rotated(Vector3.UP,TAU/count)
        face(p+a,p+b,p+Vector3(0,h,0),paint)

# Eaves run north-south. The gables are visible coming up the river.
func house(base: Vector3,w: float,d: float,h: float,wall: String,roof: String,detail:=false):
    box(base+Vector3(0,h*.5,0),Vector3(w,h,d),wall)
    var ridge := base+Vector3(0,h+w*.36,0)
    var edge := Vector3(0,0,d*.5+.34)
    for side in [-1,1]:
        var eave := base+Vector3(side*(w*.5+.34),h-.18,0)
        quad(eave-edge,eave+edge,ridge+edge,ridge-edge,roof)
        var g := base+Vector3(0,h,side*d*.5)
        face(g+Vector3(-w*.5,0,0),g+Vector3(w*.5,0,0),g+Vector3(0,w*.36,0),wall)
    box(base+Vector3(-.11*w,h+.33*w,d*.27),Vector3(.92,2.65,1.15),BRICK)
    if detail:
        box(base+Vector3(w*.5+.1,h+.03,0),Vector3(.26,.24,d+.45),"eadcbf")
        box(base+Vector3(w*.5+.12,.32,0),Vector3(.26,.62,d),"736854")
        for side in [-1,1]:
            for level in [1.8,4.58]:
                for j in [-1,1]:
                    box(base+Vector3(j*1.82,level,side*(d*.5+.02)),Vector3(1.43,1.75,.15),GLASS)
    for i in (4 if detail else 2):
        for floor_i in (2 if h>5 else 1):
            var pt := base+Vector3(w*.5+.035,h*.28+floor_i*h*.46,d*((i+.5)/(4. if detail else 2.)-.5))
            if detail:
                box(pt,Vector3(.12,1.91,1.52),CREAM)
                box(pt+Vector3(.075,0,0),Vector3(.09,1.65,1.29),GLASS)
                box(pt+Vector3(.13,0,0),Vector3(.05,1.67,.085),CREAM)
                box(pt+Vector3(.13,.16,0),Vector3(.05,.08,1.3),CREAM)
            else: box(pt,Vector3(.13,1.48,1.19),GLASS)

func church(p: Vector3, upper: bool):
    var stone := "8d644e" if not upper else "8e8070"
    var tower := p+Vector3(-6,0,0)
    box(p+Vector3(6,5,0),Vector3(25,10,13),stone)
    for side in [-1,1]:
        var r := p+Vector3(0,10,side*7)
        quad(r+Vector3(-7,0,0),r+Vector3(19,0,0),p+Vector3(19,16,0),p+Vector3(-7,16,0),"64463a")
        for i in 4:
            var a := p+Vector3(i*5,3.3,side*6.54)
            box(a,Vector3(2.3,4.3,.15),GLASS)
            face(a+Vector3(-1.15,2.15,0),a+Vector3(1.15,2.15,0),a+Vector3(0,3.8,0),GLASS)
            box(a+Vector3(2.55,-.1,0),Vector3(.8,7.2,1.5),stone)
    face(p+Vector3(18.5,10,-7),p+Vector3(18.5,10,7),p+Vector3(18.5,16,0),stone)
    for i in [-1,1]:
        box(p+Vector3(18.75,4.29,i*5.41),Vector3(1.48,8.73,1.18),"a28469")
    box(p+Vector3(18.71,.66,0),Vector3(.7,1.6,13.3),"795f4b")
    for i in [-1,0,1]:
        var a := p+Vector3(18.59,6,1.68*i)
        box(a,Vector3(.2,5,1.25),GLASS)
        face(a+Vector3(.11,2.5,-.63),a+Vector3(.11,2.5,.63),a+Vector3(.11,4,0),GLASS)
    box(tower+Vector3(0,10,0),Vector3(9,20,9),stone)
    for i in [-1,1]:
        for j in [-1,1]:
            box(tower+Vector3(i*4.36,7,j*4.36),Vector3(1.48,14,1.48),"a08468")
        for j in range(-4,5,2):
            box(tower+Vector3(i*4.17,20.51,j),Vector3(.82,1.1,1.05),stone)
            box(tower+Vector3(j,20.51,i*4.17),Vector3(1.05,1.1,.82),stone)
        box(tower+Vector3(i*4.52,16.3,0),Vector3(.16,2.95,1.4),TAR)
        box(tower+Vector3(0,16.3,i*4.52),Vector3(1.4,2.95,.16),TAR)
    for h in [12.,18.9]: box(tower+Vector3(0,h,0),Vector3(9.42,.32,9.42),"bda283")
    rod(tower+Vector3(0,20,0),tower+Vector3(0,24,0),3.6,CREAM)
    cone(tower+Vector3(0,23.8,0),3 if not upper else 4.7,9 if not upper else 15,8,SLATE)
    rod(tower+Vector3(0,31,0),tower+Vector3(0,35 if not upper else 40,0),.15,"bd9043")

func tree(x: float,z: float,h: float):
    var a := Vector3(x,v.water.bottom(Vector2(x,z))-.3,z)
    rod(a,a+Vector3(0,h*.72,0),h*.08,"514539")
    for i in 3:
        v.prop(a+Vector3((i-1)*.18*h,h*(.63+.12*(i%2)),rng.randf_range(-.9,.9)),Vector3(.53,.65,.56)*h,
            ["526646","576431","738047"][i],Vector3(.2,.6,.14),false,true)

func skyline():
    for i in 10:
        for j in 27:
            var x := -313.-i*22.+rng.randf_range(-3.,3.)
            var z := -270.+j*16.+rng.randf_range(-2.,2.)
            if (absf(z+44)<21 and i<5) or (absf(z+173)<23 and i>6): continue
            var h: float = v.water.bottom(Vector2(x,z))
            if rng.randf()<.16:
                tree(x,z,rng.randf_range(8,16))
            else:
                house(Vector3(x,h-1.4,z),rng.randf_range(8,13),rng.randf_range(10,15),rng.randf_range(6,11),
                    [CREAM,"d8bd8e","bb835e","a96450","d9cebc","78584a"][rng.randi()%6],
                    [SLATE,"664b42",CLAY,"615b55"][rng.randi()%4],i==0)
    church(Vector3(-341,5,-44),false)
    church(Vector3(-508,28,-172),true)
    # A third, square tower on the ridge.
    box(Vector3(-463,34,-211),Vector3(10,21,11),"846650")
    box(Vector3(-463,44,-211),Vector3(11,.8,12),"d1b79a")

# A ring of short planks cut back sharply at the bow and stern.
func hull(p: Vector3,l: float,w: float,h: float,paint: String,f:=true):
    var ring := [Vector3(0,0,-.52),Vector3(.37,0,-.433),Vector3(.5,0,-.28),Vector3(.5,0,.32),Vector3(.38,0,.49),
        Vector3(-.38,0,.49),Vector3(-.5,0,.32),Vector3(-.5,0,-.28),Vector3(-.37,0,-.433)]
    for i in ring.size():
        var a: Vector3 = ring[i]*Vector3(w,0,l)
        var b: Vector3 = ring[(i+1)%ring.size()]*Vector3(w,0,l)
        var top := p+Vector3(0,h,0)
        var keel := p-Vector3(0,h*.8,0)
        quad(top+a,top+b,keel+b*.78,keel+a*.78,paint,f)
        face(top,top+a,top+b,"8e6a48",f)
        rod(top+a,top+b,.11,CREAM,f)

func barge(z: float,paint: String,x:=-284.6):
    var p := Vector3(x,0,z)
    hull(p,31,6.8,1.25,TAR)
    box(p+Vector3(0,1.56,-1),Vector3(4.72,.55,14),paint,true)
    box(p+Vector3(0,2,10),Vector3(4.75,1.65,4),CREAM,true)
    box(p+Vector3(0,2.47,10),Vector3(4.8,.58,4.15),GLASS,true)
    box(p+Vector3(0,2.93,10),Vector3(5.1,.24,4.5),SLATE,true)
    for i in [-1,1]:
        box(p+Vector3(i*3.5,1.,2),Vector3(.26,2.56,4.12),"704023",true)
        for j in range(-12,15,3): rod(p+Vector3(i*3,1.25,j),p+Vector3(i*3,2.11,j),.072,CREAM,true)
        rod(p+Vector3(i*3,2.1,-12),p+Vector3(i*3,2.1,13),.06,CREAM,true)
    for j in [-6,12]:
        var s := 1. if j<0 else .51
        var foot := p+Vector3(0,1.3,j)
        var peak := foot+Vector3(0,25,1)*s
        var spar := foot+Vector3(0,17,11)*s
        rod(foot,peak,.42*s,OAK,true)
        rod(foot,spar,.31*s,OAK,true)
        rod(foot+Vector3(0,1,1)*s,spar,.89*s,paint,true)
        rod(peak,spar,.085,TAR,true)
        rod(peak,p+Vector3(0,1.4,-15),.083,TAR,true)
        for side in [-1,1]:
            rod(peak,foot+Vector3(3.1*side,0,2),.072,TAR,true)
            rod(spar,p+Vector3(side*2,1.34,14),.07,TAR,true)
        face(peak,peak-Vector3(0,1.34,0)*s,peak+Vector3(.48,-.66,3.5)*s,"c54d2e",true)

func signboard(p: Vector3,words: String):
    box(p,Vector3(.22,1.32,10.6),"223936")
    var label := Label3D.new()
    label.text = words
    label.font_size = 68
    label.pixel_size = .015
    label.modulate = Color("ffe4a4")
    label.position = p+offset+Vector3(.16,0,0)
    label.rotation.y = PI/2
    v.add_child(label)

func hythe():
    box(Vector3(-291,.4,-104),Vector3(2.4,6.65,143),"514940")
    box(Vector3(-296,3.67,-104),Vector3(12,.42,143),"a39680")
    for z in range(-173,-33,4):
        box(Vector3(-289.61,1,z),Vector3(.5,7.36,.57),"544137")
        box(Vector3(-289.61,4.67,z),Vector3(.61,.18,.66),CREAM)
    house(Vector3(-304,3.78,-98),10,17,6.95,"e9d6aa","65473d",true)
    signboard(Vector3(-298.7,7.31,-98),"THE QUEEN’S HEAD")
    box(Vector3(-298.88,5.07,-98),Vector3(.55,2.58,1.76),"21423b")
    for z in [-105,-102,-94,-91]:
        box(Vector3(-295,4.66,z),Vector3(1.96,.16,1.3),OAK)
        for side in [-1,1]:
            box(Vector3(-295,4.2,z+side*.81),Vector3(1.98,.19,.39),OAK)
            box(Vector3(-295+side*.6,4.16,z),Vector3(.12,1.02,.4),OAK)
    for z in [-166,-148,-128,-66,-49]:
        if z==-49: continue
        house(Vector3(-302,3.72,z),9,14,5.8,["344043","e5d5b6","542f25"][absi(z)%3],CLAY,true)
    barge(-115,"953e2f")
    barge(-71,"a65339")
    for z in [-133,-90,-52]:
        rod(Vector3(-290,3.98,z),Vector3(-288,3.98,z),.14,"cbb992")
    for i in range(12):
        tree(-311-rng.randf_range(2,10),-30+i*3,rng.randf_range(5,9))
    house(Vector3(-310,3.8,-34),8,10,4.7,"54483d",SLATE,true)

func lake(c: Vector3,rx: float,rz: float,model: bool):
    var basin := SurfaceTool.new()
    basin.begin(Mesh.PRIMITIVE_TRIANGLES)
    if not v.lake_material:
        v.lake_material = ShaderMaterial.new()
        v.lake_material.shader = preload("res://view/lake.gdshader")
        v.lake_material.set_shader_parameter("grain",v.grain)
    for j in 40:
        var a := TAU*j/40.
        var b := TAU*(j+1)/40.
        var p := c+Vector3(rx*cos(a),0,rz*sin(a))
        var q := c+Vector3(rx*cos(b),0,rz*sin(b))
        for a_point in [c,p,q]: basin.add_vertex(a_point)
        quad(p,q,q-Vector3.UP*1.3,p-Vector3.UP*1.3,"746f5a")
        rod(p,q,.47,"c3bca3")
        if not model:
            rod(p,p+Vector3.UP,.095,IRON)
            rod(p+Vector3.UP,q+Vector3.UP,.076,IRON)
    var water := MeshInstance3D.new()
    water.mesh = basin.commit()
    water.material_override = v.lake_material
    v.add_child(water)
    if model:
        for i in 4:
            var p := c+Vector3(i*6-9,.06,sin(i*5.)*3)
            box(p,Vector3(1.3,.15,.44),BRICK)
            face(p,p+Vector3(0,1.39,0),p+Vector3(.83,.1,0),CREAM)

func promenade():
    for x in range(-290,248,2):
        var a := Town.wall(x)
        var b := Town.wall(x+2)
        var mid := Vector3(x+1,3.41,(a+b)*.5)
        var ang := atan2(b-a,2.)
        var width := 2./cos(ang)+.06
        v.prop(mid+Vector3(0,0,3.6),Vector3(width,.28,7.4),"b8a885",Vector3(0,-ang,0))
        v.prop(mid+Vector3(0,-1.7,0),Vector3(width,4.1,2.22),"726c5b",Vector3(0,-ang,0))
        v.prop(mid+Vector3(0,.24,-.06),Vector3(width,.22,1.56),"a79e8f",Vector3(0,-ang,0))
        if x%24==0:
            for j in [-1,1]:
                var leg := mid+Vector3(j*1.1,0,0)
                rod(leg,leg+Vector3(0,1.38,0),.094,IRON)
                rod(leg+Vector3(0,1.38,0),leg+Vector3(0,-1.95,-3.3),.098,IRON)
                box(mid+Vector3(j*.7,.4,4),Vector3(.14,.64,.37),IRON)
            box(mid+Vector3(0,.74,4),Vector3(2,.16,.59),OAK)
            box(mid+Vector3(0,1.1,4.32),Vector3(2,.59,.1),OAK)
        if x%6==0:
            box(mid+Vector3(0,-1.62,-1.16),Vector3(.17,3.9,.18),"645a49")
    lake(Vector3(-126,4.4,91),45,30,false)
    lake(Vector3(98,4.12,55),38,8.2,true)
    for x in range(-178,145,11):
        for row in 2:
            var z := rng.randf_range(134,160) if row else rng.randf_range(70,100)
            if z<128 and x< -66: continue
            tree(x,z,rng.randf_range(6,14))
    for i in 44:
        var x := rng.randf_range(-277,-192)
        tree(x,Town.wall(x)+rng.randf_range(18,82),rng.randf_range(7,15))
    for x in [-55,-31,14]:
        var p := Vector3(x,4.,60)
        box(p+Vector3(0,1.29,0),Vector3(7,2.8,5),"31585a")
        box(p+Vector3(0,1.7,-2.52),Vector3(5,1,.17),CREAM)
        cone(p+Vector3(0,2.7,0),5.4,2.2,8,SLATE)
    # Bronze silhouette on a rough stone plinth, shield and upright spear.
    statue(Vector3(242,3.55,70))

func statue(s: Vector3):
    box(s+Vector3(0,.38,0),Vector3(3.4,.84,3.3),"afa58e")
    box(s+Vector3(0,1.17,0),Vector3(2.28,1.05,2.18),"94856d")
    for side in [-1,1]:
        rod(s+Vector3(.54*side,1.63,.45*side),s+Vector3(.22*side,3.45,.22*side),.48,BRONZE)
    rod(s+Vector3(0,3.01,0),s+Vector3(0,4.95,0),1.24,BRONZE)
    rod(s+Vector3(.16,4.92,0),s+Vector3(.16,5.79,0),.76,BRONZE)
    cone(s+Vector3(.16,5.68,0),.52,.36,9,BRONZE)
    rod(s+Vector3(0,4.68,0),s+Vector3(1.26,5.52,-.72),.34,BRONZE)
    rod(s+Vector3(1.24,3.82,-.7),s+Vector3(1.28,7.97,-.74),.11,BRONZE)
    cone(s+Vector3(1.28,7.97,-.74),.17,.61,6,BRONZE)
    rod(s+Vector3(.42,4.16,.71),s+Vector3(.76,4.16,.83),2.,BRONZE)
    face(s+Vector3(-.35,4.92,-.36),s+Vector3(-2.08,2.77,-.4),s+Vector3(-.21,3.28,.48),BRONZE)

func haven():
    clubhouse()
    wreck_at(Vector3(227,-.52,108))
    moorings()

func clubhouse():
    # Broadside of the clubhouse barge, on the inside of the spit.
    box(Vector3(187,1.3,92),Vector3(25,3.9,8),TAR)
    box(Vector3(187,3.22,92),Vector3(25.4,.2,8.4),CREAM)
    box(Vector3(187,4.75,92),Vector3(21,3.1,6.8),"3e6265")
    box(Vector3(187,6.41,92),Vector3(22,.37,7.3),SLATE)
    for i in 8:
        var p := Vector3(178+i*2.56,5.,95.5)
        box(p,Vector3(1.92,1.43,.12),CREAM)
        box(p+Vector3(0,0,.1),Vector3(1.71,1.21,.12),GLASS)
    signboard(Vector3(197.76,4.8,92),"MYC")
    box(Vector3(187,3.62,84),Vector3(2,.28,11),OAK)
    for k in [-1,1]:
        rod(Vector3(187+k,4.65,79),Vector3(187+k,4.65,89),.09,CREAM)
        for j in [79,84,89]: rod(Vector3(187+k,3.5,j),Vector3(187+k,4.68,j),.09,CREAM)
    for j in [83,88,93]:
        box(Vector3(171,3.6,j),Vector3(9,.25,.3),OAK)
        rod(Vector3(174,0,j),Vector3(174,4,j),.22,TAR)
    for j in range(6):
        box(Vector3(166+j*1.48,3.82,88),Vector3(1.45,.14,12),OAK)
    # Continuous slab from the club lawn down to the mud.
    v.prop(offset+Vector3(165,2.31,117),Vector3(35,.66,5),"9b9382",Vector3(0,0,-.125))
    for j in range(8):
        box(Vector3(170,1.83,83+j*1.5),Vector3(.22,4,.22),TAR)
    for i in range(5):
        rod(Vector3(176+i*5,3.2,96),Vector3(176+i*5,4.21,96),.075,CREAM)
    rod(Vector3(176,4.21,96),Vector3(196,4.21,96),.085,CREAM)
    rod(Vector3(184,6,92),Vector3(184,13,92),.12,CREAM)
    face(Vector3(184,13,92),Vector3(184,11.63,92),Vector3(181,12.6,92.5),BRICK)
    for i in 7:
        var p := Vector3(144+i*.74,4.16,75+i*4)
        hull(p,3.6,1.72,.44,["bb5d3a",CREAM,GLASS][i%3],false)
        rod(p,p+Vector3(0,5.55,0),.09,CREAM)
    # An open, broken skeleton. The keel stays on the mud as the tide comes in.

func wreck_at(wreck: Vector3):
    box(wreck,Vector3(.41,.47,16),"48372b")
    for j in range(-8,9):
        var width := 2.47-.032*j*j
        for side in [-1,1]:
            var p := wreck+Vector3(0,0,j)
            rod(p,p+Vector3(width*side,rng.randf_range(1.21,2.37),0),.21,"514232")
            if j<7 and (side==1 or j<1):
                rod(p+Vector3(width*side,1.27,0),p+Vector3((2.47-.032*(j+1)*(j+1))*side,1.27,1),.4,"79634a")

func moorings():
    for i in 3:
        hull(Vector3(34+i*6,1.64,41),3.6,1.5,.47,["835044","d2bc8e","a7a28c"][i],false)
    for p in [Vector3(211,0,-23),Vector3(55,0,-41),Vector3(-92,0,-37),Vector3(-186,0,-73)]:
        hull(p,8,2.7,.69,CREAM)
        box(p+Vector3(0,1.05,.21),Vector3(1.97,.85,3.13),GLASS,true)
        rod(p,p+Vector3(0,11,0),.12,CREAM,true)
        rod(p+Vector3(0,11,0),p+Vector3(0,.68,3.8),.039,IRON,true)
