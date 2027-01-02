## Zone 11. Building origins, axes and extents come from the regional survey.
## Elevations, cladding, subdivisions and the little jetty hut are photo studies.
extends "res://fleet/geometry.gd"
const WHITE := "f1eee2"
const IRON := "43484e"
const GLASS := "344952"
const BRICK := "934f40"
const TIMBER := "625346"
const ANCHORS := {Vector2(9173,3150):"Clubhouse",Vector2(9218,3133):"RaceOffice",
    Vector2(9299,3154):"Stores",Vector2(9142,3156):"ToolHut"}
# Inferred yard lanes join the mapped footpath. Keep these separate from OSM.
const TRACKS := [
    [[9198.5,3155.8],[9203,3147],[9217,3144],[9231,3137],[9245,3121],[9255,3119],[9285,3112],[9320,3107],[9362,3106],[9388,3108],[9398,3117],[9396,3129]],
    [[9245,3121],[9234,3111]],
    [[9198.5,3155.8],[9188,3162],[9173,3165],[9141,3170]]
]
var view
var material: ShaderMaterial
var site: Node3D

func install(scene,finish):
    view=scene
    material=finish
    site=Node3D.new()
    site.name="Marconi"
    scene.add_child(site)
    for row in scene.water.margin.places.buildings:
        var p:=Vector2(row[0],row[1])
        if not ANCHORS.has(p): continue
        var yaw: float=wrapf(row[5],-PI*.5,PI*.5)
        var base: float=scene.water.bottom(p)
        st.begin(Mesh.PRIMITIVE_TRIANGLES)
        match ANCHORS[p]:
            "Clubhouse": clubhouse(row[2],row[3])
            "RaceOffice": office(row[2],row[3])
            "Stores":
                shed(Vector3.ZERO,row[2],row[3],4.7,1.25,"765344","894d42")
                for x in [-8.,-2.,4.]: door(x,-row[3]*.5,4.8,4.)
            "ToolHut": shed(Vector3.ZERO,row[2],row[3],2.3,.8,"60483c","9e553c")
        part(ANCHORS[p],Vector3(p.x,base,p.y),yaw)
    windbreaks()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    shed(Vector3.ZERO,5.,3.8,2.73,1.17,WHITE,"55575c")
    for i in 15:
        slab(Vector3(0,.14+.167*i,-1.91),Vector3(5,.019,.035),"b4bab6")
    windows(0,1.73,-1.95,4.5,.88,4)
    slab(Vector3(1.34,3.7,.4),Vector3(.51,1.26,.55),BRICK)
    slab(Vector3(1.34,4.34,.4),Vector3(.59,.11,.62),TIMBER)
    part("WeatherboardHut",Vector3(9225,4.22,3106),.34)
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    pier()
    furniture()
    part("Landing",Vector3.ZERO,0.)

func part(key:String,p:Vector3,yaw:float):
    var m:=MeshInstance3D.new()
    st.index()
    m.mesh=st.commit()
    m.material_override=material
    m.name=key
    m.position=p
    m.rotation.y=yaw
    m.visibility_range_end=2200.
    site.add_child(m)
    if key=="Clubhouse":
        var sign:=Label3D.new()
        sign.text="MARCONI  S.C."
        sign.modulate=Color("203344")
        sign.font_size=64
        sign.pixel_size=.0078
        sign.outline_size=0
        sign.shaded=true
        sign.double_sided=false
        sign.rotation.y=PI
        sign.position=Vector3(7.,4.78,-1.18)
        sign.visibility_range_end=360.
        m.add_child(sign)

func windbreaks():
    # Hand-planted boundaries use the same seasonal crowns as the inland fields.
    var rng:=RandomNumberGenerator.new()
    rng.seed=11458
    for row in [[Vector2(9230,3146),Vector2(9255,3141),2.65,2.9],
            [Vector2(9275,3150),Vector2(9279,3186),5.,6.],
            [Vector2(9148,3216),Vector2(9185,3210),4.,5.],
            [Vector2(9200,3208),Vector2(9275,3198),6.,6.4],
            [Vector2(9317,3152),Vector2(9369,3164),5.,6.2],
            [Vector2(9375,3163),Vector2(9407,3135),4.5,5.6]]:
        var start:Vector2=row[0]
        var end:Vector2=row[1]
        var count:=ceili(start.distance_to(end)/row[2])
        for i in count+1:
            var p:=start.lerp(end,float(i)/count)+Vector2(rng.randf()-.5,rng.randf()-.5)
            view.strand.inland.register(ground(p.x,p.y)-Vector3.UP*.24,row[3]*rng.randf_range(.82,1.23))

