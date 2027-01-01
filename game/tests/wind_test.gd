extends SceneTree

const Drive = preload("res://drive.gd")
const Wind = preload("res://wind.gd")
const SITE = Wind.SkyTime.MALDON
var errors := 0
var trial

class Basin:
    var clock := {"sun":{"power":0.}}
    var limits := Rect2(-500,-500,1000,1000)
    var regional := false
    var maldon := false
    var stream := Vector2.ZERO
    var breeze := Vector2.ZERO
    var water_depth := 3.
    func panel_fraction(_p): return 0.
    func air(_p): return breeze
    func flow(_p): return stream
    func depth(_p): return water_depth
    func bottom(p): return 4. if p.x < -20. else -2.

func check(ok: bool,reason: String):
    if not ok:
        push_error(reason)
        errors+=1

func sail(w,seconds: int,heading:=0.,power:=0.):
    var b := Drive.new()
    b.position=Vector2.ZERO
    b.angle=heading
    b.lever=power
    b.moored=false
    for i in 60*seconds: b.tick(1./60.,0.,0.,w)
    return b

func tank():
    var w := Basin.new()
    for i in range(0,360,15):
        var axis := Wind.towards(i,SITE)
        check(Wind.bearing(-axis,SITE)==i,"True bearing round trip")
    var sw := Wind.towards(45.,SITE)
    check(sw.x<-.65 and sw.y>.65 and Wind.bearing(sw,SITE)==225,"NE on the grid")
    check(sail(w,10).velocity==Vector2.ZERO,"Still air and water")
    w.breeze=sw*5.
    var b = sail(w,30)
    print("NE 5 m/s, east-facing boat after 30 s ",b.position," yaw ° ",rad_to_deg(b.angle))
    check(b.position.x<0. and b.position.y>0. and b.angle>0.,"NE drift and yaw")
    w.breeze=Vector2.DOWN*6.
    var starboard = sail(w,12,0.,.6)
    w.breeze*=-1.
    var port = sail(w,12,0.,.6)
    check(starboard.leeway()>0. and port.leeway()<0. and absf(starboard.angle+port.angle)<.0001,"Beam wind symmetry")
    w.breeze=Vector2.RIGHT*6.
    var following = sail(w,20,0.,.6)
    w.breeze*=-1.
    var head = sail(w,20,0.,.6)
    check(head.velocity.x<following.velocity.x and is_zero_approx(head.yaw),"End-on drag")
    w.breeze=Vector2.ZERO
    w.stream=Vector2.DOWN*.6
    var cross = sail(w,30,0.,.7)
    check(cross.apparent.is_equal_approx(-cross.velocity),"Still air on moving boat")
    check(absf(cross.leeway())<1. and rad_to_deg(cross.bow().angle_to(cross.velocity))>10.,"Leeway is not course over ground")
    w.breeze=Vector2.RIGHT*11.
    var lee := Wind.exposure(w,Vector2.ZERO,Vector2.RIGHT,0.)
    check(lee>.73 and lee<.76 and Wind.exposure(w,Vector2.ZERO,Vector2.LEFT,0.)==1.,"Lee under bank")
    check(Wind.exposure(w,Vector2.ZERO,Vector2.RIGHT,2.)>lee,"Less shelter on a higher tide")
    var held := Drive.new()
    held.tick(.1,0.,0.,w)
    check(held.position==held.HOME and held.yaw==0. and held.apparent==w.breeze,"Moored wind")
    held.moored=false
    w.water_depth=.2
    held.tick(.1,0.,0.,w)
    check(held.grounded and held.position==held.HOME and held.velocity==Vector2.ZERO,"Grounded wind")

func press(code):
    var event:=InputEventKey.new()
    event.keycode=code
    event.pressed=true
    trial._unhandled_input(event)

func _initialize():
    run.call_deferred()

