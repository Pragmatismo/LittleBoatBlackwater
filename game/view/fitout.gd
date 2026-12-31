## Built-in furniture and removable equipment. Starboard faces local -X.
extends "res://view/joinery.gd"

const STARBOARD = Basis(Vector3.UP,-PI/2)
var plotter := ShaderMaterial.new()
var regional := false
var throttle := Node3D.new()

func forward_bay():
    # Two rigid pocket doors disappear behind the cheek panels. The bay
    # extends under the foredeck, leaving a clean opening between the berths.
    if a1:
        slab(Vector3(0,.47,-2.23),Vector3(1.48,.88,.048),SLATE)
        slab(Vector3(.045,-.027,-2.21),Vector3(.74,.24,.035),SLATE)
    else: slab(Vector3(0,.30,-2.23),Vector3(1.48,1.22,.048),SLATE)
    for y in [-.109 if a1 else -.255,.585]:
        slab(Vector3(.045,y,-2.003),Vector3(.728,.046,.425),GRAPHITE)
    for sign_x in [-1,1]:
        if a1:
            slab(Vector3(.045+sign_x*.35,.238,-2.003),Vector3(.032,.69,.425),SLATE)
            slab(Vector3(.045+sign_x*.32,.245,-2.16),Vector3(.029,.604,.022),STEEL)
        else:
            slab(Vector3(.045+sign_x*.35,.161,-2.003),Vector3(.032,.84,.425),SLATE)
            slab(Vector3(.045+sign_x*.32,.16,-2.16),Vector3(.029,.752,.022),STEEL)
        for i in range(3 if a1 else 0,15):
            slab(Vector3(.045+sign_x*.32,-.18+i*.048,-2.147),Vector3(.013,.019,.006),INSET)
        if a1:
            slab(Vector3(.045+sign_x*.611,.468,-1.8),Vector3(.53,.884,.049),IVORY)
        else: slab(Vector3(.045+sign_x*.611,.30,-1.8),Vector3(.53,1.22,.049),IVORY)
        var pivot := hinge("BayPort" if sign_x<0 else "BayStarboard",Vector3(.045+sign_x*.17,.25 if a1 else .155,-1.854))
        slab(Vector3.ZERO,Vector3(.336,.598 if a1 else .788,.036),RUBBER,.009)
        slab(Vector3(0,.002,.019),Vector3(.322,.575 if a1 else .765,.011),SLATE,.005)
        for i in 6:
            slab(Vector3(0,(-.21 if a1 else -.284)+i*.021,.027),Vector3(.239,.009,.006),INSET)
        pull(Vector3(-sign_x*.067,.022,.029))
        bake(geometry,pivot,"Access")
        geometry = body
    slab(Vector3(.045,.724,-1.826),Vector3(.74,.326,.078),IVORY)
    slab(Vector3(.045,.595,-1.776),Vector3(.724,.094,.044),GRAPHITE)
    slab(Vector3(.045,.531,-1.795),Vector3(.675,.008,.021),LIGHT)
    legend(Vector3(.045,.594,-1.75),"03    /    ELECTRONICS",.023,"efb870")
    for side in [-1,1]:
        for j in 3:
            slab(Vector3(.045+side*(.252+.021*j),.595,-1.75),Vector3(.011,.036,.007),SIGNAL)
    slab(Vector3(0,.867,-2.095),Vector3(1.729,.075,.582),IVORY)
    slab(Vector3(0,.86,-1.8),Vector3(1.706,.046,.049),GRAPHITE)
    slab(Vector3(.045,-.093 if a1 else -.267,-1.81),Vector3(.738,.061,.082),STEEL)