func shed(p:Vector3,w:float,d:float,h:float,rise:float,wall:String,roof:String):
    slab(p+Vector3.UP*(h-1.6)*.5,Vector3(w,h+1.6,d),wall)
    for s in [-1.,1.]:
        var g:=p+Vector3(s*w*.5,h,0)
        tri(g+Vector3.FORWARD*d*.5,g+Vector3.UP*rise,g+Vector3.BACK*d*.5,wall)
        var r:=p+Vector3(w*.5+.15,h+rise,0)
        var l:=r-Vector3.RIGHT*(w+.3)
        var e:=Vector3(0,-rise,s*(d*.5+.17))
        quad(l,r,r+e,l+e,roof)
        slab((l+r)*.5+e-Vector3.UP*.09,Vector3(w+.33,.21,.13),IRON)
        for end in [l,r]: tube(end,end+e,.088,IRON,4)
    slab(p+Vector3.UP*(h+rise),Vector3(w+.38,.085,.16),"77797a")

func windows(x:float,y:float,z:float,w:float,h:float,n:int):
    slab(Vector3(x,y,z-.043),Vector3(w+.14,h+.14,.1),WHITE)
    for j in n:
        var a:=x-w*.5+w*(j+.5)/n
        slab(Vector3(a,y,z-.102),Vector3(w/n-.09,h,.047),GLASS if j%3 else "465a62")
    slab(Vector3(x,y-h*.5-.08,z-.1),Vector3(w+.24,.08,.24),"d5d2bf")

func door(x:float,z:float,w:float,h:float):
    slab(Vector3(x,h*.5,z-.043),Vector3(w,h,.11),"dadad3")
    for i in 6:
        slab(Vector3(x,h*(i+.5)/6,z-.105),Vector3(w,.022,.02),"a0a4a0")

func clubhouse(w:float,d:float):
    var front:=-d*.5
    var left:=-w*.5
    var split:=left+14.
    var cx:=left+7.
    shed(Vector3(cx,0,0),14.,d,6.64,1.25,BRICK,"484951")
    shed(Vector3(7.,0,front+4.),w-14.,8.,3.67,.55,"824439","4a4850")
    shed(Vector3(7.,0,4.),w-14.,d-8.,5.18,.98,"793e33","535661")
    windows(cx,5.05,front,13.4,1.72,9)
    windows(cx,1.68,front,12.95,2.32,8)
    for i in 5:
        var z:=front+2.15+3.23*i
        slab(Vector3(left-.04,5.05,z),Vector3(.11,1.85,2.76),WHITE)
        slab(Vector3(left-.115,5.05,z),Vector3(.06,1.68,2.54),GLASS)
        slab(Vector3(left-.16,5.05,z),Vector3(.05,1.71,.08),WHITE)
    # Continuous gallery, two rails and external stairs at the west gable.
    slab(Vector3(cx,3.19,front-.88),Vector3(14.42,.25,1.84),WHITE)
    for i in 15:
        var x:=left+i
        slab(Vector3(x,3.84,front-1.74),Vector3(.055,1.1,.055),WHITE)
        if i%2==0: slab(Vector3(x,1.48,front-1.74),Vector3(.108,3.34,.108),WHITE)
    for h in [3.81,4.36]:
        slab(Vector3(cx,h,front-1.74),Vector3(14.08,.065,.07),WHITE)
    for i in 18:
        slab(Vector3(left-.64,3.24-i*.18,front-1.41+i*.31),Vector3(1.26,.16,.33),"beb6a5")
    for s in [-1.2,-.08]:
        for h in [0.,1.]:
            tube(Vector3(left+s,3.3+h,front-1.55),Vector3(left+s,.05+h,front+4.02),.061,WHITE)
    for x in [split+2.5,split+10.7,split+19.1]: windows(x,2.85,front,4.27,.57,3)
    for x in [split+6.6,split+14.9]: door(x,front,3.19,3.21)
    slab(Vector3(7.,4.78,front+7.9),Vector3(6.12,.66,.25),WHITE)
    for x in [left,split,w*.5-.1]:
        slab(Vector3(x,1.84,front-.16),Vector3(.12,4.,.12),IRON)

