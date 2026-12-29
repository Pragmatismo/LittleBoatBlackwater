## Sculpted in metres. +X points along the bill, +Z out of the right wing.
## Each part is built once and shared by the whole local population.
extends RefCounted

const WHITE := "f7f5e9"
const SLATE := "1d2730"
const BLACK := "10191c"
const GREEN := "133e39"
const BELT := "a04925"
const GREY := "acbaca"
const GOLD := "f3bb37"
const RED := "e23921"
var key: String
var mesh: SurfaceTool
var parts := {}
var base: String
var breast: String
var span: float
var length_m: float
var width: float
var head: float
var shoulder: Vector3

func begin():
    mesh = SurfaceTool.new()
    mesh.begin(Mesh.PRIMITIVE_TRIANGLES)

func finish(id: String):
    mesh.index()
    parts[id] = mesh.commit()

func tri(a: Vector3,b: Vector3,c: Vector3,ink: String):
    mesh.set_color(Color(ink))
    mesh.set_normal((b-a).cross(c-a).normalized())
    mesh.add_vertex(a)
    mesh.add_vertex(c)
    mesh.add_vertex(b)

# A succession of elliptical cross sections, each with its own centreline,
# dorsal and ventral colours. Offsets follow the keel, nape or crown.
func loft(rows: Array, offset:=Vector3.ZERO, sides:=16):
    var last := PackedVector3Array()
    for row in rows:
        var ring := PackedVector3Array()
        for j in sides:
            var a := TAU*j/sides
            ring.append(offset+Vector3(row[0],row[1]+row[2]*cos(a),row[3]*sin(a)))
        if not last.is_empty():
            for j in sides:
                var k := (j+1)%sides
                var shade: String = row[4]
                if row.size()>5 and cos(TAU*(j+.5)/sides)<0: shade = row[5]
                tri(last[j],last[k],ring[j],shade)
                tri(last[k],ring[k],ring[j],shade)
        last = ring

func oval(p: Vector3, radii: Vector3, ink: String, lower:="",sides:=12):
    var rings := []
    for i in 9:
        var a := PI*(i/8.-.5)
        rings.append([radii.x*sin(a),0.,radii.y*cos(a),radii.z*cos(a),ink,lower if lower!="" else ink])
    loft(rings,p,sides)

func vane(a: Vector3,b: Vector3,w: float,ink: String):
    var side := (b-a).normalized().cross(Vector3.UP)*w
    var mid := a.lerp(b,.67)
    var ridge := mid+Vector3.UP*w*.16
    var rim := [a-side*.45,a+side*.48,mid+side,b,mid-side]
    for j in 5:
        var left: Vector3 = rim[j]
        var right: Vector3 = rim[(j+1)%5]
        if (right-left).cross(ridge-left).y<0.: tri(left,ridge,right,ink)
        else: tri(left,right,ridge,ink)

func _init(id: String):
    key = id
    base = SLATE if id=="cormorant" else WHITE
    breast = BELT if id=="shelduck" else base
    # Wing reach, half body length, half breadth, head radius.
    var m: Array = {"tern":[.435,.117,.047,.035],"shelduck":[.55,.206,.103,.059],
        "egret":[.49,.156,.078,.042],"cormorant":[.705,.236,.111,.059]}[id]
    span = m[0]
    length_m = m[1]
    width = m[2]
    head = m[3]
    shoulder = Vector3(length_m*.29,width*.44,0)
    trunk()
    face()
    pinions()
    if key!="tern":
        begin()
        # The renderer stretches this tapered section between neck joints.
        loft([[-.08,0,.01,.01,base],[0.,0,1.,1.,base],[.95,0,.88,.88,base],
            [1.12,0,.01,.01,base]],Vector3.ZERO,10)
        finish("neck")
        begin()
        oval(Vector3.ZERO,Vector3.ONE,base,"",10)
        finish("joint")
        legs()