func workstation():
    # Folded brackets leave the knee space under the laptop free.
    for z in [-1.72,-.963]:
        slab(Vector3(.643,.31,z),Vector3(.425,.042,.038),STEEL)
        bar(Vector3(.453,.3,z),Vector3(.838,.05,z),.036,GRAPHITE)
    slab(Vector3(.633,.357,-1.342),Vector3(.477,.056,.864),GRAPHITE,.038)
    slab(Vector3(.636,.389,-1.342),Vector3(.45,.014,.844),WOOD,.029)
    slab(Vector3(.407,.389,-1.342),Vector3(.018,.035,.765),STEEL,.008)
    # A live north-up crop of exactly the relief texture used by M.
    var frame := Transform3D(STARBOARD*Basis(Vector3.RIGHT,-.12),Vector3(.786,.886,-1.338))
    var front := frame.basis*Basis(Vector3.RIGHT,PI/2)
    slab(Vector3(.828,.813,-1.338),Vector3(.07,.209,.226),STEEL,.016)
    for i in 5: slab(Vector3(.812,.588+i*.023,-1.657),Vector3(.015,.009,.108),SLATE)
    pad(frame.origin,Vector3(.772,.066,.386),GRAPHITE,front)
    slab(frame*Vector3(0,0,.036),Vector3(.694,.342,.012),INSET,.005,frame.basis)
    var map := MeshInstance3D.new()
    var panel := QuadMesh.new()
    panel.size = Vector2(.626,.313)
    plotter.shader = preload("res://view/plotter.gdshader")
    panel.material = plotter
    map.mesh = panel
    map.name = "LocalChart"
    map.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    map.transform = frame.translated_local(Vector3(0,0,.044))
    add_child(map)
    for j in 6:
        slab(frame*Vector3(.36,.119-j*.046,.036),Vector3(.024,.03,.021),SIGNAL if j==5 else STEEL,.004,frame.basis)
    laptop()
    # Standby media panel over the aft half of the sideboard.
    pad(Vector3(.803,.828,-.257),Vector3(.983,.075,.533),GRAPHITE,Basis(Vector3.BACK,PI/2)*Basis(Vector3.UP,PI/2))
    slab(Vector3(.761,.83,-.257),Vector3(.016,.438,.846),"101c25")
    slab(Vector3(.749,.587,.146),Vector3(.008,.009,.025),SIGNAL)
    legend(Vector3(.752,.588,-.26),"A Q U A R I U S",.015,PALE,STARBOARD)

func laptop():
    # Keep this as one removable object, independent of the built-in shelf.
    var unit := Node3D.new()
    unit.name = "OldLaptop"
    unit.transform = Transform3D(STARBOARD,Vector3(.579,.397,-1.332))
    add_child(unit)
    geometry = SurfaceTool.new()
    geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
    slab(Vector3(0,.015,0),Vector3(.365,.031,.258),"393a39",.015)
    slab(Vector3(0,.032,0),Vector3(.362,.012,.25),"666560",.011)
    slab(Vector3(0,.039,-.036),Vector3(.321,.006,.134),INSET,.005)
    for row in 6:
        for j in 16:
            if row==5 and j in [5,6,8,9]: continue
            var space := row==5 and j==7
            var p := Vector3((j-7.5)*.0197,.044,row*.021-.089)
            var tone := "373737" if (j+row)%5 else "494747"
            if row==2 and j==3: tone = "b4a582"
            slab(p,Vector3(.096 if space else .017,.008,.018),tone,.002)
            if not space: slab(p+Vector3(-.002,.0045,-.002),Vector3(.004,.001,.003),PALE)
    # Worn palm rest, a mismatched key, power and disk LEDs.
    for i in 9:
        slab(Vector3(-.143+.009*i,.0386,.078+.004*sin(i)),Vector3(.012,.001,.005),
            "929083",.002,Basis(Vector3.UP,.4*i))
    for i in 3:
        slab(Vector3(.083+i*.032,.025,.129),Vector3(.017,.005,.002),LIGHT if i==0 else INSET)
    slab(Vector3(-.019,.039,.075),Vector3(.103,.004,.069),SLATE,.004)
    slab(Vector3(.119,.039,.084),Vector3(.043,.003,.032),"3c6467",.002,Basis(Vector3.UP,.09))
    for i in 8:
        slab(Vector3(-.137+i*.004,.039,.104-i*.003),Vector3(.023,.002,.0017),PALE,0.,Basis(Vector3.UP,.41))
    for side in [-1,1]:
        tube(Vector3(side*.104,.045,-.111),Vector3(side*.158,.045,-.111),.014,INSET)
    var tilt := Basis(Vector3.RIGHT,-.23)
    var hinge_at := Vector3(0,.042,-.11)
    slab(hinge_at+tilt.y*.111,Vector3(.359,.227,.023),"454543",.011,tilt)
    slab(hinge_at+tilt*Vector3(0,.114,.013),Vector3(.314,.181,.006),"102722",.003,tilt)
    # Gaffer tape over a cracked corner and a yellowed repair patch.
    slab(hinge_at+tilt*Vector3(-.146,.195,.018),Vector3(.087,.022,.004),STEEL,0.,tilt*Basis(Vector3.BACK,.69))
    slab(hinge_at+tilt*Vector3(.138,.026,.019),Vector3(.048,.019,.005),"b9a581",0.,tilt*Basis(Vector3.BACK,.08))
    bake(geometry,unit,"Notebook")
    geometry = body
    var boot := Label3D.new()
    boot.text = "A:\\> _"
    boot.font_size = 40
    boot.pixel_size = .00056
    boot.outline_size = 0
    boot.modulate = Color("75d594")
    boot.transform = Transform3D(tilt,hinge_at+tilt*Vector3(-.092,.167,.017))
    unit.add_child(boot)