func office(w:float,d:float):
    shed(Vector3.ZERO,w,d,3.26,.98,"7d8180","585963")
    for i in 25:
        slab(Vector3(i*.67-8.,1.64,-d*.5-.04),Vector3(.04,3.2,.09),"949790")
    door(4.7,-d*.5,4.,2.93)
    slab(Vector3(5,3.36,-2.4),Vector3(7.55,.17,6.22),WHITE)
    shed(Vector3(5,3.47,-1.67),6.15,4.4,2.36,.76,WHITE,"63666b")
    windows(5,4.97,-3.88,5.88,.94,5)
    for i in 8: slab(Vector3(1.5+i,3.9,-5.45),Vector3(.05,1.,.05),WHITE)
    slab(Vector3(5,4.38,-5.45),Vector3(7.2,.05,.05),WHITE)

func pier():
    # The long leg of the surveyed line runs down to the short outer return.
    for leg in [[Vector3(9220,5.25,3104),Vector3(9231,4.68,3100)],
            [Vector3(9231,4.68,3100),Vector3(9221,2.91,3068)],
            [Vector3(9221,2.91,3068),Vector3(9226,2.91,3066)]]:
        var a:Vector3=leg[0]
        var b:Vector3=leg[1]
        var along:=(b-a).normalized()
        var side:=along.cross(Vector3.UP).normalized()
        var n:=ceili(a.distance_to(b)/.31)
        for j in n:
            var p:=a.lerp(b,float(j)/n)
            var q:=a.lerp(b,(j+.974)/n)
            quad(p-side,p+side,q+side,q-side,"bbb6a4" if j%4 else "a69a85")
        for sign_m in [-1.,1.]:
            var e:Vector3=side*sign_m*.91
            tube(a+e-Vector3.UP*.14,b+e-Vector3.UP*.14,.19,"dddcd3",4)
            var count:=ceili(a.distance_to(b)/4.4)
            for i in count+1:
                var p:=a.lerp(b,float(i)/count)+e
                tube(Vector3(p.x,-2.,p.z),p+Vector3.UP*.26,.11,TIMBER)
                tube(p,p+Vector3.UP*.32,.118,WHITE)
                view.wildlife.reach.add_post(p+Vector3.UP*.32)
        view.wildlife.screen((a+b)*.5,Vector3(a.distance_to(b),.4,2.),-atan2(along.z,along.x))
    # White handrails on the shoreward bridge.
    for side in [-1.,1.]:
        var a:=Vector3(9220,5.25,3104)+Vector3(.32,0,.88)*float(side)
        var b:=a+Vector3(11,-.57,-4)
        for i in 7:
            var base:=a.lerp(b,i/6.)
            tube(base,base+Vector3.UP*.96,.039,WHITE)
        for h in [.51,.96]:
            tube(a+Vector3.UP*float(h),b+Vector3.UP*float(h),.038,WHITE)
    var platform:=Vector3(9214,2.52,3046)
    slab(platform,Vector3(3.4,.35,3.4),TIMBER)
    for x in [-1.5,1.5]:
        for z in [-1.5,1.5]:
            var top:=platform+Vector3(x,2.53,z)
            tube(top-Vector3.UP*9.,top,.145,TIMBER)
            tube(top-Vector3.UP*.6,top,.15,WHITE)
            view.wildlife.reach.add_post(top)

func ground(x:float,z:float) -> Vector3:
    return Vector3(x,view.water.bottom(Vector2(x,z)),z)

func furniture():
    for x in [9187,9191,9195]:
        var p:=ground(x,3134)
        tube(p-Vector3.UP*.3,p+Vector3.UP*9.,.086,WHITE,8,.042)
        view.signals.burgee(view,p+Vector3.UP*8.92,1.54,x!=9191,false)
    for j in 5:
        var p:=ground(9209+j*2,3109-j*.58)
        slab(p+Vector3.UP*.38,Vector3(1.21,1.1,.86),["3b5260","815232","526054","b24937","414348"][j])
        slab(p+Vector3.UP*.95,Vector3(1.28,.085,.92),IRON)
    for i in 10:
        var p:=ground(9160+i*.47,3095+i*2.28)
        tube(p-Vector3.UP*.32,p+Vector3.UP*.29,.116,IRON)
        tube(p+Vector3.UP*.28,p+Vector3.UP*.38,.157,"e8b445")
