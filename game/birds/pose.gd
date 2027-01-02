## Shared part batches. The same rig serves the field guide and live birds.
extends RefCounted
const Plumage = preload("res://birds/plumage.gd")
const UP := Vector3.UP
const Z := Vector3.BACK
var rig
var batches := {}
var used := {}
var frame: Transform3D
var head_world: Vector3
var capture: Callable
var float_amount := 0.

func _init(parent: Node, id: String, material: Material, limit: int,form:=""):
    rig = Plumage.new(id,form)
    for part in rig.parts:
        var inst := MultiMeshInstance3D.new()
        var multi := MultiMesh.new()
        multi.transform_format = MultiMesh.TRANSFORM_3D
        multi.use_custom_data = true
        multi.use_colors = true
        multi.mesh = rig.parts[part]
        var links := 9 if id=="swan" else 3
        multi.instance_count = limit*int({"leg":4,"neck":links,"joint":links-1,"arm":2,"hand":2,"foot":2}.get(part,1))
        # Untinted MultiMesh instances otherwise multiply vertex ink by black on GL.
        for i in multi.instance_count: multi.set_instance_color(i,Color.WHITE)
        multi.visible_instance_count = 0
        inst.multimesh = multi
        inst.material_override = material
        inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        inst.name = id+"_"+part
        parent.add_child(inst)
        batches[part] = multi
        used[part] = 0

func flush():
    for id in batches:
        var batch: MultiMesh = batches[id]
        if used[id]!=batch.visible_instance_count: batch.visible_instance_count = used[id]
        used[id] = 0

func part(id: String,p:=Vector3.ZERO,axes:=Basis.IDENTITY):
    var batch: MultiMesh = batches[id]
    var i: int = used[id]
    var transform := frame*Transform3D(axes,p)
    if capture.is_valid(): capture.call(rig.parts[id],transform)
    batch.set_instance_transform(i,transform)
    var shift := frame.origin-transform.origin
    batch.set_instance_custom_data(i,Color(float_amount,shift.x,shift.z))
    used[id] = i+1

func link(id: String,a: Vector3,b: Vector3,r: float):
    var along := b-a
    if along.length_squared()<.000001: return
    var side := along.cross(Z).normalized()*r
    part(id,a,Basis(along,side,side.cross(along).normalized()*r))

func neck(root: Vector3,knee: Vector3,tip: Vector3,r: float):
    if rig.key in ["pintail","blackhead","brent","grebe","knot","starling","curlew","lapwing","oystercatcher","mallard"]:
        link("neck",root,tip,r)
        return
    if rig.key=="greylag":
        link("neck",root,knee,r)
        part("joint",knee,Basis.IDENTITY.scaled(Vector3.ONE*r))
        link("neck",knee,tip,r)
        return
    var midway := root.lerp(knee,.76)
    var elbow := knee.lerp(tip,.28)
    link("neck",root,midway,r*1.28)
    link("neck",midway,elbow,r*1.09)
    link("neck",elbow,tip,r)
    part("joint",midway,Basis.IDENTITY.scaled(Vector3.ONE*r*1.22))
    part("joint",elbow,Basis.IDENTITY.scaled(Vector3.ONE*r*1.04))

func wings(beat: float,amount: float,angle: float,spread: bool):
    if amount<.08:
        part("folded")
        return
    var stroke := .15+sin(beat)*angle
    if spread: stroke = .38+.04*sin(beat*.08)
    for s in [-1.,1.]:
        var mirror := Basis.IDENTITY.scaled(Vector3(1,1,s))
        var upper := mirror*Basis(UP,-1.42*(1.-amount))*Basis(Vector3.RIGHT,-stroke*amount)
        var wrist: Vector3 = rig.shoulder+upper*Vector3(0,0,rig.span*.52)
        var fold := .52 if spread else .31+.34*cos(beat)
        part("arm",rig.shoulder,upper)
        part("hand",wrist,upper*Basis(Vector3.RIGHT,fold)*Basis(UP,-.28*(1.-amount)))

