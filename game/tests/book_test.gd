extends SceneTree

var trial
var failures := 0

func _initialize():
    run.call_deferred()

func key(code):
    var event := InputEventKey.new()
    event.pressed = true
    event.keycode = code
    trial._unhandled_input(event)

func check(ok, reason):
    if not ok:
        push_error(reason)
        failures += 1

func run():
    trial = load("res://trial.tscn").instantiate()
    root.add_child(trial)
    trial.set_process(false)
    trial.set_physics_process(false)
    var crew = trial.view.aboard
    var reader = trial.companion
    var previous = reader.spread
    var wildlife = trial.view.wildlife
    crew.change(crew.WALK)
    crew.topside = true
    crew.feet = Vector2(0,-.6)
    crew.power = 10.
    crew.binoculars = true
    trial._process(0.)
    var egret
    for b in wildlife.reach.birds:
        if b.key=="egret" and b.flat().distance_to(trial.craft.position)<60.:
            egret = b
            break
    check(egret!=null,"Hythe egret")
    if egret:
        var direction = crew.eye().direction_to(trial.view.boat.to_local(egret.pos))
        crew.yaw = atan2(-direction.x,-direction.z)
        crew.pitch = asin(direction.y)
        trial._process(0.)
        check(wildlife.sighting.get("species")=="egret","In glass")
        check(wildlife.sighting.get("action")==egret.action,"Exact live action")
        crew.binoculars = false
        trial._process(0.)
        check(wildlife.sighting.is_empty() and wildlife.last_seen=="egret","Keep last ID only")
    crew.change(crew.OUTSIDE)
    key(KEY_TAB)
    key(KEY_SPACE)
    trial.craft.lever = .6
    key(KEY_E)
    crew.yaw = 0.
    for i in 60:
        crew.walk(Vector2.UP,.04)
        if crew.feet.y<-.23: break
    var d: Vector3 = crew.eye().direction_to(Vector3(.594,.60,-.25))
    crew.yaw = atan2(-d.x,-d.z)
    crew.pitch = asin(d.y)
    check(reader.in_view(crew),"Reach book from aisle")
    crew.binoculars = true
    check(not reader.in_view(crew),"Put down binoculars first")
    crew.binoculars = false
    key(KEY_E)
    check(reader.visible and not trial.hud.visible,"Read at sideboard")
    var start = trial.water.minutes
    trial._physics_process(.05)
    check(trial.water.minutes!=start and trial.craft.lever>0.,"Cruise with book open")
    key(KEY_G)
    check(reader.studying and reader.book.birds[reader.spread-reader.FIRST_BIRD].id=="egret","Last sighting in book")
    key(KEY_HOME)
    key(KEY_RIGHT)
    check(reader.spread==1,"Equipment")
    key(KEY_C)
    key(KEY_RIGHT)
    check(reader.spread==reader.FIRST_BIRD,"From calendar to knot")
    for i in reader.book.birds.size():
        reader.go(reader.FIRST_BIRD+i)
        check(reader.plate!=null,reader.book.birds[i].id)
        var row = reader.book.birds[i]
        key(KEY_B)
        check(reader.studying==wildlife.reach.species.has(row.id),"Only simulated birds have studies")
        if reader.studying:
            check(reader.plate!=null,"Model plate")
            var data = wildlife.reach.species[row.id]
            check(reader.studies.size()==data.forms.size(),"All forms for "+row.id)
            for form in data.forms:
                check(reader.studies[form].get_width()>0 and wildlife.models.has(form),form)
            check(int(data.page)==reader.spread*2+1,"Matching page")
            for caption in data.verbs.values():
                check(row.observations.has(caption.left(1).to_upper()+caption.substr(1)),"Missing note "+caption)
            key(KEY_B)
            check(not reader.studying,"Return to photograph")
    key(KEY_M)
    check(not trial.hud.large_chart,"Reader owns input")
    key(KEY_X)
    check(trial.craft.lever==0.,"Stop propulsion")
    key(KEY_ESCAPE)
    check(not trial.paused and not reader.visible,"Close without pausing")
    key(KEY_E)
    check(reader.visible and reader.spread==reader.FIRST_BIRD+reader.book.birds.size()-1,"Bookmark")
    reader.go(previous)
    key(KEY_Q)
    check(crew.driving() and not reader.visible and trial.hud.visible,"Back at helm")
    trial.free()
    # Give the audio thread time to retire the looping playback handles.
    await create_timer(.18).timeout
    print("Book failures ",failures)
    quit(failures)
