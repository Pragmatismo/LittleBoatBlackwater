## godot --headless --path game --script tests/raptor_test.gd
extends SceneTree
const SkyTime = preload("res://almanac/sky.gd")
const Bird = preload("res://birds/bird.gd")
const Hunter = preload("res://birds/raptor.gd")
var errors := 0

func _initialize():
    run.call_deferred()

func check(ok: bool,why: String):
    if ok: return
    errors += 1
    if errors<12: push_error(why)

func reactions(r):
    # Isolate line of sight, direction and species from the navigation trial.
    r.birds.clear()
    var h = Hunter.new("harrier")
    h.sight = 100.
    h.pos = Vector3(3350,5,2450)
    h.velocity = Vector3(8,0,0)
    var patch := {}
    for id in ["pintail","swan","greylag","shelduck","knot"]:
        var b = Bird.new()
        b.key = id
        b.data = r.species[id]
        b.pos = Vector3(3370,1,2450)
        b.home = r.cell(b.flat())
        b.action = "graze" if id=="greylag" else "swim"
        r.birds.append(b)
        patch[id] = b
    patch.shelduck.pos.x -= 40.
    patch.knot.pos.x += 40.
    patch.knot.action = "probe"
    var screen: Callable = r.line_of_sight
    r.line_of_sight = func(_a,_b): return false
    h.disturb(r,{})
    check(patch.pintail.action=="swim","Screened duck")
    r.line_of_sight = func(_a,_b): return true
    h.disturb(r,{})
    check(patch.pintail.action=="fly" and patch.pintail.goal.x>=patch.pintail.pos.x,"Duck escapes away")
    check(patch.swan.action=="swim" and patch.greylag.action=="watch","Selective reaction")
    check(patch.shelduck.action=="swim" and patch.knot.action=="probe","Behind or outside patch")
    var p = Hunter.new("peregrine")
    p.data = r.species.peregrine
    p.pos = h.pos
    p.velocity = h.velocity
    p.sight = 30.
    p.change("glide",30.)
    p.choose(r,{})
    check(p.quarry==null,"Poor visibility")
    p.sight = 150.
    p.disturb(r,{})
    check(patch.knot.action=="probe","Passing falcon")
    p.choose(r,{})
    check(p.action=="pursue" and p.quarry==patch.knot,"Low pursuit")
    p.disturb(r,{})
    check(patch.knot.action=="fly","Hunting falcon")
    r.birds.clear()
    r.line_of_sight = screen

func run():
    var trial = load("res://trial.tscn").instantiate()
    root.add_child(trial)
    trial.set_process(false)
    trial.set_physics_process(false)
    var w = trial.water
    var view = trial.view
    var wild = view.wildlife
    var r = wild.reach
    var k = wild.flights.knot.flight
    var s = wild.flights.starling.flight
    var a = wild.hunters[0]
    var h = wild.hunters[1]
    var origin := Vector2(3350,2450)
    var stamp := SkyTime.stamp(2026,12,11)
    trial.craft.position = origin
    trial.set_scenario_time(stamp+625*60)
    view.aboard.change(view.aboard.WALK)
    view.aboard.topside = true
    view.aboard.binoculars = true
    view.aboard.power = 10.
    view.camera.fov = 9.25
    view.boat.position = Vector3(origin.x,w.level,origin.y)
    view.camera.position = view.boat.position+Vector3.UP*3.5
    view.squalls.extinction = .0003
    wild.update(view,0.)
    check(a.active and h.active and k.stage=="probe","Northey daylight feeding watch")
    for bird in [h,a]:
        view.camera.look_at(bird.pos)
        wild.update(view,0.)
        print("Glass ",wild.sighting)
        check(wild.sighting.get("species")==bird.key,"Telescope "+bird.key)
    var actions := {}
    var peak := 0
    var partial := false
    var caption := false
    for tick in 240:
        w.advance(.1)
        wild.update(view,.1)
        actions[h.action] = true
        actions[a.action] = true
        var count: int = k.reacting.count(1)
        if count>0 and count<k.sections: partial = true
        peak = maxi(peak,count)
        if count>20 and not caption:
            view.camera.look_at(k.frames[k.reacting.find(1)].origin)
            wild.update(view,0.)
            caption = wild.sighting.get("action")=="evade"
        check(a.pos.y>maxf(w.level,w.bottom(a.flat()))+1.7,"Harrier clearance")
        check(h.pos.y>w.level and h.pos.is_finite(),"Falcon clearance")
        check(r.birds.size()<=64,"Local bird budget")
    print("Northey ",actions," · ",peak," sections lifted")
    check(actions.has("stoop") and actions.has("quarter") and actions.has("glide"),"Hunt")
    check(partial and peak>=20 and caption,"Spreading alarm and live caption")
    check(k.reacting.count(1)==0 and k.stage=="probe","Feeding resumes before tide lift")
    trial.set_scenario_time(stamp+937*60)
    wild.update(view,0.)
    check(k.last_alarm==-INF,"New time clears old alarm")
    check(s.stage=="murmurate","Dusk watch")
    if s.sections>0:
        var i: int = s.sections/2
        var point: Vector3 = s.frames[i].origin
        var at: float = s.seconds
        s.alarm(point,Vector3.RIGHT)
        w.advance(2.)
        s.update(w,origin)
        check(s.reacting[i] and s.frames[i].is_finite(),"Airborne evasion")
        var shifted: Vector3 = s.frames[i].origin
        s.arrange(w)
        check(shifted.distance_to(s.frames[i].origin)>4.,"Formation bent")
        w.advance(12.)
        s.update(w,origin)
        check(s.last_alarm==at and s.reacting.count(1)==0,"Airborne recovery")
    # Harriers disturb nearby birds on the ground, not a distant stream.
    trial.set_scenario_time(stamp+625*60)
    wild.update(view,0.)
    var edge: Vector3 = k.frames[0].origin
    a.pos = edge+Vector3(0.,4.,-24.)
    a.velocity = Vector3(0.,0.,7.)
    a.sight = 100.
    a.disturb(r,{"knot":wild.flights.knot})
    k.seconds += 1.5
    k.evade()
    print("Harrier lifted ",k.reacting.count(1)," of ",k.sections," sections")
    check(k.reacting[0] and k.reacting.count(1)<k.sections,"Local harrier alarm")
    reactions(r)
    trial.set_scenario_time(stamp+3600)
    wild.update(view,0.)
    check(not h.active and not a.active,"Nightfall")
    trial.free()
    await create_timer(.2).timeout
    print("Raptor failures ",errors)
    quit(errors)