func feet(b,air: float,phase: float):
    var long_leg: bool = b.key=="egret"
    var height: float = {"curlew":.205,"lapwing":.116,"oystercatcher":.152,"mallard":.145,"egret":.296,"cormorant":.23,"shelduck":.155,"pintail":.135,"brent":.165,"blackhead":.119,"grebe":.11,"greylag":.235,"swan":.33,"knot":.087,"starling":.078}[b.key]
    var scale := .44 if b.key in ["knot","starling"] else 1.
    if b.key=="lapwing": scale = .65
    if b.key=="oystercatcher": scale = .82
    if b.action=="run": phase *= 2.8
    if b.key=="greylag": scale = 1.48
    if b.key=="swan": scale = 1.86
    for side in [-1.,1.]:
        var hip := Vector3(-.036,-.039,.033*side)*scale
        var toe := Vector3(-.018*scale,-height+.006,hip.z)
        if b.action in ["stalk","wade","sieve","walk","graze","run"]:
            toe.x += .051*scale*sin(phase)*side
            toe.y += .033*scale*maxf(0.,cos(phase)*side)
        elif b.action=="stir" and side>0.:
            toe += Vector3(.055+.022*sin(phase*5.),.018+.012*cos(phase*5.),.012)
        var foot_angle := Basis.IDENTITY
        if b.action in ["spread","perch"]:
            foot_angle = Basis(Z,-.61)
            toe = foot_angle*toe
        var ankle := hip.lerp(toe,.46)-Vector3(.029*scale,0,0)
        var trail := Vector3(-height*(1.36 if long_leg else 1.),-.046,hip.z)
        if b.key in ["greylag","swan"]: trail.x = -rig.length_m*1.24
        toe = toe.lerp(trail,air)
        ankle = ankle.lerp(hip.lerp(trail,.5),air)
        link("leg",hip,ankle,.009*scale)
        link("leg",ankle,toe,.006*scale)
        part("foot",toe,foot_angle*Basis(UP,PI*air))

# The neck follows a continuous S, extending before the shoulders tip.
func swan_neck(air: float, dip: float, tip: float, phase: float, depth: float) -> Vector3:
    var start := Vector3(.239,.066,0)
    var end := Vector3(.427,.604+.016*sin(phase*.34),0)
    var a := Vector3(.61,.27,0)
    var c := Vector3(-.045,.681,0)
    end = end.lerp(Vector3(.538,-minf(.58,depth-.01),0),dip)
    a = a.lerp(Vector3(.51,.17,0),dip)
    c = c.lerp(Vector3(.586,-.12,0),dip)
    end = end.lerp(Vector3(.812,-.058,0),tip).lerp(Vector3(.915,.054,0),air)
    a = a.lerp(Vector3(.45,.07,0),maxf(air,tip))
    c = c.lerp(Vector3(.68,.024,0),maxf(air,tip))
    var last := start
    for i in range(1,10):
        var u := i/9.
        var point := start.bezier_interpolate(a,c,end,u)
        var r := .042+.014*pow(1.-u,4.)
        link("neck",last,point,r)
        if i<9: part("joint",point,Basis.IDENTITY.scaled(Vector3.ONE*r))
        last = point
    return end