func cabinet(key: String,z: float):
    if a1: slab(Vector3(.839,.17,z),Vector3(.024,.61,.63),TRIM)
    else: slab(Vector3(.839,.094,z),Vector3(.024,.762,.63),TRIM)
    legend(Vector3(.417,.513,z),"01    /    STOW" if key=="Cupboard0" else "02    /    STOW",.018,PALE,STARBOARD)
    for sign_z in [-1,1]:
        if a1: slab(Vector3(.644,.17,z+sign_z*.302),Vector3(.404,.61,.024),GRAPHITE)
        else: slab(Vector3(.644,.09,z+sign_z*.302),Vector3(.404,.771,.024),GRAPHITE)
    for y in [-.122 if a1 else -.273,.085,.458]:
        slab(Vector3(.657,y,z),Vector3(.383,.026,.601),WOOD)
        slab(Vector3(.478,y+.012,z),Vector3(.018,.041,.593),STEEL)
    var pivot := hinge(key,Vector3(.451,-.246,z))
    slab(Vector3(0,.343,0),Vector3(.031,.689,.563),GRAPHITE,.012)
    for i in 14:
        slab(Vector3(-.018,.029+i*.048,0),Vector3(.008,.044,.536),SLATE,.003)
    pull(Vector3(-.024,.125,0),STARBOARD)
    bake(geometry,pivot,"Shutter")
    geometry = body

func locker(key: String,p: Vector3,s: Vector3,athwart: bool):
    var half := s*.5
    slab(p-Vector3.UP*(half.y-.019),Vector3(s.x,.038,s.z),TRIM)
    for side in [-1,1]:
        slab(p+Vector3(side*(half.x-.017),0,0),Vector3(.034,s.y,s.z),GRAPHITE)
        slab(p+Vector3(0,0,side*(half.z-.017)),Vector3(s.x,s.y,.034),GRAPHITE)
    var offset := Vector3(0,0,-half.z) if athwart else Vector3(half.x,0,0)
    var pivot := hinge(key,p+Vector3.UP*half.y-offset)
    slab(offset+Vector3.UP*.021,Vector3(s.x,.042,s.z),RUBBER,.018)
    var pieces := 3 if athwart else 2
    for j in pieces:
        var t := (j+.5)/pieces-.5
        var dim := Vector3(s.x/pieces-.008,.145,s.z) if athwart else Vector3(s.x,.145,s.z/pieces-.008)
        var q := offset+Vector3(0,.111,0)+(Vector3(s.x*t,0,0) if athwart else Vector3(0,0,s.z*t))
        pad(q,dim,SEAT,Basis.IDENTITY,true)
        for rib in 6:
            pad(q+Vector3(0,.069,(rib-2.5)*dim.z*.122),Vector3(dim.x*.71,.032,dim.z*.119),SADDLE)
    pull(offset*2.+Vector3.UP*.023,Basis(Vector3.UP,PI if athwart else PI/2))
    bake(geometry,pivot,"Cushions")
    geometry = body

