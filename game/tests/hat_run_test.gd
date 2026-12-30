## Exercise the wedding errand via the same key events as the player.
extends SceneTree

var failures := 0
var trial
var crew
var job

func _initialize():
    run.call_deferred()

func check(ok: bool,reason: String):
    if not ok:
        failures += 1
        push_error(reason)

func key(code: Key):
    var event := InputEventKey.new()
    event.keycode = code
    event.pressed = true
    trial._unhandled_input(event)

func aim(at: Vector3):
    var d: Vector3 = crew.eye().direction_to(at)
    crew.yaw = atan2(-d.x,-d.z)
    crew.pitch = asin(d.y)

func walk(stick: Vector2,n: int):
    crew.yaw = 0.
    for i in n: crew.walk(stick,.04)
    trial._process(.5)

func test_pass(i: int):
    walk(Vector2.UP,15)
    key(KEY_SPACE)
    walk(Vector2.ZERO,30)
    walk(Vector2.UP,100)
    check(crew.topside and crew.feet.y< -3.3,"Reach the bow")
    # Intercept from either side. Start well out of reach, then coast past.
    var point: Vector2 = job.position(i)
    var b = trial.craft
    b.angle = .75+i*PI
    b.moored = false
    b.position = point-b.bow()*9.+b.bow().orthogonal()*(1.4 if i else -1.4)
    b.velocity = b.bow()*1.22
    b.lever = .14
    trial._process(.01)
    aim(trial.view.boat.to_local(Vector3(point.x,trial.water.level,point.y)))
    key(KEY_E)
    check(job.carrying==-1,"Cannot grab a distant hat")
    var caught := false
    for frame in 72:
        for step in 5: trial._physics_process(1./60.)
        trial._process(5./60.)
        point = job.position(i)
        aim(trial.view.boat.to_local(Vector3(point.x,trial.water.level+.08,point.y)))
        if job.target(trial.view,trial.water)==i:
            crew.binoculars = true
            key(KEY_E)
            check(job.carrying==-1,"Cannot hook through binoculars")
            crew.binoculars = false
            crew.yaw += PI
            key(KEY_E)
            check(job.carrying==-1,"Cannot hook facing backwards")
            crew.yaw -= PI
            key(KEY_E)
            caught = job.carrying==i
            break
    check(caught and job.hook and not job.stowed[i],"Hand carry hat %d"%i)
    key(KEY_X)
    key(KEY_E)
    check(job.carrying==i,"Only the locker can receive a hat")
    walk(Vector2.DOWN,100)
    key(KEY_SPACE)
    walk(Vector2.ZERO,30)
    walk(Vector2.DOWN,19)
    aim(crew.TARGETS.Bench[1])
    key(KEY_F)
    trial._process(.5)
    key(KEY_E)
    check(job.carrying==-1 and job.stowed[i] and job.hook,"Stow hat, keep hook")
    check(not job.finish,"Don't finish with hook out")

func run():
    trial = load("res://trial.tscn").instantiate()
    root.add_child(trial)
    trial.set_process(false)
    trial.set_physics_process(false)
    crew = trial.view.aboard
    job = trial.errand
    key(KEY_TAB)
    key(KEY_E)
    walk(Vector2.UP,54)
    aim(job.PAPER)
    key(KEY_E)
    check(job.reading and job.seen,"Read note")
    key(KEY_M)
    check(not job.reading and trial.hud.large_chart,"Compare to chart")
    key(KEY_M)
    aim(Vector3(.746,.89,-1.338))
    key(KEY_E)
    check(trial.hud.large_chart and trial.hud.map_zoom==2.,"Inspect digital plotter in cabin")
    key(KEY_E)
    check(not trial.hud.large_chart,"Leave plotter")
    walk(Vector2.DOWN,68)
    aim(crew.TARGETS.Bench[1])
    key(KEY_F)
    trial._process(.5)
    check(not job.hook and crew.opened.Bench,"Open bench before taking hook")
    key(KEY_E)
    key(KEY_F)
    check(job.hook and not crew.opened.Bench,"Take hook")
    key(KEY_Q)
    check(job.hook and crew.driving(),"Keep the hook while steering")
    key(KEY_E)
    walk(Vector2.DOWN,14)
    test_pass(0)
    key(KEY_F)
    test_pass(1)
    key(KEY_E)
    check(job.finish and job.count()==2 and not job.hook,"Return the hook to finish")
    key(KEY_F)
    key(KEY_R)
    check(job.count()==2 and job.finish,"Recovery must preserve progress")
    key(KEY_1)
    check(not trial.kit,"No Blackwater mission props in the Fleet")
    key(KEY_3)
    check(trial.kit and job.finish,"Keep completion after switching trials")
    crew = trial.view.aboard
    key(KEY_TAB)
    key(KEY_E)
    walk(Vector2.UP,54)
    aim(job.PAPER)
    key(KEY_E)
    key(KEY_ENTER)
    check(not job.finish and job.count()==0 and not job.hook and not job.reading,"Replay from note")
    var fresh = load("res://hat_run.gd").new()
    # Exercise the whole recording including the two low waters for which
    # even the deepest part of this search area has less than 80 cm.
    trial.water.clock.replay_gauge()
    trial.sync_date()
    for minute in 14*1440:
        trial.water.advance(60)
        for step in 10: fresh.tick(trial.water,.5,12)
        for i in 2:
            var p: Vector2 = fresh.position(i)
            var depth: float = trial.water.depth(p)
            var channel: float = trial.water.depth(job.CENTRES[i])
            check(p.distance_to(job.SIGHTINGS[i])<125,"Lost hat")
            check(depth>trial.craft.DRAUGHT and (depth>.8 or depth>=channel),"Stranded hat")
    print("Hat errand failures ",failures)
    quit(failures)
