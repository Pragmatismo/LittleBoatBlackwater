## godot --headless --path game --script tests/kingfisher_test.gd
extends SceneTree

const S = preload("res://almanac/sky.gd")
var errors := 0

func _initialize():
    run.call_deferred()

func check(ok: bool,reason: String):
    if ok: return
    errors += 1
    if errors<10: push_error(reason)

func run():
    var trial = load("res://trial.tscn").instantiate()
    root.add_child(trial)
    trial.set_process(false)
    trial.set_physics_process(false)
    var w = trial.water
    var view = trial.view
    var wild = view.wildlife
    var r = wild.reach
    var sound = trial.wind_sound
    var origin: Vector2 = w.Region.BERTHS[0]
    var day := S.stamp(2026,12,11)
    trial.set_scenario_time(day+43200)
    view.aboard.change(view.aboard.WALK)
    view.aboard.topside = true
    view.aboard.binoculars = true
    view.aboard.power = 10.
    view.camera.fov = 9.25
    view.boat.position = Vector3(origin.x,w.level,origin.y)
    view.camera.position = view.boat.position+Vector3.UP*3.5
    view.squalls.extinction = .0003
    wild.update(view,0.)
    check(wild.fishers.size()==5,"Bank habitat registration")
    var bird = wild.fishers[0]
    check(bird.active and bird.plumage=="kingfisher","December adult female")
    var branch: Vector3 = bird.pos
    view.camera.look_at(branch)
    wild.update(view,0.)
    print("From the Hythe ",wild.sighting)
    check(wild.sighting.get("species")=="kingfisher" and wild.sighting.get("action")=="perch","Telescope")
    var lifted := false
    var returned := false
    var seen := {}
    for i in 180:
        w.advance(.1)
        wild.update(view,.1)
        seen[bird.action] = true
        if bird.action=="plunge": check(bird.usable(r,bird.station),"Dive into wet margin")
        if bird.ring_time<.1:
            check(bird.pos.y<w.level and w.level-bird.pos.y<r.depth(bird.flat()),"Entry above bed")
            lifted = true
        if lifted and bird.action=="perch":
            check(bird.pos.distance_to(branch)<.001,"Return to same twig")
            returned = true
            break
    check(seen.has("watch") and seen.has("plunge") and returned,"Watch, plunge, recover")
    # A single extended simulation, independent of the camera and mixer.
    var changed := false
    for i in 4500:
        bird.tick(r,.1)
        check(bird.pos.is_finite() and bird.data.verbs.has(bird.action),"Live action")
        if bird.action=="hover": seen.hover = true
        if bird.action=="perch" and bird.pos!=branch: changed = true
        if changed and seen.has("hover"): break
    check(changed and seen.has("hover"),"Change fishing station and hover")
    bird.reset()
    bird.visit(r)
    r.centre = bird.flat()+Vector2(-7,0)
    bird.tick(r,.1)
    check(bird.action=="fly" and bird.pipe.is_finite(),"Proximity flight and whistle cue")
    sound.listener = r.centre
    sound.right = Vector2.RIGHT
    sound.flight_calls(wild)
    check(sound.whistle.playing and sound.panners[sound.whistle.bus].pan>.5 and bird.pipe==Vector2.INF,"Directional one-shot")
    sound.reset()
    r.centre = origin
    var real_level: float = w.level
    var count := 0
    for b in wild.fishers:
        for i in b.stations.size():
            var wet := false
            for step in range(-25,28):
                w.level = step*.1
                if b.usable(r,i): wet = true
            check(wet,"Inaccessible perch "+b.beat+" "+str(i))
            count += 1
    w.level = real_level
    bird.reset()
    bird.visit(r)
    w.level -= .16
    check(not bird.usable(r,0) and bird.usable(r,1),"First fishing place dries")
    bird.tick(r,.1)
    check(bird.station==1 and bird.action=="fly","Move with the ebb")
    for j in 30: bird.tick(r,.1)
    check(bird.post==bird.stations[1].tip,"Land on second branch")
    w.level = real_level
    print("Fishing places with usable tide windows ",count)
    trial.set_scenario_time(day+8*3600)
    wild.update(view,0.)
    check(not bird.active,"Dry margin")
    trial.set_scenario_time(day+43200)
    wild.update(view,0.)
    check(bird.active and bird.pos==branch,"Reproducible return")
    trial.set_scenario_time(day+23*3600)
    wild.update(view,0.)
    check(not bird.active,"No night fishing")
    trial.free()
    await create_timer(.3).timeout
    print("Kingfisher failures ",errors)
    quit(errors)