func saloon():
    if a1:
        # 600 mm clear down the centre. Sloping lining closes the bilges
        # beneath the sofa, desk and shallow cupboards.
        slab(Vector3(0,-.32,-.70),Vector3(.60,.04,2.20),RUBBER)
        planks(Vector3(0,-.294,-.70),.60,2.18,7)
        slab(Vector3(0,-.18,-1.774),Vector3(.61,.25,.042),TRIM)
        for sign_x in [-1,1]:
            var a := Vector3(sign_x*.295,-.30,-1.79)
            var b := Vector3(sign_x*.884,.042,-1.79)
            if sign_x>0:
                # Drop the lining under the lower stowage shelves aft of the desk.
                var jamb := Vector3(.884,-.148,-.91)
                quad(a,b,Vector3(.884,.042,-.91),Vector3(.295,-.30,-.91),TRIM)
                a.z=-.91
                b=jamb
            var span := Vector3(0,0,.41-a.z)
            quad(a,b,b+span,a+span,TRIM)
            if sign_x>0:
                quad(b,b+span,Vector3(.884,.022,.41),Vector3(.884,.022,-.91),TRIM)
                tri(a,b,Vector3(.884,.042,-.91),TRIM)
            bar(Vector3(sign_x*.295,-.29,-1.79),a+span+Vector3.UP*.01,.019,HONEY)
            slab(Vector3(sign_x*.884,.47,-.669),Vector3(.076,.90,2.443),IVORY)
            slab(Vector3(sign_x*.687,.435,.504),Vector3(.535,.97,.109),IVORY)
    else:
        slab(Vector3(0,CABIN_FLOOR-.03,-.744),Vector3(1.70,.06,2.295),RUBBER)
        planks(Vector3(.262,CABIN_FLOOR+.006,-.729),1.164,2.182,13)
    for side in [-1,1]:
        if not a1: slab(Vector3(side*.884,.31,-.669),Vector3(.076,1.22,2.443),IVORY)
        if not a1: slab(Vector3(side*.687,.31,.504),Vector3(.535,1.22,.109),IVORY)
        slab(Vector3(side*.72,.94,.51),Vector3(.641,.66,.13),IVORY)
        slab(Vector3(side*.836,.798,-.689),Vector3(.042,.095,2.185),WOOD)
        slab(Vector3(side*.814,.764,-.689),Vector3(.008,.009,2.182),LIGHT)
    for i in 3:
        var q := Vector3(0,-.215+i*.22,.458+.182*i)
        slab(q,Vector3(.855,.23,.19),GRAPHITE)
        slab(q+Vector3.UP*.12,Vector3(.85,.026,.196),SOLE,.01)
        for j in 3: slab(q+Vector3(0,.134,.028*j-.022),Vector3(.761,.005,.012),RUBBER)
        slab(q+Vector3(0,.063,-.097),Vector3(.42,.013,.01),LIGHT)
    if a1:
        locker("Sofa",Vector3(-.589,.026,-.698),Vector3(.611,.134,2.13),false)
        slab(Vector3(-.30,-.159,-.698),Vector3(.032,.275,2.13),GRAPHITE)
    else: locker("Sofa",Vector3(-.589,-.104,-.698),Vector3(.611,.394,2.13),false)
    for i in 3:
        pad(Vector3(-.781,.471,-1.404+i*.71),Vector3(.427,.159,.699),SEAT,Basis(Vector3.BACK,-1.412),true)
    pad(Vector3(-.57,.505,-1.687),Vector3(.535,.156,.415),SADDLE,Basis(Vector3.RIGHT,1.31),true)
    for i in 2: cabinet("Cupboard"+str(i),-.565+i*.63)
    slab(Vector3(.653,.506,-.253),Vector3(.453,.065,1.327),WOOD,.029)
    slab(Vector3(.435,.522,-.253),Vector3(.026,.064,1.293),GRAPHITE,.012)
    forward_bay()
    preload("res://binder/guide.gd").fit(self)
    workstation()
    companion_volume()

func companion_volume():
    var p := Vector3(.594,.539,-.25)
    var cloth := "124039"
    var gilt := "efc976"
    for y in [.005,.054]:
        slab(p+Vector3.UP*y,Vector3(.25,.010,.342),cloth,.007)
    slab(p+Vector3.UP*.03,Vector3(.241,.042,.331),"f3dfb0",.003)
    slab(p+Vector3(0,.029,-.163),Vector3(.248,.053,.019),cloth,.005)
    for sign_x in [-1,1]:
        slab(p+Vector3(sign_x*.108,.059,0),Vector3(.002,.002,.283),gilt)
        slab(p+Vector3(0,.059,sign_x*.141),Vector3(.218,.002,.002),gilt)
        slab(p+Vector3(sign_x*.08,.03,-.169),Vector3(.008,.059,.01),gilt)
    var up := Basis(Vector3.BACK,Vector3.RIGHT,Vector3.UP)
    legend(p+Vector3(.042,.061,0),"A LITTLE COMPANION TO THE",.012,gilt,up)
    legend(p+Vector3(.011,.061,0),"BLACKWATER",.026,gilt,up)
    for j in 3:
        for side in [-1,1]:
            slab(p+Vector3(-.048-.009*j,.06,.018*side),Vector3(.003,.002,.04),gilt,0.,Basis(Vector3.UP,.26*side))
    slab(p+Vector3(-.076,.043,.07),Vector3(.154,.002,.019),"b04728")
