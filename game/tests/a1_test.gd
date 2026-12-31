extends SceneTree

const Drive = preload("res://drive.gd")
const A1 = Drive.A1
const DT := 1./60.
var failures := 0

func check(ok: bool, reason: String):
    if not ok:
        failures+=1
        if failures<18: push_error(reason)

class Bank:
    var level := 0.
    var slope := 0.
    var bank := false
    var regional := false
    var maldon := false
    var limits := Rect2(-25,-25,50,50)
    func flow(_p): return Vector2.ZERO
    func air(_p): return Vector2.ZERO
    func panel_fraction(_p): return 0.
    func depth(p: Vector2) -> float:
        return maxf(0.,level-bottom(p))
    func bottom(p: Vector2) -> float:
        if bank: return -.72 if p.x < -2.5 and p.y<-.008 else -.80
        return -.8+slope*p.x

func _initialize():
    run.call_deferred()

func key(t,code):
    var event := InputEventKey.new()
    event.pressed=true
    event.keycode=code
    t._unhandled_input(event)

func static_trials():
    # Reference rows from lab/aquarius/results.csv, at the helm.
    var expected := {
        "solo":[1907.2,.419394,.092113,.744939],
        "party":[2367.2,-1.46699,2.01622,.850920],
        "starboard":[2367.2,8.858254,1.721343,.819541],
        "second_pack":[1955.7,.397423,.240266,.754494],
        "party_bags_forward":[2367.2,-1.373655,1.303344,.826634]
    }
    var bed := Bank.new()
    var b := Drive.new()
    for id in A1.Data.CASES:
        b.fit(id,bed)
        var h := b.a1
        var mass := b.mass
        var heel := -rad_to_deg(h.rest.z)
        var trim := rad_to_deg(atan(tan(h.rest.y)/cos(h.rest.z)))
        print(id,"  kg ",mass," heel ",heel," trim ",trim," draught ",h.draught)
        if expected.has(id):
            var target: Array=expected[id]
            check(absf(mass-target[0])<.1 and absf(heel-target[1])<.001 and absf(trim-target[2])<.001 and absf(h.draught-target[3])<.001,id+" differs from tank")
        check(absf(h.data.draft-h.draught)<.00001,id+" loading panel draft")
        check(h.probes.size()==33 and h.limiting=="skeg" and h.moments.x>7.,id+" probes and waterplane")
        check(h.inertia[h.inertia.min_axis_index()]>0. and h.stiffness.z>0.,id+" restoring moment")
        for strip in h.strips:
            check(absf(strip.volume(0.))<.00001 and strip.volume(-.5)<=0. and strip.volume(.5)>=0.,id+" strip sign")
        h.step(DT,mass,0.,0.,0.)
        h.pose+=Vector3(.09,-.04,.06)
        for i in 900: h.step(DT,mass,0.,0.,0.)
        check(h.pose.distance_to(h.rest)<.0001 and h.rate.length()<.0001,id+" free decay")
    b.fit("solo",bed)
    check(b.clearance>0.,"Solo clears flat shoal")
    bed.slope=.26
    check(b.gap(bed,Vector2.ZERO)<0. and b.point_name() in ["keel","chine"],"Rising bank meets hull first")
    bed.slope=0.
    b.moored=false
    b.position=Vector2.ZERO
    bed.bank=true
    b.yaw=.4
    b.tick(DT,0.,0.,bed)
    check(b.contact=="Skeg touching" and b.angle==0. and b.yaw==0. and b.clearance>0.,"Swinging stern cannot turn through a bank")
    bed.bank=false
    b.fit("party",bed)
    check(b.grounded and b.clearance<0.,"Party touches skeg")
    check(not b.hull.ready and b.hull.pose==b.hull.rest,"Grounding ends previous motion")
    b.fit("solo",bed)
    check(not b.grounded,"Refloats after unloading")
    b.hull.step(DT,b.mass,0.,0.,0.)
    b.a1.move_skipper(Vector3(0,2.,-2.85))
    b.hull.step(DT,b.mass,0.,0.,0.)
    check(b.hull.entry.length()<.00001,"Changing datum cannot launch spray")
    check(absf(b.a1.draught-.71481)<.001 and absf(b.a1.rest.y-deg_to_rad(-.704))<.0001,"Foredeck tank row")
    var charge := b.wh
    b.fit("second_pack",bed)
    check(b.capacity==10240. and is_equal_approx(b.wh,charge*2.),"Second pack has the same charge fraction")
    b.motor=3000.
    b.energy(3600.,0.)
    check(absf(b.wh-charge*2.+3028.)<.01,"One hour at full input")
    b.fit("original",bed)
    check(b.mass==Drive.MASS and b.capacity==Drive.CAPACITY and not b.a1,"Reference restored")

func run():
    static_trials()
    var t=load("res://trial.tscn").instantiate()
    root.add_child(t)
    if t.craft.a1: t.select_boat("original")
    t.set_process(false)
    t.set_physics_process(false)
    var b=t.craft
    var crew=t.view.aboard
    var flags: int=t.view.signals.signals_on_water.size()
    var paints: int=t.view.buoy_paints.size()
    var now: int=t.water.clock.utc
    crew.change(crew.HELM)
    t.errand.hook=true
    key(t,KEY_F3)
    key(t,KEY_DOWN)
    t._physics_process(DT)
    check(t.choosing and t.water.clock.utc==now,"Hold clock for loading")
    await process_frame
    key(t,KEY_ENTER)
    await process_frame
    check(b.profile=="solo" and t.view.boat.a1 and t.errand.hook and t.kit.b==t.view.boat,"Swap keeps the hook")
    check(t.pad.get_parent()==t.view.boat and t.view.squalls.windows.get_parent()==t.view.boat.canopy,"Refit instruments and glass")
    check(t.view.boat.get_node("HullAndInterior").mesh.get_aabb().position.y<-.92,"Skeg mesh")
    check(absf(t.view.boat.lids.BayPort.position.y-.25)<.001,"Door runners match shelf height")
    var start: Vector3=b.hull.rest
    crew.change(crew.WALK)
    crew.topside=true
    crew.feet=Vector2(0,-2.85)
    t._physics_process(DT)
    check(b.hull.rest.y<start.y and b.a1.cg.y>.36 and b.a1.cg.z<.34,"Skipper on foredeck")
    crew.change(crew.HELM)
    b.moored=false
    b.lever=.68
    for i in 120: t._physics_process(DT)
    var p: Vector2=b.position
    var v: Vector2=b.velocity
    var pose: Vector3=b.hull.pose
    t.select_boat("party")
    check(b.position==p and b.velocity==v and b.lever==.68 and b.hull.pose.z==pose.z,"Load transfer preserves way")
    for i in 240: t._physics_process(DT)
    t.select_boat("starboard")
    for i in 240: t._physics_process(DT)
    check(b.hull.pose.z<-.08 and b.hull.pose.is_finite(),"Passengers heel the boat")
    t.select_boat("second_pack")
    check(t.view.boat.spare.visible,"Spare machinery fitted")
    t.select_boat("original")
    key(t,KEY_F3)
    key(t,KEY_DOWN)
    key(t,KEY_ESCAPE)
    await process_frame
    t._process(DT)
    check(not t.choosing and not t.view.boat.a1 and b.profile=="original","Cancel and restore")
    check(flags==t.view.signals.signals_on_water.size() and paints==t.view.buoy_paints.size(),"No duplicated signals or hats")
    print("A1 failures ",failures)
    quit(failures)
