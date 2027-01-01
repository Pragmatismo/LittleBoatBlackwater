extends SceneTree
const A = preload("res://almanac/sky.gd")
const Clock = preload("res://almanac/clock.gd")
var errors := 0
var trial

func check(ok: bool,what: String):
    if not ok:
        push_error(what)
        errors += 1

func press(keycode):
    var event := InputEventKey.new()
    event.keycode = keycode
    event.pressed = true
    trial._unhandled_input(event)

func _initialize():
    run.call_deferred()

func run():
    var spring := A.stamp(2026,3,29)+3600
    var autumn := A.stamp(2026,10,25)+3600
    check(A.civil(spring-1).hour==0 and A.civil(spring).hour==2,"Spring gap")
    check(A.civil(A.from_wall(spring+120)).hour==2,"Edit missing hour")
    check(A.from_wall(autumn)==autumn-3600 and A.from_wall(autumn,true)==autumn,"Autumn fold")
    check(A.civil(autumn-1).zone=="BST" and A.civil(autumn).zone=="GMT","Autumn zone")
    var c := Clock.new()
    c.set_date(A.stamp(2024,2,28)+86399)
    c.advance(1.)
    check(c.date.day==29 and c.date.month==2,"Leap day")
    c.set_date(A.stamp(2026,12,31)+86399)
    c.advance(1.)
    check(c.date.year==2027 and c.date.day==1,"New year")
    var chart := preload("res://book/daylight.gd").new()
    chart.build(2024)
    check(chart.days.size()==366,"Leap year graph")
    for day in chart.days:
        for i in 7: check(day[i]<=day[i+1],"Ordered twilight boundaries")
    var june := A.stamp(2026,6,21)
    var winter := A.stamp(2026,12,21)
    var summer := A.boundaries(june)
    var dec := A.boundaries(winter)
    # Independently tabulated Maldon times. Allow two minutes for
    # differences in site, numerical method and horizon convention.
    check(absf(summer[3]-278.)<2. and absf(summer[4]-1279.)<2.,"June rise and set")
    check(absf(summer[1]-154.)<2. and absf(summer[6]-1404.)<2.,"June nautical twilight")
    check(summer[0]==0. and summer[7]>=1440.,"No midsummer astronomical night")
    check(dec[3]>480. and dec[4]<952.,"December light")
    check(absf(A.moon(A.stamp(2026,12,24)+5280)-.5)<.01,"Full Moon")
    check(A.sun(june+3600*12).power>A.sun(winter+3600*12).power,"Seasonal solar")
    check(A.lat_lon(Vector2(9688,7040)).distance_to(Vector2(51.682989,.800391))<.0002,"Grid conversion")
    var dawn := A.sun(june+(summer[3]-60.)*60.)
    check(absf(dawn.altitude+.833)<.01 and absf(dawn.azimuth-49.)<1.,"Sunrise geometry")
    c.replay_gauge()
    var turns := c.turns(c.date.midnight)
    check(turns.size()==4 and turns[0].high and turns[0].utc==c.start+1800,"Flat crest")
    check(c.state_at(c.start-1,A.MALDON).level==null and c.utc==c.start,"Pure query outside coverage")
    for speed in [1,4,12]:
        c.restore(c.start+86399,c.start,0.)
        for frame in int(60/speed):
            for sub in speed: c.advance(1./60.)
        check(c.date.day==12 and absf(c.sample(c.utc)-1.515)<.0001,"Recorded midnight at %dx"%speed)
    c.advance(14.*86400.)
    check(c.ended and c.utc==c.start+c.SPAN,"Stop at end of record")
    trial = load("res://trial.tscn").instantiate()
    root.add_child(trial)
    trial.set_process(false)
    trial.set_physics_process(false)
    var query = trial.water.state_at(trial.water.clock.utc,trial.craft.position)
    check(query.current.is_equal_approx(trial.craft.current),"Query and live current")
    check(query.moon.direction.is_normalized() and query.wind==trial.craft.air and query.cloud==query.weather.cloud and query.weather.pressure>900.,"Sky, wind and atmosphere")
    var crew = trial.view.aboard
    c = trial.water.clock
    crew.change(crew.WALK)
    crew.feet = Vector2(0,.18)
    var direction = crew.eye().direction_to(Vector3(.60,.655,.206))
    crew.yaw = atan2(-direction.x,-direction.z)
    crew.pitch = asin(direction.y)
    press(KEY_E)
    check(trial.pad.reading,"Physical calendar from aisle")
    press(KEY_F2)
    var menu = trial.options
    var start := c.utc
    trial._physics_process(.5)
    check(menu.visible and c.utc==start and c.fraction==0.,"Developer pause")
    press(KEY_ESCAPE)
    var anchor := c.replay_start
    trial.water.advance(86417.)
    press(KEY_F2)
    press(KEY_ENTER)
    check(c.utc==start+86417 and c.replay_start==anchor,"Unedited date keeps replay and seconds")
    press(KEY_F2)
    menu.perform(12)
    press(KEY_ENTER)
    check(c.date.hour==23 and c.date.minute==55 and trial.craft.solar==0.,"Jump refreshes watts")
    check(trial.pad.leaf.printed==c.date.midnight,"Open calendar updates")
    press(KEY_E)
    press(KEY_Q)
    menu.save_path = "user://clock-test-%d.cfg"%Time.get_ticks_usec()
    trial.craft.wh = 1000.
    menu.save_slot()
    press(KEY_F)
    var after: float = trial.craft.wh
    check(c.date.day==12 and c.date.minute==25 and absf(after-1451.98)<.01,"Wait across midnight")
    trial._process(0.)
    check(trial.pad.leaf.printed==c.date.midnight,"Leaf changes on wait")
    menu.restore_slot()
    check(c.date.day==11 and trial.craft.wh==1000.,"Restore date and energy")
    DirAccess.remove_absolute(ProjectSettings.globalize_path(menu.save_path))
    for i in 1800:
        trial.water.advance(1.)
        trial.craft.tick(1.,0.,0.,trial.water)
    check(absf(trial.craft.wh-after)<.01 and c.date.minute==25,"Continuous vs wait")
    trial.set_scenario_time(c.start+8*3600+1800)
    check(trial.craft.solar>0.,"December sunrise charging")
    trial.companion.open_book()
    press(KEY_D)
    check(trial.companion.spread==trial.companion.almanac_page(),"Daylight shortcut")
    trial.free()
    # As in the book test, let looping audio retire before engine shutdown.
    await create_timer(.2).timeout
    print("Almanac failures ",errors)
    quit(errors)