func trunk():
    var l := length_m
    var w := width
    var back := GREY if key=="tern" else base
    begin()
    loft([[-l*1.16,w*.32,.001,.001,base],[-l*.8,w*.16,w*.49,w*.54,back,base],
        [-l*.43,0.,w*.76,w*.88,back,base],[0.,0.,w*.91,w,back,base],
        [l*.24,0.,w*.94,w*.99,back,base],[l*.62,.002,w*.91,w*.87,breast],
        [l*.83,w*.16,w*.72,w*.67,breast],[l*.97,w*.21,w*.44,w*.41,base],
        [l*1.03,w*.27,.001,.001,base]])
    if key=="shelduck":
        oval(Vector3(l*.62,w*.58,0),Vector3(.077,.078,.069),WHITE)
        oval(Vector3(-.017,-.075,0),Vector3(.123,.019,.022),SLATE)
    if key=="cormorant":
        for s in [-1,1]:
            oval(Vector3(-.123,-.021,s*.079),Vector3(.044,.033,.012),WHITE)
    for i in range(-5,6):
        var f := i*.2
        var extra := .076*absf(f) if key=="tern" else -.022*absf(f)
        var tip := Vector3(-l*1.27-extra,w*.22,w*.73*f)
        if key=="cormorant": tip += Vector3(-.12,-.039,0)
        var root := Vector3(-l*.62,w*.24,w*.41*f)
        vane(root,tip,w*.21,base)
        if key=="shelduck": vane(root.lerp(tip,.79)+Vector3.UP*.003,tip+Vector3(-.015,.004,0),w*.18,BLACK)
    finish("body")
    begin()
    for s in [-1,1]:
        var offset := Vector3(-.036,.023,s*w*.51)
        var mantle := "394247" if key=="cormorant" else back
        loft([[-l*1.1,w*.39,.002,.002,mantle],[-l*.59,w*.33,w*.33,w*.19,SLATE if key!="egret" else WHITE],
            [-l*.22,w*.21,w*.50,w*.39,mantle],[l*.28,w*.16,w*.58,w*.51,mantle],
            [l*.60,0,w*.37,w*.37,mantle],[l*.69,0,.001,.001,mantle]],offset,12)
        for j in 5:
            var root := offset+Vector3(l*.09,w*(.32-j*.093),s*w*.40)
            var tip := offset+Vector3(-l*(1.19-j*.068),w*(.44-j*.1),s*w*.15)
            var ink := mantle
            if key=="shelduck": ink = GREEN if j<2 else SLATE
            elif key=="tern": ink = "515e69"
            elif key=="cormorant": ink = "242f33"
            vane(root,tip,.013,ink)
    finish("folded")