func run():
    tank()
    trial=load("res://trial.tscn").instantiate()
    root.add_child(trial)
    trial.set_process(false)
    trial.set_physics_process(false)
    var w = trial.water
    var c = w.clock
    var p: Vector2 = trial.craft.position
    var now: int = c.utc
    var air: Vector2 = w.air(p)
    check(w.state_at(now,p).wind==air and w.state_at(now+80,p).wind!=air and now==c.utc,"Repeatable moving gust")
    check(air.distance_to(w.air(p+Vector2.RIGHT))<.5,"Nearby stations agree")
    press(KEY_F2)
    var panel = trial.options
    await process_frame
    await process_frame
    check(panel.buttons.size()>=25,"F2 wind controls")
    panel.perform(23)
    panel.perform(25)
    panel.perform(26)
    press(KEY_ESCAPE)
    check(w.air(p)==air,"Cancelled wind")
    press(KEY_F2)
    panel.perform(26)
    for i in 6: panel.perform(25)
    press(KEY_ENTER)
    check(c.utc==now and not w.wind.variable and is_equal_approx(w.wind.speed*Wind.KNOTS,12.),"Apply wind alone")
    panel.edit()
    panel.perform(23)
    panel.perform(17)
    check(w.wind.sea_edits.size()==1,"Second manual setting retains previous wind")
    panel.save_path="user://wind-check-%d.cfg"%Time.get_ticks_usec()
    panel.save_slot()
    w.wind.configure(180.,0.,true)
    panel.restore_slot()
    DirAccess.remove_absolute(ProjectSettings.globalize_path(panel.save_path))
    check(is_equal_approx(w.wind.speed*Wind.KNOTS,12.) and w.wind.from_deg==60. and not w.wind.variable,"Wind restored")
    check(w.wind.sea_edits.size()==1 and w.wind.sea_edits[0][2]==45.,"Wind history restored")
    w.wind.configure(45.,12./Wind.KNOTS,false)
    trial.sync_weather()
    press(KEY_TAB)
    press(KEY_I)
    check(trial.hud.wind_visible,"Helm wind instruments")
    trial.craft.velocity=Vector2.RIGHT*2.
    trial._process(.1)
    var rig = trial.view.signals
    check(rig.spinners.size()==3 and rig.signals_on_water.size()==16,"Three jetties, four barge flags, club and dinghies, one ribbon")
    check(rig.ribbon.global_position.distance_to(trial.view.boat.to_global(rig.TIE))<.002,"Ribbon attached")
    check(trial.view.camera.is_position_in_frustum(rig.ribbon.global_position),"Ribbon in view from wheel")
    var cloth = rig.signals_on_water[0]
    var cup_pos: Vector3 = rig.spinners[0].node.global_position
    # Aft post is behind the helm. The forward sock is in view.
    check(trial.view.camera.is_position_behind(cup_pos) and trial.view.camera.is_position_in_frustum(cloth.part.global_position),"Jetty layout at the Hythe")
    var spinner = rig.spinners[0]
    check(spinner.rate>0. and cloth.part.get_aabb().size.x>1.7,"Sock extends and cups turn")
    for item in rig.signals_on_water:
        if not item.part.visible: continue
        var axis: Vector3 = item.part.global_basis.x
        var q := Vector2(item.part.global_position.x,item.part.global_position.z)
        var expected: Vector2 = trial.craft.apparent if item.part==rig.ribbon else w.air(q)
        check(Vector2(axis.x,axis.z).dot(expected.normalized())>.999,"Signal direction")
    var afloat = rig.signals_on_water[3].part
    var club = rig.signals_on_water[7].part
    check(afloat.get_parent()==trial.view.tide and club.get_parent()==trial.view,"Only afloat flags rise with tide")
    var initial: float = spinner.node.rotation.y
    trial.paused=true
    trial._process(.2)
    check(spinner.node.rotation.y==initial,"Pause rotors")
    trial.paused=false
    w.wind.configure(0.,0.,false)
    trial.craft.air=Vector2.ZERO
    trial._process(.5)
    check(cloth.part.get_aabb().size.y>1.55 and rig.ribbon.global_basis.x.x<-.999,"Limp sock but streaming ribbon")
    check(trial.wind_sound.stream.get_length()>7. and is_finite(trial.wind_sound.volume_db),"Wind sound")
    trial.hud.queue_redraw()
    await process_frame
    await process_frame
    trial.companion.open_book()
    press(KEY_I)
    await process_frame
    await process_frame
    check(trial.companion.spread==trial.companion.last_page()-1,"Wind spread")
    print("Wind failures ",errors)
    trial.free()
    await create_timer(.2).timeout
    quit(errors)
