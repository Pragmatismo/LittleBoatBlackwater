## Aquarius. Metres from the waterline amidships. Bow -Z, starboard +X.
## Keep the shell, removable cabin top and moving furniture separate.
extends "res://view/fitout.gd"

const Lines = preload("res://hull_lines.gd")
const STATIONS = Lines.STATIONS
const A1 = preload("res://a1.gd")
var rudder: Node3D
var spare: Node3D
var gauges: Array[MultiMesh] = []

func _ready():
    finish.shader = preload("res://view/trim.gdshader")
    canopy.name = "CabinTop"
    add_child(canopy)
    for batch in [body,top,glass]: batch.begin(Mesh.PRIMITIVE_TRIANGLES)
    hull()
    if a1: machinery()
    cabin()
    cockpit()
    bake(body,self,"HullAndInterior")
    bake(top,canopy,"Coachroof")
    bake(glass,canopy,"Windows",true)

func hull():
    var shades := [IVORY,RUBBER,NAVY,"dfb164",GREEN,"57854d","34584b","243c3a",RUBBER]
    if a1: shades=[IVORY,RUBBER,NAVY,"dfb164",GREEN,"34584b","243c3a"]
    for side in [-1,1]:
        var prev := PackedVector3Array()
        for i in STATIONS.size():
            var now := Lines.chine(STATIONS[i],side)
            if a1:
                now.clear()
                for point in A1.Data.SECTIONS[i]:
                    now.push_back(point*Vector3(side,1.,1.))
                now.reverse()
            if i>0:
                for k in shades.size():
                    if a1: quad(prev[k+1],prev[k],now[k],now[k+1],shades[k])
                    else: quad(prev[k],now[k],now[k+1],prev[k+1],shades[k])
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
                for k in range(0 if a1 else 1,shades.size()):
                    var a := now[k]
                    var b := now[k+1]
                    if a1 and i>0:
                        quad(Vector3(0,b.y,b.z),b,a,Vector3(0,a.y,a.z),shades[k])
                    elif a1: quad(Vector3(0,a.y,a.z),a,b,Vector3(0,b.y,b.z),shades[k])
                    else: quad(a,b,Vector3(0,b.y,b.z),Vector3(0,a.y,a.z),shades[k])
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
    for side in [-1,1]:
        if a1: solar(Vector3(side*.432,1.025,-2.84),.35,.44,.147,2,3)
        else: solar(Vector3(side*.422,1.025,-2.84),.354,.84,.147,2,4)
        # Quarter vents, amber running lights and fairleads.
        for i in 5:
            var a := Vector3(side*(1.041-i*.009),.746,2.53+i*.076)
            bar(a,a+Vector3(0,.136,-.047),.032,GRAPHITE)
        slab(Vector3(.702*side,.763,3.492),Vector3(.324,.079,.029),GRAPHITE,.012)
        for i in 7:
            slab(Vector3(side*(.582+i*.04),.763,3.51),Vector3(.033,.043,.016),SIGNAL,.005)
        for z in [-2.65,2.27]:
            var p := Vector3(side*(.819 if z<0 else 1.134),.977 if z<0 else .69,z)
            slab(p,Vector3(.065,.023,.194),STEEL,.018)
            for dz in [-.045,.045]: slab(p+Vector3(0,.028,dz),Vector3(.036,.046,.028),CHROME)
            tube(p+Vector3(0,.05,-.119),p+Vector3(0,.05,.119),.017,CHROME)
    tread(Vector3(0,1.035,-2.91),.423,1.14,.147,10)
    slab(Vector3(0,.769,3.363),Vector3(1.86,.315,.248),IVORY,.08)
    text_plate(Label3D.new(),Vector3(0,.363,3.48),0,"A Q U A R I U S",.0032,WHITE)
    slab(Vector3(0,.108,3.58),Vector3(1.94,.093,.39),NAVY,.12)
    slab(Vector3(0,.164,3.59),Vector3(1.86,.036,.33),SOLE,.09)

