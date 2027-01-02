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
var form: String
var mantle_ink: String
const COCOA := "553429"
const BRONZE := "99704c"
const ASH := "766d64"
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
func loft(rows: Array, offset:=Vector3.ZERO, sides:=16, streaks:=false):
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
                if streaks and row[0]>0. and j>=3 and j<13:
                    # Lay tapered breast marks on the actual facets.
                    var n := (last[k]-last[j]).cross(ring[j]-last[j]).normalized()*.0007
                    for index in (3 if row[0]<length_m*.8 else 2):
                        var u := (index+.32+.14*sin(j*5.+index))/3.
                        var a := last[j].lerp(ring[j],u)+n
                        var b := last[k].lerp(ring[k],u+.07)+n
                        var c := a.lerp(b,.38)
                        var dx := Vector3(.0023,0,0)
                        tri(a.lerp(b,.08),c,c+dx,"604632")
                        tri(c,c.lerp(b,.85),c+dx,"604632")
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

func _init(id: String, variant:=""):
    form = id if variant=="" else variant
    key = id
    if key=="kingfisher":
        kingfisher()
        return
    if key in ["harrier","peregrine"]:
        raptor()
        return
    base = SLATE if id=="cormorant" else WHITE
    breast = BELT if id=="shelduck" else base
    mantle_ink = GREY if id=="tern" else base
    match key:
        "oystercatcher":
            breast = BLACK
            mantle_ink = BLACK
        "lapwing":
            breast = BLACK
            mantle_ink = "19584e"
        "curlew":
            base = "eadbc2"
            breast = "c9ac83"
            mantle_ink = "886f52"
        "mallard":
            base = "c6c4bf" if form==key else "bf9d71"
            breast = "73392a" if form==key else "956c45"
            mantle_ink = "746e61" if form==key else "664931"
        "pintail":
            base = WHITE if form==key else "c4a27a"
            breast = base
            mantle_ink = "9e9b93" if form==key else "907256"
        "greylag":
            base = "d5cbbb"
            breast = "afa394"
            mantle_ink = "72695f"
        "swan":
            base = "ecebe3"
            breast = "fffcf0"
            mantle_ink = "fffcf5"
        "brent":
            base = "514942"
            breast = BLACK
            mantle_ink = "5f574e"
        "blackhead": mantle_ink = "c3cdd3"
        "knot":
            mantle_ink = "58433a" if form==key else "8a8983"
            breast = "b3542d" if form==key else "e6e4db"
            base = breast
        "starling":
            base = "24202e"
            breast = "144043" if form==key else "263139"
            mantle_ink = "342c40"
        "grebe": mantle_ink = "50453e"
    # Wing reach, half body length, half breadth, head radius.
    var m: Array = {"oystercatcher":[.412,.137,.062,.034],"curlew":[.465,.162,.074,.035],
        "lapwing":[.365,.103,.05,.03],"mallard":[.447,.191,.092,.049],
        "tern":[.435,.117,.047,.035],"shelduck":[.55,.206,.103,.059],
        "knot":[.245,.082,.041,.024],"starling":[.192,.066,.035,.023],
        "greylag":[.815,.288,.144,.065],"swan":[1.155,.398,.202,.071],
        "pintail":[.45,.182,.082,.046],"brent":[.58,.211,.104,.05],
        "blackhead":[.51,.136,.058,.038],"grebe":[.326,.152,.071,.038],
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
        var throat := breast if key in ["greylag","brent","knot","starling"] else base
        var nape := "554940" if key=="grebe" else throat
        if key in ["mallard","oystercatcher","lapwing","curlew"]:
            var collar := form in ["mallard","oystercatcher_winter"]
            var upper := "135348" if form=="mallard" else (WHITE if form=="lapwing_winter" else breast)
            var band := WHITE if collar or form=="lapwing_winter" else breast
            loft([[0.,0.,1.38,1.38,breast],[.53,0.,.98,.98,breast],[.54,0.,.98,.98,band],
                [.64,0.,.96,.96,band],[.65,0.,.96,.96,upper],[1.,0.,1.,1.,upper]])
        elif key in ["swan","greylag"]:
            # Open ends meet the round joints without a visible collar.
            loft([[0.,0.,1.,1.,throat],[1.,0.,1.,1.,throat]],Vector3.ZERO,14)
        elif key in ["pintail","grebe","brent","blackhead","knot","starling"]:
            var dark := COCOA if form=="pintail" else nape
            loft([[-.08,0,.01,.01,throat],[0.,0,1.58,1.53,throat,nape],[.22,0,1.14,1.12,throat,nape],
                [.56,0,.95,.96,throat,nape],[.81,0,.93,.97,throat,dark],[1.,0,1.,1.,throat,dark]],Vector3.ZERO,12)
        else:
            loft([[-.08,0,.01,.01,throat],[0.,0,1.,1.,throat,nape],[.95,0,.88,.88,throat,nape],
                [1.12,0,.01,.01,throat]],Vector3.ZERO,10)
        if key=="brent":
            for s in [-1.,1.]:
                for i in 3:
                    oval(Vector3(.70-.036*i,-.09,s*.94),Vector3(.019,.53-.08*i,.066),WHITE,"",8)
        finish("neck")
        begin()
        oval(Vector3.ZERO,Vector3.ONE,throat,nape,10)
        finish("joint")
        legs()

func trunk():
    var l := length_m
    var w := width
    var back := mantle_ink
    var front := breast if key in ["mallard","lapwing","curlew","oystercatcher"] else base
    begin()
    loft([[-l*1.16,w*.32,.001,.001,base],[-l*.8,w*.16,w*.49,w*.54,back,base],
        [-l*.43,0.,w*.76,w*.88,back,base],[0.,0.,w*.91,w,back,base],
        [l*.24,0.,w*.94,w*.99,back,base],[l*.62,.002,w*.91,w*.87,breast],
        [l*.83,w*.16,w*.72,w*.67,breast],[l*.97,w*.21,w*.44,w*.41,front],
        [l*1.03,w*.27,.001,.001,front]],Vector3.ZERO,16,key=="curlew" or (key=="mallard" and form!=key))
    if key in ["starling","knot"]:
        if key=="starling" and form!=key:
            for s in [-1.,1.]:
                for i in 5:
                    for j in 4:
                        var a := i*.24-.05
                        var phi := j*.32-.24+.1*(i%2)
                        var r := sqrt(1.-a*a)
                        var p := Vector3(.012+l*.84*a,-.002-w*.92*r*sin(phi),s*w*1.014*r*cos(phi))
                        oval(p,Vector3(.0026,.0014,.0016),"e3cfaa","",6)
    if key=="shelduck":
        oval(Vector3(l*.62,w*.58,0),Vector3(.077,.078,.069),WHITE)
        oval(Vector3(-.017,-.075,0),Vector3(.123,.019,.022),SLATE)
    if key=="cormorant" and form==key:
        for s in [-1,1]:
            oval(Vector3(-.123,-.021,s*.079),Vector3(.044,.033,.012),WHITE)
    if key=="greylag":
        oval(Vector3(-.191,-.016,0),Vector3(.136,.075,.104),WHITE)
        for side in [-1.,1.]:
            oval(Vector3(-.055,-.026,side*.118),Vector3(.137,.042,.027),"e6e0d3")
            for i in 6:
                oval(Vector3(.042-i*.029,-.043,side*(.145-.0019*absf(i-2))),Vector3(.017,.008,.003),"92816f","",8)
    if key=="brent":
        oval(Vector3(-.149,-.002,0),Vector3(.096,.062,.081),WHITE)
        for side in [-1.,1.]:
            oval(Vector3(-.078,.0,side*.084),Vector3(.091,.044,.02),"bab1a2")
    if key=="pintail" and form!=key:
        for s in [-1.,1.]:
            for i in 5:
                for j in 3:
                    var x := .026*i+.018
                    var y := -.018*j+.009*(i%2)
                    var z := w*(1.-.33*pow(x/.15,2.)-.47*pow(y/.07,2.))
                    oval(Vector3(x,y,s*z),Vector3(.011,.005,.004),"7d5a40","",6)
    if key=="pintail" and form==key:
        oval(Vector3(-.127,-.011,0),Vector3(.074,.042,.06),"24201f")
    for i in range(-5,6):
        if key=="grebe": break
        var f := i*.2
        var extra := .076*absf(f) if key=="tern" else -.022*absf(f)
        var tip := Vector3(-l*1.27-extra,w*.22,w*.73*f)
        if key=="cormorant": tip += Vector3(-.12,-.039,0)
        var root := Vector3(-l*.62,w*.24,w*.41*f)
        var tail := base
        if key=="pintail":
            tip.x -= (.113 if form==key else .035)*pow(1.-absf(f),5.)
            tip.y += .037*(1.-absf(f))
            tail = BLACK if form==key else ASH
        if key=="greylag": tail = "776f66" if absf(f)<.72 else WHITE
        if key=="knot": tail = ASH
        if key=="starling": tip.x -= .018
        if key=="brent": tail = BLACK if absf(f)<.7 else WHITE
        if key in ["oystercatcher","lapwing","mallard"]:
            tail = BLACK if key!="mallard" or (form==key and absf(f)<.68) else base
            vane(root,tip,w*.21,tail)
            vane(root+Vector3.UP*.004,root.lerp(tip,.68)+Vector3.UP*.004,w*.21,WHITE)
        else: vane(root,tip,w*.21,tail)
        if key=="shelduck": vane(root.lerp(tip,.79)+Vector3.UP*.003,tip+Vector3(-.015,.004,0),w*.18,BLACK)
    if key=="curlew":
        loft([[-l*.98,.035,.003,.037,WHITE],[-l*.8,.048,.004,.039,WHITE],
            [-l*.43,.056,.004,.022,WHITE],[0.,.067,.003,.002,WHITE]])
    if key=="lapwing": oval(Vector3(-.074,-.005,0),Vector3(.029,.01,.025),"c37642")
    if form=="mallard":
        for s in [-1.,1.]:
            loft([[-.225,.072,.001,.001,BLACK],[-.218,.083,.004,.003,BLACK],[-.21,.076,.006,.004,BLACK],[-.198,.042,.005,.005,BLACK]],Vector3(0,0,.006*s))
    finish("body")
    if key=="oystercatcher":
        begin()
        oval(Vector3.ZERO,Vector3(.022,.009,.012),"343749")
        finish("shell")
    begin()
    for s in [-1,1]:
        var offset := Vector3(-.036,.023,s*w*.51)
        if key in ["knot","starling"]:
            offset = Vector3(-l*.21,.009,s*w*.5)
        if key=="grebe":
            l = length_m*.76
            offset.x = -.022
        var mantle := "394247" if key=="cormorant" else back
        loft([[-l*1.1,w*.39,.002,.002,mantle],[-l*.59,w*.33,w*.33,w*.19,SLATE if key not in ["egret","swan"] else WHITE],
            [-l*.22,w*.21,w*.50,w*.39,mantle],[l*.28,w*.16,w*.58,w*.51,mantle],
            [l*.60,0,w*.37,w*.37,mantle],[l*.69,0,.001,.001,mantle]],offset,12)
        for j in 5:
            var root := offset+Vector3(l*.09,w*(.32-j*.093),s*w*.40)
            var tip := offset+Vector3(-l*(1.19-j*.068),w*(.44-j*.1),s*w*.15)
            var ink := mantle
            if key=="shelduck": ink = GREEN if j<2 else SLATE
            elif key=="tern": ink = "515e69"
            elif key=="cormorant": ink = "242f33"
            if key in ["grebe","brent","blackhead","pintail","knot","starling"]:
                var mid := root.lerp(tip,.63)
                oval(mid,Vector3(l*(.61-j*.033),w*.105,w*.11),ink if j>0 else SLATE,"",8)
            else: vane(root,tip,.013,ink)
        if key in ["starling","knot"]:
            for j in 4:
                for i in 6:
                    var x := .02-l*(.16*i+.08*(j%2))
                    var z := w*(1.025-.039*absf(i-2)-.074*absf(j-2))
                    var p := Vector3(x,w*(.68-j*.2),z*s)
                    var edge := "c1905b" if form==key else "e1d9c9"
                    if key=="starling" and form==key: edge = "386263"
                    oval(p,Vector3(l*.127,.0046,.0022),edge,"",6)
                    oval(p+Vector3(.002,0,s*.001),Vector3(l*.106,.0038,.0022),mantle,"",6)
        if key=="swan":
            for j in 6:
                var mid := Vector3(-.11-.019*j,.087-.018*j,s*(.164-.005*j))
                oval(mid,Vector3(.182-.012*j,.039,.033),"deded9","",10)
                oval(mid+Vector3(.012,.005,s*.004),Vector3(.173-.012*j,.036,.032),"fffdf4","",10)
        if key in ["pintail","brent","grebe","greylag","curlew","mallard"]:
            # Scalloped scapulars with narrow pale fringes.
            for row in 3:
                for col in 5:
                    var x := l*(.27-col*.22+row*.045)
                    var y := w*(.51-row*.28)
                    var z := w*(.96-.044*absf(col-2)-.14*absf(row-1))
                    var p := Vector3(x,y,s*z)
                    var edge := "aaa092" if key!="pintail" else ("d8d8ce" if form==key else "d4b587")
                    if key=="curlew" or (key=="mallard" and form!=key): edge = "ddbd88"
                    if key in ["mallard","curlew"]:
                        p.y += .022
                        p.z = s*w*(1.-.058*absf(col-1)-.066*absf(row-1))
                    if form=="mallard": edge = "918c82"
                    oval(p,Vector3(l*.145,w*.136,.006),edge,"",6)
                    oval(p+Vector3(.005,.002,s*.002),Vector3(l*.124,w*.117,.006),mantle if key!="pintail" else ("484440" if form==key else "624933"),"",6)
        if key=="pintail":
            var ink := "236452" if form!="pintail_hen" else BRONZE
            oval(Vector3(-.13,.016,.071*s),Vector3(.055,.011,.006),ink,"",8)
        if key=="mallard":
            oval(Vector3(-.113,.025,.069*s),Vector3(.061,.019,.009),WHITE)
            oval(Vector3(-.113,.025,.072*s),Vector3(.06,.014,.009),"34397e")
        if key=="lapwing":
            for i in 4:
                oval(Vector3(-.041+.008*i,.014+.006*i,s*.047),Vector3(.044,.006,.005),["392d4b","4a4165","23726c","305747"][i])
        if key=="oystercatcher":
            oval(Vector3(-.101,.018,.046*s),Vector3(.045,.006,.004),WHITE)
    finish("folded")

func face():
    if key in ["lapwing","curlew","mallard","oystercatcher"]:
        shore_face()
        return
    begin()
    var cap := {"shelduck":GREEN,"tern":BLACK,"egret":WHITE,"cormorant":SLATE,
        "knot":mantle_ink,"starling":"182c33",
        "greylag":"9e9181","swan":"fffdf6",
        "pintail":COCOA if form==key else "b99770","brent":BLACK,
        "blackhead":"422e2b" if form==key else WHITE,"grebe":BLACK}[key] as String
    var cheek := WHITE if key=="tern" or key=="cormorant" else cap
    if key in ["starling","knot"]: cheek = breast
    if key=="grebe": cheek = WHITE
    if key=="greylag": cheek = "bbaf9f"
    var h := head
    loft([[-h*1.16,0,.001,.001,cap],[-h*.85,.002,h*.65,h*.62,cap,cheek],
        [-h*.37,.005,h*.93,h*.88,cap,cheek],[h*.14,.003,h*.95,h*.94,cap,cheek],
        [h*.65,0,h*.73,h*.71,cap,cheek],[h*.94,-h*.09,h*.4,h*.46,cap,cheek],
        [h*1.13,-h*.1,.001,.001,cap,cheek]])
    var origin := Vector3(.69*h,-h*.11,0)
    if key in ["knot","starling"]:
        var colour := "f4ba37" if form=="starling" else BLACK
        var size := .039 if key=="knot" else .031
        loft([[0,0,.006,.006,colour],[.013,.001,.004,.004,colour],
            [size,-.001,.001,.001,colour]],origin,10)
        for s in [-1.,1.]:
            if key=="knot":
                oval(Vector3(0,.008,.019*s),Vector3(.018,.0024,.0025),"e39d69" if form==key else WHITE)
                oval(Vector3(-.004,.001,.021*s),Vector3(.016,.002,.002),"4e4a44")
            elif form=="starling_winter":
                for i in 5:
                    oval(Vector3(.004*i-.014,-.009,s*.018),Vector3(.001,.002,.001),"c7bda0","",6)
    elif key=="grebe":
        # Swept paired crests and a fan of black-tipped cheek feathers.
        for s in [-1.,1.]:
            if form==key:
                loft([[-.084,.061+s*.009,.001,.001,BLACK],[-.036,.029,.014,.012,BLACK],
                    [.009,.028,.006,.008,BLACK]],Vector3(0,0,s*.014),10)
            oval(Vector3(-.005,-.007,s*.021),Vector3(.04,.024,.016),WHITE)
            if form==key:
                for j in 7:
                    var a := j/6.
                    loft([[-.087+.052*a,-.009-.06*a,.002,.002,BLACK],
                        [-.063+.037*a,-.007-.044*a,.012,.01,BLACK],
                        [-.033+.029*a,-.007-.024*a,.015,.013,"b65729"],
                        [-.012+.021*a,-.006-.016*a,.006,.006,"e49851"]],Vector3(0,0,s*(.029+.012*sin(PI*a))),8)
        loft([[0,0,.012,.008,"d8917e"],[.038,.001,.006,.004,"dc9886"],[.069,.004,0,0,"f4c7ad"]],origin)
    elif key=="blackhead":
        loft([[0,0,.011,.008,"ae3021"],[.035,-.002,.006,.006,"c13e2b"],[.048,-.006,0,0,"8b251d"]],origin)
        for s in [-1.,1.]:
            if form!=key:
                oval(Vector3(-.019,.001,s*.029),Vector3(.009,.013,.004),"423b39")
            else:
                oval(Vector3(.011,.004,s*.032),Vector3(.009,.008,.003),WHITE)
    elif key=="swan":
        # Black lores connect the eye and basal knob to the orange bill.
        loft([[0,0,.031,.035,BLACK],[.025,-.004,.025,.031,BLACK],
            [.053,-.012,.018,.028,"ed6123"],[.081,-.019,.011,.025,"fa832b"],
            [.094,-.022,.007,.016,BLACK],[.098,-.026,.001,.002,BLACK]],origin)
        oval(origin+Vector3(.013,.031,0),Vector3(.026,.029,.028),BLACK)
        for side in [-1.,1.]:
            oval(Vector3(.036,.003,side*.046),Vector3(.025,.014,.013),BLACK)
            oval(origin+Vector3(.045,-.006,side*.027),Vector3(.009,.002,.002),"723616")
    elif key=="greylag":
        loft([[0.,0,.029,.027,"da7225"],[.026,-.004,.026,.024,"f39233"],
            [.055,-.013,.016,.021,"ffab50"],[.07,-.017,.01,.016,"f8d4a6"],
            [.076,-.019,.002,.004,"edc8a1"]],origin)
        for side in [-1.,1.]:
            oval(origin+Vector3(.031,.002,side*.022),Vector3(.008,.002,.002),"915127")
            oval(origin+Vector3(.041,-.017,side*.019),Vector3(.024,.002,.002),"a26246")
            oval(Vector3(.022,.003,side*.053),Vector3(.012,.011,.005),"eea675")
    elif key=="brent":
        loft([[0,0,.019,.016,BLACK],[.028,-.006,.01,.013,SLATE],[.042,-.012,.002,.005,BLACK]],origin)
    elif key=="pintail":
        loft([[0,0,.016,.015,SLATE],[.029,-.005,.01,.016,"70838a"],
            [.054,-.01,.007,.015,"667b84"],[.061,-.011,.002,.009,SLATE]],origin)
        oval(origin+Vector3(.022,.002,0),Vector3(.028,.005,.006),SLATE)
        for s in [-1.,1.]:
            if form==key:
                oval(Vector3(-.008,-.04,s*.017),Vector3(.037,.032,.021),COCOA)
                oval(Vector3(-.031,-.042,s*.032),Vector3(.008,.029,.006),WHITE)
            else:
                oval(Vector3(-.012,.003,s*.037),Vector3(.032,.004,.004),"684939")
    elif key=="shelduck":
        loft([[0.,0,.026,.019,RED],[.035,-.007,.016,.019,RED],[.066,-.011,.009,.023,RED],
            [.078,-.012,.005,.017,RED],[.081,-.012,.001,.001,RED]],origin)
        if form==key: oval(origin+Vector3(.011,.018,0),Vector3(.017,.023,.017),RED)
        else: oval(origin+Vector3(.011,.012,0),Vector3(.014,.013,.015),"aa392d")
    elif key=="cormorant":
        loft([[0,0,.023,.021,GOLD],[.026,0,.013,.013,GOLD],[.084,.003,.009,.009,"bdac8e"],
            [.093,-.008,.006,.006,"ae9b79"],[.092,-.018,.001,.001,"947552"]],origin)
        oval(origin+Vector3(-.012,-.019,0),Vector3(.034,.019,.043),"ec9e27")
    else:
        var size := .115 if key=="egret" else .052
        var colour := RED if key=="tern" and form==key else BLACK
        if form=="tern_winter":
            oval(Vector3(.018,.009,0),Vector3(.018,.022,.028),WHITE)
        loft([[0,0,.013,.01,colour],[size*.34,-.002,.009,.008,colour],
            [size*.78,-.005,.004,.004,colour],[size,-.006,.0005,.0005,BLACK]],origin,10)
    for s in [-1,1]:
        var eye := Vector3(h*.34,.003,h*.822*s)
        var iris := GOLD if key=="egret" else ("57b3a1" if key=="cormorant" else "503d2e")
        if key in ["starling","knot"]: iris="886c50"
        if key=="grebe": iris = "e93920"
        oval(eye,Vector3.ONE*h*.13,iris,"",8)
        oval(eye+Vector3(0,0,s*h*.069),Vector3.ONE*h*.092,BLACK,"",8)
        oval(eye+Vector3(.001,.002,s*h*.155),Vector3.ONE*.00125,WHITE,"",6)
        if key=="egret" and form==key: vane(Vector3(-.014,.032,.01*s),Vector3(-.14,-.012,.018*s),.004,WHITE)
    finish("head")

func pinions():
    # Two articulated panels. Inboard coverts, then a splayed hand
    # with a swept, pointed tip in the tern and fingers in the herons.
    var root := mantle_ink
    var outer := SLATE if key=="shelduck" else root
    if key in ["pintail","brent","blackhead","grebe"]: outer = "312f32"
    if key=="greylag":
        root = "c5c6c3"
        outer = "393636"
    if key=="knot": outer = ASH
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
        var secondary := root
        if key in ["shelduck","pintail"] and i>3: secondary = BRONZE if form=="pintail_hen" else GREEN
        if key in ["grebe","oystercatcher"]: secondary = WHITE
        if key=="mallard" and i>=4: secondary = "403f88" if i<9 else WHITE
        if key=="greylag": secondary = "4f4841"
        vane(a,b,half*.135,secondary)
        if key=="lapwing":
            vane(a-Vector3.UP*.006,b-Vector3.UP*.006,half*.134,WHITE)
        if key=="mallard" and i>=4:
            vane(a.lerp(b,.87)+Vector3.UP*.003,b+Vector3.UP*.003,half*.135,WHITE)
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
        if key=="lapwing":
            tip = Vector3(l*(.14-1.32*f),-.01,(span-half)*(.45+.55*sin(PI*(.15+.83*f))))
        var pen := BLACK if key in ["lapwing","mallard"] else outer
        if key=="tern" and i<3: pen = "596573"
        if key=="blackhead":
            tip.x = -l*(1.-f*.18)
            if i<4: pen = WHITE
        vane(a,tip,l*.165,pen)
        if key=="lapwing":
            vane(a-Vector3.UP*.006,a.lerp(tip,.39)-Vector3.UP*.006,l*.165,WHITE)
        vane(a+Vector3.UP*.01,a.lerp(tip,.62)+Vector3.UP*.009,l*.18,WHITE if key=="blackhead" and i<4 else root)
    finish("hand")

func legs():
    var ink := "b73321" if key in ["shelduck","blackhead"] else BLACK
    if key=="oystercatcher": ink="d78279"
    if key=="mallard": ink="e77624"
    if key=="curlew": ink="66716e"
    if key=="lapwing": ink="a56459"
    if key=="knot": ink="606348"
    if key=="starling": ink="9f6148"
    if key=="greylag": ink="e79080"
    begin()
    loft([[0.,0.,1.,1.,ink],[1.,0.,.81,.81,ink]],Vector3.ZERO,8)
    finish("leg")
    begin()
    var foot := GOLD if key=="egret" else ink
    for j in range(-1,2):
        var end := Vector3(.069,.001,j*.026)
        if key in ["lapwing","curlew","oystercatcher"]:
            vane(Vector3(-.008,0,0),end*(.74 if key=="curlew" else .56),.0026,foot)
            continue
        if key in ["knot","starling"]:
            vane(Vector3(-.008,0,0),end*.37,.002,foot)
            continue
        if key=="blackhead": end *= .61
        if key=="greylag": end *= 1.45
        if key=="swan": end *= 1.82
        vane(Vector3(-.014,0,0),end,.005 if key=="egret" else .023,foot)
    finish("foot")

# Airborne adults. The wrist is the pivot between the broad arm and primaries.
func raptor():
    var falcon := key=="peregrine"
    var male := form=="harrier_male"
    var cap := "222b37" if falcon else ("c9b394" if male else "efd49a")
    var back := "53677d" if falcon else ("885637" if male else "503425")
    var chest := "f4ebd5" if falcon else ("c4834a" if male else "71442c")
    var cover := "65778a" if falcon else ("bbc0bb" if male else "68422c")
    var tips := "242d38" if falcon or male else "382821"
    var tail := back if falcon else cover
    var l := .151 if falcon else .175
    var w := .076 if falcon else .078
    span = .52 if falcon else .635
    shoulder = Vector3(l*.36,.031,0.)
    length_m = l
    width = w
    begin()
    loft([[-l,.014,.008,.009,back],[-l*.61,.004,.037,.041,back,chest],
        [-.016,0.,w*.89,w*.91,back,chest],[l*.4,0.,w,w,back,chest],
        [l*.79,.008,.062,.06,back,chest],[l,.013,.042,.041,cap,chest],
        [l*1.09,.02,.006,.006,cap,chest]])
    for i in range(-5,6):
        var f := i*.2
        var tip := Vector3(-l*(1.67 if falcon else 2.08)+.029*f*f,.009,.096*f)
        var root := Vector3(-l*.53,.021,f*.033)
        vane(root,tip,.018,tail)
        if falcon:
            for bar in 4:
                var x := .39+.164*bar
                vane(root.lerp(tip,x)+Vector3.UP*.004,root.lerp(tip,x+.086)+Vector3.UP*.004,.016,tips)
    for side in [-1.,1.]:
        if falcon:
            for i in 8:
                var x := -.077+i*.022
                var r := w*(.98-.45*pow((x-.052)/.16,2.))
                for j in 6:
                    var a := .16*j+.22
                    var b := a+.16
                    var p := Vector3(x,-r*cos(a),side*r*sin(a))
                    var q := Vector3(x,-r*cos(b),side*r*sin(b))
                    tri(p,q,p+Vector3.RIGHT*.008,tips)
                    tri(p+Vector3.RIGHT*.008,q,q+Vector3.RIGHT*.008,tips)
        else:
            for j in 5:
                var x := .021+j*.02
                oval(Vector3(x,-.026,side*.071),Vector3(.015,.004,.004),back,"",6)
        oval(Vector3(-.061,-.038,.03*side),Vector3(.052,.018,.017),chest)
        oval(Vector3(-.099,-.05,.028*side),Vector3(.023,.007,.009),"c59539","",8)
    finish("body")
    begin()
    var cheek := "fff7e4" if falcon else ("b78c61" if male else "d1ad72")
    oval(Vector3.ZERO,Vector3(.059,.054,.05),cap,cheek)
    for s in [-1.,1.]:
        if falcon:
            oval(Vector3(-.017,-.012,.042*s),Vector3(.029,.026,.008),cheek)
            oval(Vector3(.01,-.012,.046*s),Vector3(.012,.031,.007),cap)
        else:
            oval(Vector3(.003,-.001,.044*s),Vector3(.044,.013,.008),back)
            oval(Vector3(.009,.015,.044*s),Vector3(.032,.006,.006),cap)
        var eye := Vector3(.021,.004,.049*s)
        oval(eye,Vector3.ONE*.0096,GOLD)
        oval(eye+Vector3(0,0,.003*s),Vector3.ONE*(.0085 if falcon else .0055),BLACK)
        oval(eye+Vector3(.002,.003,.011*s),Vector3.ONE*.0016,WHITE,"",6)
    loft([[.042,0.,.014,.016,GOLD],[.057,-.002,.018,.016,GOLD],
        [.069,-.005,.014,.011,"566069"],[.077,-.011,.011,.007,BLACK],
        [.079,-.023,.006,.003,BLACK],[.077,-.032,.001,.001,BLACK]])
    finish("head")
    begin()
    var half := span*.52
    var wrist := Vector3(0.,0.,half)
    var leading := Vector3(l*.35,.005,half)
    var elbow := Vector3(-l*.96,.009,half*.57)
    tri(Vector3(.043,0,0),leading,elbow,back)
    tri(leading,wrist,elbow,cover)
    for i in 13:
        var f := i/12.
        var start := Vector3(.031,0.,half*f)
        var end := Vector3(-l*(1.35-.4*f),-.009,half*(f+.08))
        var edge := end-start
        vane(start,end,.022,tips if falcon else back)
        vane(start+Vector3.UP*.003,start+.77*edge+Vector3.UP*.005,.025,cover if f>.41 else back)
        vane(start+Vector3.UP*.007,start+.43*edge+Vector3.UP*.009,.023,back)
    finish("arm")
    begin()
    var reach := span-half
    var point := Vector3(-.074,0.,reach*.96)
    tri(Vector3(.05,0,0),point,Vector3(-l,0,0),cover)
    for i in 10:
        var f := i/9.
        var root := Vector3(.046-.13*f,.004,0)
        var tip := Vector3(-.088-.106*f,-.007,reach*(1.-f*.83))
        if not falcon:
            tip = Vector3(.018-.24*f,.043*maxf(0.,1.-f*1.6),reach*(1.-f*f*.86))
        var width_m := .024 if falcon else .022
        vane(root,tip,width_m,tips)
        vane(root+Vector3.UP*.004,root.lerp(tip,.61)+Vector3.UP*.005,.025,cover)
    finish("hand")

# Common kingfisher. Dimensions in metres, head independent of the shoulders.
# The short tail, long lance and uninterrupted blue rump carry the silhouette.
func kingfisher():
    span = .125
    shoulder = Vector3(.012,.01,0.)
    var copper := "e77723"
    var fire := "fa9b36"
    var azure := "21cafa"
    var teal := "056884"
    var navy := "073654"
    var ivory := "fff6da"
    begin()
    loft([[-.049,.002,.004,.005,azure,copper],[-.037,.001,.014,.012,azure,copper],
        [-.019,0.,.021,.019,teal,copper],[.002,0.,.025,.022,teal,copper],
        [.018,0.,.024,.021,teal,fire],[.031,.005,.018,.016,teal,fire],
        [.038,.01,.008,.009,teal,ivory]])
    oval(Vector3(.010,-.005,0.),Vector3(.026,.022,.020),fire,copper,16)
    oval(Vector3(.029,.003,0.),Vector3(.012,.016,.012),ivory,ivory)
    loft([[-.068,.008,.001,.007,azure,"114985"],[-.054,.007,.004,.011,"1abadf","125597"],
        [-.036,.006,.007,.013,"138ad1","0c466e"]])
    for i in range(-3,4):
        var z := i*.00265
        vane(Vector3(-.036,.005,z*.7),Vector3(-.068+.00043*i*i,.008,z),.0029,"167bb0" if i else azure)
    # The blue of the back continues onto the central tail feathers.
    for i in range(-2,3):
        var z := i*.0025
        var a := Vector3(.024,.027-absf(z)*.24,z)
        var b := Vector3(-.021,.023-absf(z)*.23,z)
        var c := Vector3(-.066,.009,z*.8)
        vane(a,b,.003,azure if abs(i)<2 else "0ca5d9")
        vane(b,c,.003,azure if abs(i)<2 else "0ca5d9")
    finish("body")
    begin()
    for s in [-1.,1.]:
        oval(Vector3(-.007,.004,.017*s),Vector3(.032,.016,.0075),"0c6384",navy)
        for j in 7:
            var d := j/6.
            var a := Vector3(-.003,-.006+.024*d,.021*s)
            var b := Vector3(-.054+.009*d,.004+.014*d,.008*s)
            var w := Vector3(0,.003,0)
            var ink := "154571" if j%2 else "1175a1"
            tri(a-w,a+w,b+w*.33,ink)
            tri(a-w,b+w*.33,b-w*.33,ink)
        for row in 3:
            for j in 6:
                var x := .012-j*.0065-row*.003+.00072*sin(row*11+j*7.)
                var y := .012-row*.006+.0006*cos(j*3.+row)
                var z := .017+.0075*sqrt(maxf(0.,1.-pow((x+.007)/.032,2.)-pow((y-.004)/.016,2.)))
                oval(Vector3(x,y,z*s),Vector3(.00142,.00076,.0005),"49c5d6" if j%2 else "2db1ce","",6)
    finish("folded")
    begin()
    oval(Vector3.ZERO,Vector3(.027,.021,.023),teal,ivory,20)
    oval(Vector3(.01,-.013,0.),Vector3(.015,.012,.015),ivory)
    for s in [-1.,1.]:
        # White neck flash, orange ear coverts and the dark malar stripe.
        oval(Vector3(-.016,-.009,.0145*s),Vector3(.010,.006,.0058),ivory)
        oval(Vector3(-.002,-.002,.020*s),Vector3(.015,.0082,.004),copper)
        oval(Vector3(.015,.004,.016*s),Vector3(.009,.0035,.004),fire)
        oval(Vector3(.005,-.010,.019*s),Vector3(.016,.004,.004),navy)
        oval(Vector3(.004,-.009,.022*s),Vector3(.013,.0015,.0014),"17a3c0")
        oval(Vector3(.010,.001,.020*s),Vector3(.009,.005,.004),navy)
        var eye := Vector3(.009,.001,.023*s)
        oval(eye,Vector3.ONE*.0044,"44281d")
        oval(eye+Vector3(0,0,.0013*s),Vector3.ONE*.0038,"071220")
        oval(eye+Vector3(.001,.0015,.0048*s),Vector3.ONE*.00060,WHITE,"",8)
    # Tiny swept bars follow the curvature of the crown.
    for i in range(-5,6):
        for j in range(-5,6):
            var x := .0037*i+.0011*sin(10.*i+3.7*j)-.002
            var a := j*.225+.07*sin(i*7.+j)
            var scale := sqrt(1.-pow(x/.027,2.))
            var c := Vector3(x,.0211*cos(a)*scale,.0231*sin(a)*scale)
            var wide := Vector3(0,-sin(a),cos(a))*.00176
            var edge := Vector3(1,-x/.027*cos(a),-x/.027*sin(a))*.00060
            var ink := "46d6ed" if (i+j)%3 else "0c9cc7"
            tri(c-wide,c+edge,c+wide,ink)
            tri(c-wide,c+wide,c-edge,ink)
    var lower := "ed6026" if form==key else "192335"
    loft([[.014,-.002,.006,.010,navy,lower],[.024,-.002,.0058,.007,"20334a",lower],
        [.040,-.002,.0043,.004,"182534",lower],[.057,-.002,.002,.002,"0e1a27",lower],
        [.071,-.002,.00024,.0003,"0b1822","162233"]],Vector3.ZERO,12)
    finish("head")
    begin()
    for s in [-1.,1.]:
        oval(Vector3(-.002,-.027,.007*s),Vector3(.0015,.008,.00145),"ef5622")
        for i in range(-1,2):
            oval(Vector3(.0005,-.034,.007*s+.00175*i),Vector3(.0062,.0012,.001),"ff762a","",6)
        oval(Vector3(-.005,-.034,.007*s),Vector3(.004,.0013,.0011),"c44e1c","",6)
    finish("grip")
    begin()
    var elbow := span*.52
    for i in 11:
        var f := i*.1
        vane(Vector3(.013,0,elbow*f),Vector3(-.052+.012*f,0,elbow*(f+.06)),.0065,navy)
        vane(Vector3(.014,.001,elbow*f),Vector3(-.025,.001,elbow*(f+.04)),.006,"1389aa")
    finish("arm")
    begin()
    for j in 10:
        var t := j/9.
        vane(Vector3(.012-.038*t,0,0),Vector3(-.009-.047*t,0,(span-elbow)*(1.-.91*t*t)),.0065,"105681" if j%2 else teal)
    finish("hand")

func shore_face():
    begin()
    var r := head
    var cap := BLACK
    if key=="curlew": cap = "bb996e"
    if key=="mallard": cap = "115249" if form==key else "aa8057"
    oval(Vector3.ZERO,Vector3(r*1.09,r,r),cap,WHITE if key=="lapwing" else cap)
    match key:
        "oystercatcher":
            loft([[.019,0,.013,.01,"d43912"],[.045,-.002,.009,.006,"f25313"],
                [.109,-.003,.005,.003,"fe8b1a"],[.117,-.003,.004,.001,"ffad39"]])
        "curlew":
            var arc := []
            for i in 17:
                var f := i/16.
                var radius := .0025+.005*(1.-f)*(1.-f)
                arc.append([.022+.144*f,-.004-.052*f*f,radius,radius*.84,"39312b","b58169" if i<6 else "292728"])
            loft(arc,Vector3.ZERO,9)
            for i in range(-2,3):
                oval(Vector3(-.006,.033-.002*i*i,i*.007),Vector3(.015,.002,.002),"66523e")
        "lapwing":
            for i in 3:
                loft([[-.086+.011*i,.069-.014*i,.0004,.0004,BLACK],[-.056+.008*i,.037-.006*i,.0018,.0013,BLACK],
                    [-.027,.026,.004,.002,BLACK],[.001,.023,.006,.004,BLACK]],Vector3(0,0,.003*i))
            loft([[.019,0,.008,.007,BLACK],[.052,-.002,.004,.003,BLACK],[.062,-.005,.001,.001,BLACK]])
        "mallard":
            var bill := "dc842f" if form=="mallard_hen" else "e7b631"
            loft([[.031,-.005,.02,.023,bill],[.057,-.014,.012,.016,bill],[.099,-.018,.007,.019,bill],
                [.109,-.019,.004,.014,bill],[.114,-.021,.002,.006,BLACK]])
            if form=="mallard_hen": oval(Vector3(.072,-.006,0),Vector3(.022,.004,.012),"493429")
            if form!=key: oval(Vector3(-.009,.037,0),Vector3(.035,.011,.023),"58432e")
    for s in [-1.,1.]:
        if key=="curlew" or (key=="mallard" and form!=key):
            oval(Vector3(-.008,.014,s*r*.86),Vector3(r*.78,.005,.005),"edd3a7")
            oval(Vector3(-.008,.006,s*r*.93),Vector3(r*.81,.005,.005),"42372a")
        if key=="lapwing":
            oval(Vector3(-.008,.004,s*.029),Vector3(.023,.012,.004),WHITE)
            for j in 6: oval(Vector3(.007-.003*j,.005-.004*j,s*(.03-j*.0007)),Vector3(.004,.005,.004),BLACK)
        var eye := Vector3(.01,.006,s*r*.96)
        if key=="oystercatcher": oval(eye,Vector3(.007,.007,.004),"ef441d")
        oval(eye+Vector3(0,0,s*.002),Vector3(.0046,.0046,.003),"17151a")
        oval(eye+Vector3(.001,.001,s*.005),Vector3.ONE*.0011,WHITE,"",6)
    finish("head")