func pose(b,at: Vector3,yaw: float,time: float,t: float,detail: bool):
    if b.key=="kingfisher":
        kingfisher_pose(b,at,yaw,time,t)
        return
    if b.key in ["harrier","peregrine"]:
        raptor_pose(b,at,yaw,time)
        return
    var airborne: bool = b.action in ["fly","hover","flypatrol","plunge","bank","display"]
    var air := 1. if airborne else 0.
    var beat: float = time*TAU*{"mallard":5.6,"curlew":3.8,"lapwing":3.5,"oystercatcher":5.,"egret":3.15,"tern":4.2,"cormorant":3.65,"shelduck":4.4,"pintail":5.3,"brent":4.1,"greylag":3.35,"swan":2.65,"blackhead":3.4,"grebe":6.1,"knot":7.3,"starling":8.4}[b.key]+b.phase
    var phase: float = time*6.+b.phase
    var angle := .62
    var pitch := 0.
    var bank := 0.
    var spread: bool = b.action=="spread"
    var amount := air
    if b.action=="flypatrol":
        angle *= .26+.74*smoothstep(-.7,.23,sin(time*2.+b.phase))
        bank = clampf(angle_difference(b.last_yaw,b.yaw)*-3.,-.52,.52)
    if b.action=="upend":
        pitch = -1.13*smoothstep(0.,.45,minf(t,1.-t)*b.duration)
    if b.key=="swan" and b.action=="upend":
        pitch = -1.19*smoothstep(.36,1.26,minf(t,1.-t)*b.duration)
    if b.key=="blackhead" and b.action=="fly":
        angle *= .12+.88*smoothstep(-.55,.5,sin(time*2.+b.phase))
        bank = clampf(angle_difference(b.last_yaw,b.yaw)*-3.,-.5,.5)
    if b.action=="hover": angle = .94
    if b.action=="plunge":
        pitch = -1.47*smoothstep(0.,.59,t)
        amount = 1.-smoothstep(.05,.77,t)
    if b.action=="fly" and b.key=="tern": pitch = .85*(1.-t)
    if b.action=="dive": pitch = -.94*sin(PI*minf(1.,t*6.))+.64*smoothstep(.85,.98,t)*(1.-smoothstep(.98,1.,t))
    if b.action in ["perch","spread"]: pitch = .61
    if spread: amount = smoothstep(0.,.7,minf(t,1.-t)*b.duration)
    if b.action in ["fly","display","bank"] and b.key!="tern":
        air = smoothstep(0.,.43,minf(t,1.-t)*b.duration)
        amount = .18+.82*air
        pitch = .16*cos(t*PI)
    if b.action=="display":
        bank = air*(.49+.72*sin(2.*TAU*t))
        pitch = air*(.28*cos(PI*t)+.43*cos(2.*TAU*t))
    elif b.action=="bank":
        bank = air*.77*sin(TAU*t)
    if airborne: at.y += .018*cos(beat)*air
    frame = Transform3D(Basis(UP,-yaw)*Basis(Z,pitch)*Basis(Vector3.RIGHT,bank),at)
    float_amount = 1. if b.action in ["swim","dive","upend","dabble"] or (b.action=="sieve" and b.afloat) else 0.
    part("body")
    wings(beat,amount,angle,spread)
    var aim := .07*sin(phase*.6)
    var nod := 0.
    var head := Vector3.ZERO
    match b.key:
        "curlew","lapwing","oystercatcher":
            var height: float = {"curlew":.205,"lapwing":.116,"oystercatcher":.152}[b.key]
            var tip: Vector3 = {"curlew":Vector3(.166,-.056,0),"lapwing":Vector3(.062,-.005,0),"oystercatcher":Vector3(.117,-.003,0)}[b.key]
            var dip := 0.
            var sink := .0
            match b.action:
                "peck": dip = pow(maxf(0.,sin(PI*t)),2.)
                "probe":
                    dip = smoothstep(0.,.32,minf(t,1.-t))
                    sink = .033+.009*sin(TAU*t*4.)
                "hammer","pry":
                    dip = smoothstep(0.,.21,minf(t,1.-t))
                    sink = -.012
                    part("shell",Vector3(.226,-height+.006,0))
                    if b.action=="hammer": dip *= .82+.18*cos(TAU*6.*t)
                    else: aim = .085*sin(TAU*t*3.)
            nod = lerpf(-.12,-1.03,dip)*(1.-air)
            var x: float = .226 if b.key=="oystercatcher" else rig.length_m*1.57
            var target := Vector3(x,-height-sink,0)-Basis(UP,aim)*Basis(Z,nod)*tip
            var l: float = rig.length_m
            head = Vector3(l*.87,l*.75+.005*sin(phase*2.),0).lerp(target,dip).lerp(Vector3(l*1.36,l*.19,0),air)
            neck(Vector3(l*.63,.015,0),head*.6,head,rig.head*.72)
        "mallard":
            var edge: float = minf(t,1.-t)*b.duration
            var feed := smoothstep(0.,.5,edge)
            head = Vector3(.163,.141+.005*sin(phase),0)
            if b.action=="graze" or b.action=="dabble":
                var y := -.048 if b.action=="graze" else -.019
                head = head.lerp(Vector3(.258,y,0),feed)
                aim += .45*sin(phase)*feed
                nod = -.83*feed
            if b.action=="upend": head = head.lerp(Vector3(.31,.033,0),feed)
            head = head.lerp(Vector3(.29,.038,0),air)
            neck(Vector3(.12,.024,0),head*.6,head,.036)
        "knot","starling":
            var depth := pow(sin(PI*t),1.65) if b.action in ["probe","peck"] else 0.
            var bob := .005*sin(phase*2.)
            head = Vector3(.064+bob,.051-bob,0)
            var reach := -.044 if b.action=="probe" else -.031
            head = head.lerp(Vector3(.092,reach,0),depth).lerp(Vector3(.089,.018,0),air)
            neck(Vector3(.038,.012,0),head*.65,head,.017)
            nod = -.19-depth*1.18
        "swan":
            var edge: float = minf(t,1.-t)*b.duration
            var dip := smoothstep(0.,.76,edge) if b.action in ["dabble","upend"] else 0.
            var tip := smoothstep(.36,1.26,edge) if b.action=="upend" else 0.
            head = swan_neck(air,dip,tip,phase,b.feeding_depth)
            nod = -.23-.97*dip+.96*tip+.19*air
        "greylag":
            var edge: float = minf(t,1.-t)*b.duration
            var graze := smoothstep(0.,.42,edge) if b.action=="graze" else 0.
            var scan := smoothstep(0.,.48,edge) if b.action=="watch" else 0.
            if b.action=="watch": graze = b.lifting_from*(1.-smoothstep(0.,.43,t*b.duration))
            var knee := Vector3(.204,.195,0).lerp(Vector3(.182,.228,0),scan)
            head = Vector3(.274,.297+.012*sin(phase*.4),0).lerp(Vector3(.204,.41,0),scan)
            knee = knee.lerp(Vector3(.363,.046,0),graze).lerp(Vector3(.366,.074,0),air)
            head = head.lerp(Vector3(.424,-.098+.014*sin(phase*1.9),0),graze).lerp(Vector3(.544,.069,0),air)
            neck(Vector3(.162,.048,0),knee,head,.048)
            nod = -.14-.92*graze+.15*scan
        "pintail","brent":
            var dip := smoothstep(0.,.39,minf(t,1.-t)*b.duration) if b.action in ["graze","dabble"] else 0.
            if b.action=="watch": dip = b.lifting_from*(1.-smoothstep(0.,.38,t*b.duration))
            var down := -.102+.018*sin(phase*1.9) if b.action=="graze" else -.066
            var goose: bool = b.key=="brent"
            var r := .037 if goose else .029
            head = Vector3(.16,.207+.009*sin(phase*.55),0).lerp(Vector3(.29,down,0),dip)
            if b.action=="watch":
                head = head.lerp(Vector3(.14,.282,0),smoothstep(0.,.32,minf(t,1.-t)*b.duration))
            head = head.lerp(Vector3(.323,.044,0),air)
            var root := Vector3(.122,.037,0)
            var knee := Vector3(.129,.134,0).lerp(Vector3(.216,.035,0),maxf(air,dip))
            neck(root,knee,head,r)
            nod = -.92*dip
        "blackhead":
            var pick := pow(sin(PI*t),3.) if b.action=="peck" else 0.
            head = Vector3(.111,.092+.004*sin(phase),0).lerp(Vector3(.169,-.052,0),pick)
            head = head.lerp(Vector3(.151,.032,0),air)
            neck(Vector3(.077,.019,0),head.lerp(Vector3(.094,.024,0),.45),head,.027)
            nod = -1.07*pick-.13
        "grebe":
            var stretch := smoothstep(0.,.09,t)*(1.-smoothstep(.91,1.,t)) if b.action=="dive" else air
            head = Vector3(.13,.19+.009*sin(phase*.37),0).lerp(Vector3(.282,.027,0),stretch)
            neck(Vector3(.096,.016,0),Vector3(.11,.088,0).lerp(Vector3(.17,.014,0),stretch),head,.024)
            nod = aim-.09
        "tern":
            head = Vector3(.106,.024,0.)
            nod = -.76 if b.action=="hover" else (-.35 if b.action=="flypatrol" else 0.)
        "shelduck":
            var sieve := smoothstep(0.,.36,minf(t,1.-t)*b.duration) if b.action=="sieve" else 0.
            aim += .72*sin(phase)*sieve
            head = Vector3(.17,.178+.006*sin(phase),0).lerp(Vector3(.266,-.071,0),sieve)
            head = head.lerp(Vector3(.278,.057,0),air)
            head.z = -.083*sin(aim)
            nod = -.91*sieve
            neck(Vector3(.119,.042,0),head.lerp(Vector3(.116,.088,0),.47),head,.048)
        "egret":
            var jab := pow(sin(PI*t),4.) if b.action=="strike" else 0.
            var tilt := .014*sin(phase*.42)
            var crouch := .035 if b.action in ["watch","stir"] else 0.
            head = Vector3(.203,.162+tilt-crouch,0).lerp(Vector3(.333,-.179,0),jab)
            var bend := Vector3(.065,.156,0).lerp(Vector3(.213,-.079,0),jab)
            head = head.lerp(Vector3(.188,.078,0),air)
            bend = bend.lerp(Vector3(.073,.079,0),air)
            neck(Vector3(.127,.005,0),bend,head,.029)
            nod = lerpf(-.54-1.01*jab,-.1,air)
        "cormorant":
            var upright := 1. if spread or b.action=="perch" else 0.
            head = Vector3(.239,.289+.012*sin(phase*.45),0).lerp(Vector3(.385,.064,0),air)
            if b.action=="swim":
                head += Vector3(-.065,.07,0)*(1.-smoothstep(.25,1.7,b.since_surface))
            if b.action=="dive": head = head.lerp(Vector3(.37,.053,0),smoothstep(0.,.10,t)*(1.-smoothstep(.91,1.,t)))
            neck(Vector3(.151,.022,0),head.lerp(Vector3(.135,.127,0),.64),head,.043)
            nod = .13+aim-.61*upright
    if b.action=="watch" and b.key in ["greylag","brent"]:
        var sweep := .16 if b.alerted else .96
        aim = sweep*sin(phase*.43)*smoothstep(0.,.3,minf(t,1.-t)*b.duration)
    head_world = frame*head
    part("head",head,Basis(UP,aim)*Basis(Z,nod))
    if b.key!="tern" and float_amount==0. and (detail or b.key=="egret"):
        feet(b,air,phase)

