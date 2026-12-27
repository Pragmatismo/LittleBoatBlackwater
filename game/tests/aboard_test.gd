## Exercise the real input, hull-relative camera and furniture in a moving scene.
extends SceneTree
var failures := 0
var trial
var crew

func check(ok: bool,reason: String):
    if not ok:
        push_error(reason)
        failures += 1

func key(code: Key):
    var e := InputEventKey.new()
    e.keycode = code
    e.pressed = true
    trial._unhandled_input(e)

# Go through GUI picking so a full-screen HUD swallowing motion fails here.
func mouse_look():
    var motion := InputEventMouseMotion.new()
    motion.position = root.get_visible_rect().size*.5
    motion.relative = Vector2(64,-32)
    var yaw: float = crew.yaw
    var pitch: float = crew.pitch
    root.push_input(motion,true)
    check(crew.yaw<yaw and crew.pitch>pitch,"Mouse look blocked in mode %d"%crew.mode)
    motion = motion.duplicate()
    motion.relative *= -1
    root.push_input(motion,true)

func aim(at: Vector3):
    var dir: Vector3 = crew.eye().direction_to(at)
    crew.yaw = atan2(-dir.x,-dir.z)
    crew.pitch = asin(dir.y)

func _initialize():
    run.call_deferred()

func run():
    trial = load("res://trial.tscn").instantiate()
    root.add_child(trial)
    trial.set_process(false)
    trial.set_physics_process(false)
    var view = trial.view
    var boat = view.boat
    crew = view.aboard
    key(KEY_L)
    view.refresh(0.,0.)
    check(not boat.canopy.visible and not crew.driving(),"Plan should expose the bunks")
    key(KEY_TAB)
    mouse_look()
    key(KEY_SPACE)
    trial.craft.lever = .63
    for i in 220: trial._physics_process(1./60.)
    view.refresh(.1,.1)
    check(crew.driving() and crew.first_person() and boat.canopy.visible,"Enter helm")
    var origin: Vector2 = trial.craft.position
    key(KEY_E)
    mouse_look()
    trial.time_scale = 4
    var press := InputEventKey.new()
    press.keycode = KEY_W
    press.pressed = true
    Input.parse_input_event(press)
    Input.flush_buffered_events()
    for i in 90: trial._physics_process(1./60.)
    press = press.duplicate()
    press.pressed = false
    Input.parse_input_event(press)
    Input.flush_buffered_events()
    view.refresh(.1,.1)
    check(crew.feet.y<-.25 and crew.feet.y>-.6,"Walk to cabin at normal speed in 4x time")
    check(is_equal_approx(trial.craft.lever,.63) and trial.craft.position.distance_to(origin)>2.,"Retain power under way")
    check((boat.global_transform*crew.eye()).distance_to(view.camera.global_position)<.002,"Camera detached from hull")
    for name in ["Cupboard0","Cupboard1","Sofa","Lounger","Bench","Helm"]:
        if name in ["Bench","Lounger","Helm"]: crew.feet = Vector2(0,1.89)
        aim(crew.TARGETS[name][0])
        check(crew.focus()==name,"Unreachable "+name)
        if name in boat.lids:
            var original: Transform3D = boat.lids[name].transform
            var action := KEY_E if name.begins_with("Cupboard") else KEY_F
            key(action)
            view.refresh(.5,.5)
            check(not boat.lids[name].transform.is_equal_approx(original),"Open "+name)
            key(action)
            view.refresh(.5,.5)
            check(boat.lids[name].transform.is_equal_approx(original),"Close "+name)
        if name in crew.SEATS:
            key(KEY_E)
            check(crew.seat==name,"Sit on "+name)
            mouse_look()
            key(KEY_E)
            check(crew.mode==crew.WALK,"Stand from "+name)
    for dir in [Vector2.UP,Vector2.LEFT,Vector2.DOWN,Vector2.RIGHT]:
        for i in 120: crew.walk(dir,.05)
        check(crew.inside(crew.feet),"Left the boat")
    var mouse := InputEventMouseButton.new()
    mouse.button_index = MOUSE_BUTTON_RIGHT
    mouse.pressed = true
    mouse.position = root.get_visible_rect().size*.5
    root.push_input(mouse,true)
    view.refresh(.01,.01)
    check(view.camera.fov<25.,"Binocular zoom")
    key(KEY_M)
    check(not crew.binoculars,"Chart should release binoculars")
    key(KEY_M)
    key(KEY_X)
    check(trial.craft.lever==0.,"Cut power from cabin")
    key(KEY_Q)
    check(crew.driving() and crew.first_person(),"Return to helm")
    key(KEY_TAB)
    view.refresh(0.,0.)
    check(is_equal_approx(view.camera.fov,53.) and not crew.first_person(),"Restore outside camera")
    print("Aboard failures ",failures)
    quit(failures)