func machinery():
    # Fixed pod ahead of the propeller plane, protective shoe beneath it.
    var hub := A1.Data.HUB
    var tip := A1.Data.SKEG
    tube(hub-Vector3.BACK*.324,hub,.078,SLATE)
    slab(hub+Vector3(0,.157,-.17),Vector3(.063,.33,.14),GRAPHITE,.02)
    slab(Vector3(0,-.83,2.45),Vector3(.048,.17,.106),SLATE,.018)
    slab(tip+Vector3(0,.014,-.085),Vector3(.052,.028,.264),GRAPHITE,.019)
    tube(hub-Vector3.BACK*.035,hub+Vector3.BACK*.038,.028,HONEY)
    for i in 3:
        var blade := Basis(Vector3.BACK,i*TAU/3.)
        slab(hub+blade.y*.073,Vector3(.047,.108,.014),HONEY,.006,blade*Basis(Vector3.UP,.42))
    rudder=Node3D.new()
    rudder.name="Rudder"
    rudder.position=A1.RUDDER
    add_child(rudder)
    geometry=SurfaceTool.new()
    geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
    tube(Vector3.UP*.043,Vector3.UP*.44,.022,STEEL)
    slab(Vector3(0,.166,.065),Vector3(.039,.332,.286),NAVY,.016)
    bake(geometry,rudder,"Blade")
    geometry=body
    for z in [1.32,2.06]:
        if z>2.:
            spare=Node3D.new()
            spare.name="SecondPack"
            add_child(spare)
            geometry=SurfaceTool.new()
            geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
        slab(Vector3(0,-.12,z),Vector3(.63,.24,.32),GRAPHITE,.022)
        if z>2.:
            bake(geometry,spare,"Battery")
            geometry=body
        slab(Vector3(0,-.256,z),Vector3(.685,.032,.36),STEEL,.02)

func tread(p: Vector3,w: float,d: float,rake: float,count: int):
    var t := Basis(Vector3.RIGHT,rake)
    slab(p,Vector3(w,.044,d),RUBBER,.048,t)
    for i in count:
        var q := p+t*Vector3(0,.025,((i+.5)/count-.5)*d)
        slab(q,Vector3(w-.068,.009,d/count*.76),SLATE,.012,t)
        if i%3==0: slab(q+t.x*(w*.5-.061)+t.y*.006,Vector3(.028,.004,.01),AMBER,0.,t)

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
    saloon()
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
    tread(Vector3(0,1.594,-.49),.49,2.25,-.038,19)
    # A narrow raised bridge carries the foot loads over the glass.
    for i in 4:
        var q := Vector3(0,1.048+i*.147,-2.279+i*.202)
        slab(q,Vector3(.319,.067,.216),GRAPHITE,.024)
        slab(q+Vector3(0,.036,.071),Vector3(.283,.014,.048),STEEL,.007)
    for side in [-1,1]:
        if a1:
            for dz in [-.402,.402]:
                solar(Vector3(.622*side,1.594,-.548)+tilt.z*dz,.668,.78,-.038,4,5)
        else: solar(Vector3(.589*side,1.594,-.548),.629,2.023,-.038,3,10)
        bar(Vector3(side*.127,.951,-2.386),Vector3(side*.127,1.521,-1.564),.052,NAVY)
        var a := Vector3(side*.322,1.653,.699)
        var b := Vector3(side*.322,1.719,.077)
        tube(a,b,.018,CHROME)
        tube(b,b-Vector3.UP*.146,.018,CHROME)
        tube(a,Vector3(.465*side,1.493,.602),.02,CHROME)
        tube(Vector3(.465*side,1.493,.602),Vector3(.465*side,1.046,.602),.02,CHROME)
        slab(Vector3(side*.481,.822,.641),Vector3(.146,.061,.157),GRAPHITE,.016)
        for j in 3:
            slab(Vector3(side*.481,.855,.598+.046*j),Vector3(.115,.009,.021),STEEL)
        slab(Vector3(side*.684,1.549,.589),Vector3(.431,.074,.099),NAVY,.034)
        for j in 4:
            slab(Vector3(side*(.554+j*.074),1.55,.642),Vector3(.052,.017,.008),LIGHT)
    geometry = body