func raptor_pose(b,at: Vector3,yaw: float,time: float):
    var falcon: bool = b.key=="peregrine"
    var beat: float = time*TAU*(4.7 if falcon else 2.85)+b.phase
    var powered: bool = b.action in ["quarter","pursue"]
    var dihedral := .04 if falcon else .275
    var stroke := dihedral+(.49*sin(beat) if powered else .035*sin(beat*.23))
    var tuck := smoothstep(.15,1.,-b.pitch) if b.action=="stoop" else 0.
    var tilt: float = b.pitch if falcon else atan2(b.velocity.y,maxf(5.,b.velocity.length()))
    frame = Transform3D(Basis(UP,-yaw)*Basis(Z,tilt)*Basis(Vector3.RIGHT,b.bank),at)
    float_amount = 0.
    part("body")
    for side in [-1.,1.]:
        var mirror := Basis.IDENTITY.scaled(Vector3(1.,1.,side))
        var upper := mirror*Basis(UP,-1.23*tuck)*Basis(Vector3.RIGHT,-stroke)
        var wrist: Vector3 = rig.shoulder+upper*Vector3(0,0,rig.span*.52)
        var fold := .12+.18*cos(beat) if powered else .035
        part("arm",rig.shoulder,upper)
        part("hand",wrist,upper*Basis(Vector3.RIGHT,fold)*Basis(UP,-.19*tuck))
    var gaze := -.19 if falcon else -.46
    var head := Vector3(rig.length_m,.037,0.)
    head_world = frame*head
    part("head",head,Basis(Vector3.RIGHT,-b.bank)*Basis(UP,.28*sin(time*2.+b.phase))*Basis(Z,gaze))

func kingfisher_pose(b,at: Vector3,yaw: float,time: float,t: float):
    var settled: bool = b.action in ["perch","watch"]
    var watching: bool = b.action=="watch"
    var clock: float = time+b.phase
    var beat := clock*TAU*14.7
    var pitch: float = .68 if settled else b.tilt
    var gaze := -.09 if settled else pitch
    var scan := .31*sin(clock*2.3) if settled else 0.
    if watching:
        gaze = -.48+.11*sin(clock*4.)
        scan *= .32
        pitch -= .1
    if b.action=="hover":
        pitch = .31
        gaze = -.91
    frame = Transform3D(Basis(UP,-yaw),at)
    float_amount = 0.
    if settled: part("grip")
    frame.basis *= Basis(Z,pitch)
    part("body")
    var open := 0. if settled else 1.
    if b.action=="plunge": open = 1.-smoothstep(.12,.49,t)
    if b.action=="fly" and t>.92: open = 1.-smoothstep(.92,1.,t)
    wings(beat,open,.93,false)
    var head := Vector3(.03,.014,0.)
    if watching: head.y += .0025*sin(clock*5.)
    head_world = frame*head
    part("head",head,Basis(Z,-pitch)*Basis(UP,scan)*Basis(Z,gaze))