func face():
    begin()
    var cap := {"shelduck":GREEN,"tern":BLACK,"egret":WHITE,"cormorant":SLATE}[key] as String
    var cheek := WHITE if key=="tern" or key=="cormorant" else cap
    var h := head
    loft([[-h*1.16,0,.001,.001,cap],[-h*.85,.002,h*.65,h*.62,cap,cheek],
        [-h*.37,.005,h*.93,h*.88,cap,cheek],[h*.14,.003,h*.95,h*.94,cap,cheek],
        [h*.65,0,h*.73,h*.71,cap,cheek],[h*.94,-h*.09,h*.4,h*.46,cap,cheek],
        [h*1.13,-h*.1,.001,.001,cap,cheek]])
    var origin := Vector3(.69*h,-h*.11,0)
    if key=="shelduck":
        loft([[0.,0,.026,.019,RED],[.035,-.007,.016,.019,RED],[.066,-.011,.009,.023,RED],
            [.078,-.012,.005,.017,RED],[.081,-.012,.001,.001,RED]],origin)
        oval(origin+Vector3(.011,.018,0),Vector3(.017,.023,.017),RED)
    elif key=="cormorant":
        loft([[0,0,.023,.021,GOLD],[.026,0,.013,.013,GOLD],[.084,.003,.009,.009,"bdac8e"],
            [.093,-.008,.006,.006,"ae9b79"],[.092,-.018,.001,.001,"947552"]],origin)
        oval(origin+Vector3(-.012,-.019,0),Vector3(.034,.019,.043),"ec9e27")
    else:
        var size := .115 if key=="egret" else .052
        var colour := RED if key=="tern" else BLACK
        loft([[0,0,.013,.01,colour],[size*.34,-.002,.009,.008,colour],
            [size*.78,-.005,.004,.004,colour],[size,-.006,.0005,.0005,BLACK]],origin,10)
    for s in [-1,1]:
        var eye := Vector3(h*.34,.003,h*.822*s)
        var iris := GOLD if key=="egret" else ("57b3a1" if key=="cormorant" else "503d2e")
        oval(eye,Vector3.ONE*h*.13,iris,"",8)
        oval(eye+Vector3(0,0,s*h*.069),Vector3.ONE*h*.092,BLACK,"",8)
        oval(eye+Vector3(.001,.002,s*h*.155),Vector3.ONE*.00125,WHITE,"",6)
        if key=="egret": vane(Vector3(-.014,.032,.01*s),Vector3(-.14,-.012,.018*s),.004,WHITE)
    finish("head")

func pinions():
    # Two articulated panels. Inboard coverts, then a splayed hand
    # with a swept, pointed tip in the tern and fingers in the herons.
    var root := GREY if key=="tern" else base
    var outer := SLATE if key=="shelduck" else root
    var l := length_m
    var half := span*.52
    begin()
    # A continuous leading edge above the separate trailing feathers.
    var shoulder_tip := Vector3(l*.14,.014,0)
    var wrist := Vector3(l*.46,.014,half)
    var ridge := Vector3(-l*.36,.021,half*.52)
    var elbow := Vector3(-l*.55,.009,0)
    var joint := Vector3(-l*.30,.009,half)
    tri(shoulder_tip,ridge,wrist,root)
    tri(shoulder_tip,elbow,ridge,root)
    tri(ridge,joint,wrist,root)
    tri(elbow,joint,ridge,root)
    for i in 10:
        var f := i/9.
        var a := Vector3(l*(.14+f*.32),0.,half*f)
        var b := Vector3(-l*(1.22-.56*f),-.018,half*(f+.06))
        vane(a,b,half*.135,GREEN if key=="shelduck" and i>3 else root)
        vane(a.lerp(b,.12)+Vector3.UP*.011,a.lerp(b,.65)+Vector3.UP*.012,half*.135,root)
    finish("arm")
    begin()
    var point := Vector3(-l*(.84 if key=="tern" else .44),-.003,(span-half)*.84)
    tri(Vector3(l*.46,.014,0),Vector3(-l*.27,.015,0),point,root)
    for i in 10:
        var f := i/9.
        var a := Vector3(l*(.39-f*.65),0.,0.)
        var tip := Vector3(-l*(.59+f*.60),-.016,(span-half)*(1.-f*f*.89))
        if key=="tern": tip.x = -l*(1.09-f*.26)
        var pen := outer
        if key=="tern" and i<3: pen = "596573"
        vane(a,tip,l*.165,pen)
        vane(a+Vector3.UP*.01,a.lerp(tip,.62)+Vector3.UP*.009,l*.18,root)
    finish("hand")

func legs():
    var ink := "c55642" if key=="shelduck" else BLACK
    begin()
    loft([[0.,0.,1.,1.,ink],[1.,0.,.81,.81,ink]],Vector3.ZERO,8)
    finish("leg")
    begin()
    var foot := GOLD if key=="egret" else ink
    for j in range(-1,2):
        var end := Vector3(.069,.001,j*.026)
        vane(Vector3(-.014,0,0),end,.005 if key=="egret" else .023,foot)
    finish("foot")