func cockpit():
    slab(Vector3(0,.288,2.104),Vector3(2.082,.144,2.449),TRIM,.14)
    planks(Vector3(0,.364,1.796),1.98,1.84,21)
    for side in [-1,1]:
        slab(Vector3(side*.743,.29,.723),Vector3(.632,.14,.376),SOLE)
        slab(Vector3(side*.84,.883,3.211),Vector3(.13,.25,.24),IVORY,.037)
        bar(Vector3(.958*side,.65,2.031),Vector3(.891*side,.65,2.814),.082,WOOD)
        bar(Vector3(.914*side,.639,2.031),Vector3(.846*side,.639,2.814),.012,LIGHT)
    locker("Bench",Vector3(0,.497,2.936),Vector3(1.83,.276,.576),true)
    for i in 3:
        pad(Vector3((i-1)*.61,.906,3.256),Vector3(.604,.134,.42),SEAT,Basis(Vector3.RIGHT,-1.46),true)
    if not a1: solar(Vector3(0,.944,3.411),1.72,.18,0.,9,1)
    locker("Lounger",Vector3(-.776,.49,1.387),Vector3(.521,.26,1.472),false)
    for i in 2:
        pad(Vector3(-.994,.868,1.02+i*.735),Vector3(.402,.131,.724),SEAT,Basis(Vector3.BACK,-1.43),true)
    pad(Vector3(-.776,.884,.736),Vector3(.522,.137,.431),SADDLE,Basis(Vector3.RIGHT,1.45),true)
    bucket_seat()
    dashboard()

func bucket_seat():
    var base := Vector3(.719,.381,1.729)
    slab(base,Vector3(.424,.037,.418),STEEL,.075)
    tube(base,base+Vector3.UP*.57,.095,GRAPHITE)
    for h in [.036,.086,.424,.502]:
        tube(base+Vector3.UP*h,base+Vector3.UP*(h+.035),.103,CHROME)
    var rake := Basis(Vector3.RIGHT,-1.405)
    slab(Vector3(.719,.967,1.707),Vector3(.605,.127,.599),GRAPHITE,.084)
    pad(Vector3(.719,1.076,1.703),Vector3(.541,.141,.535),SEAT,Basis.IDENTITY,true)
    pad(Vector3(.719,1.348,1.997),Vector3(.557,.158,.706),GRAPHITE,rake)
    pad(Vector3(.719,1.353,1.925),Vector3(.486,.142,.621),SEAT,rake,true)
    for side in [-1,1]:
        pad(Vector3(.719+side*.237,1.147,1.712),Vector3(.10,.156,.504),SEAT,Basis.IDENTITY,true)
        pad(Vector3(.719+side*.214,1.368,1.853),Vector3(.116,.158,.459),SEAT,rake,true)
        tube(Vector3(.719+side*.102,1.593,1.99),Vector3(.719+side*.102,1.756,2.021),.013,CHROME)
    for j in 6:
        pad(Vector3(.719,1.145,1.493+.058*j),Vector3(.347,.031,.056),SADDLE)
        pad(Vector3(.719,1.204+.069*j,1.818+.011*j),Vector3(.328,.046,.067),SADDLE,rake)
    pad(Vector3(.719,1.756,2.016),Vector3(.423,.175,.211),SEAT,rake,true)
    for i in 3:
        slab(Vector3(.676+i*.041,1.356,2.087),Vector3(.024,.104,.008),AMBER,0.,
            Basis(Vector3.RIGHT,.165)*Basis(Vector3.BACK,-.36))

