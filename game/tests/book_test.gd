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
    key(KEY_HOME)
    key(KEY_RIGHT)
    check(reader.spread==1,"Equipment")
    key(KEY_C)
    key(KEY_RIGHT)
    check(reader.spread==reader.FIRST_BIRD,"From calendar to knot")
    for i in reader.book.birds.size():
        reader.go(reader.FIRST_BIRD+i)
        check(reader.plate!=null,reader.book.birds[i].id)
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
    print("Book failures ",failures)
    quit(failures)