func dashboard():
    slab(Vector3(.734,.836,.706),Vector3(.617,.943,.311),IVORY,.061)
    slab(Vector3(.735,1.252,.803),Vector3(.646,.232,.403),GRAPHITE,.056)
    slab(Vector3(.735,1.368,.803),Vector3(.622,.032,.391),WOOD,.056)
    for j in 5:
        slab(Vector3(.727,.745+j*.041,.871),Vector3(.287,.016,.026),SLATE,.009)
    for j in 2:
        slab(Vector3(.713,.439+j*.16,1.011-j*.077),Vector3(.466,.042,.158),GRAPHITE,.026)
        for k in 3: slab(Vector3(.713,.463+j*.16,.966-j*.077+.043*k),Vector3(.372,.009,.023),STEEL)
    # Instrument binnacle, angled towards the seated eye.
    var dash := Transform3D(Basis(Vector3.RIGHT,-.32),Vector3(.718,1.494,.771))
    var face := dash.basis*Basis(Vector3.RIGHT,PI/2)
    pad(dash.origin,Vector3(.617,.17,.291),RUBBER,face)
    slab(dash*Vector3(0,0,.086),Vector3(.561,.228,.009),"0c161a",.004,dash.basis)
    text_plate(instruments,dash*Vector3(0,.006,.094),0,"",.00092,"ffbc68")
    instruments.basis = dash.basis
    legend(dash*Vector3(0,.096,.095),"C O U R S E                  S O G",.011,PALE,dash.basis)
    legend(dash*Vector3(0,-.089,.095),"K E E L                   C E L L S",.011,PALE,dash.basis)
    # Paired LED ladders for motor demand and battery charge.
    for side in [-1,1]:
        var strip := MultiMesh.new()
        strip.transform_format = MultiMesh.TRANSFORM_3D
        strip.use_colors = true
        strip.instance_count = 8
        var lens := BoxMesh.new()
        lens.size = Vector3(.026,.012,.002)
        var glow := StandardMaterial3D.new()
        glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        glow.vertex_color_use_as_albedo = true
        lens.material = glow
        strip.mesh = lens
        for j in 8:
            var pos := dash*Vector3(side*.247,j*.024-.084,.095)
            slab(pos,Vector3(.026,.012,.006),SLATE,0.,dash.basis)
            var warning := j>=6 if side<0 else j<2
            strip.set_instance_color(j,Color(SIGNAL if warning else LIGHT))
            strip.set_instance_transform(j,Transform3D(dash.basis,pos+dash.basis.z*.004))
        var leds := MultiMeshInstance3D.new()
        leds.multimesh = strip
        leds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(leds)
        gauges.append(strip)
    for j in 4:
        slab(Vector3(.468,.98+j*.052,.882),Vector3(.056,.044,.045),RUBBER,.007)
        slab(Vector3(.468,.99+j*.052,.906),Vector3(.034,.008,.005),SIGNAL if j==2 else PALE)
    # Mechanical throttle quadrant linked to the lever setting.
    slab(Vector3(.999,1.168,1.202),Vector3(.142,.179,.371),GRAPHITE,.045)
    slab(Vector3(.999,1.26,1.202),Vector3(.034,.008,.287),INSET,.003)
    for i in 9:
        slab(Vector3(.959,1.26,1.08+.03*i),Vector3(.017,.009,.006),SIGNAL if i==4 else STEEL)
    throttle.position = Vector3(.999,1.253,1.202)
    add_child(throttle)
    geometry = SurfaceTool.new()
    geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
    slab(Vector3(0,.079,0),Vector3(.021,.158,.044),STEEL,.006)
    pad(Vector3(0,.167,0),Vector3(.086,.064,.11),RUBBER)
    slab(Vector3(0,.199,0),Vector3(.052,.005,.023),SIGNAL,.002)
    bake(geometry,throttle,"Power")
    geometry = body
    tube(Vector3(.719,1.249,.918),Vector3(.719,1.307,1.084),.046,CHROME)
    wheel.position = Vector3(.719,1.307,1.084)
    add_child(wheel)
    geometry = SurfaceTool.new()
    geometry.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in 36:
        var a := Vector3.RIGHT.rotated(Vector3.BACK,i*TAU/36.)*.193
        var b := Vector3.RIGHT.rotated(Vector3.BACK,(i+1)*TAU/36.)*.193
        tube(a,b,.017,AMBER if i in [8,9] else RUBBER)
        if i in [1,17,27]:
            bar(Vector3.ZERO,a,.036,STEEL)
            for j in 3:
                var q := a*(.45+.156*j)
                tube(q,q+Vector3.BACK*.02,.009,INSET)
    tube(Vector3.ZERO,Vector3.BACK*.037,.056,GRAPHITE)
    tube(Vector3.BACK*.037,Vector3.BACK*.042,.034,HONEY)
    bake(geometry,wheel,"Rim")
    geometry = body

func display(craft):
    var heading := roundi(rad_to_deg(craft.angle)+450)%360
    var speed: float = craft.velocity.length()*craft.KNOTS
    var line := "%03d°    %.1f kn\n%.2f m    %d%%" % [heading,speed,craft.clearance,roundi(100.*craft.wh/craft.capacity)]
    if line!=instruments.text:
        instruments.text = line
    var origin := Vector2.ZERO if regional else Vector2(-500,-330)
    var size := Vector2(12000,8000) if regional else Vector2(1400,700)
    plotter.set_shader_parameter("centre",(craft.position-origin)/size)
    plotter.set_shader_parameter("extent",(Vector2(1560,780) if regional else Vector2(660,330))/size)
    plotter.set_shader_parameter("heading",craft.bow())
    if a1:
        rudder.rotation.y = deg_to_rad(craft.helm*craft.HELM_DEGREES)
        spare.visible = craft.profile=="second_pack"
    wheel.rotation.z = -craft.helm*1.9
    throttle.rotation.x = -craft.lever*.64
    gauges[0].visible_instance_count = clampi(ceili(craft.motor*8./craft.MAX_W),0,8)
    gauges[1].visible_instance_count = clampi(ceili(craft.wh*8./craft.capacity),0,8)
