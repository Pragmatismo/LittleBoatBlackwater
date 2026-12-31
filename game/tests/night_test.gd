extends SceneTree
const A = preload("res://almanac/sky.gd")
const Planets = preload("res://almanac/night/planets.gd")
var errors := 0
var worst := [0.,0.,0.]
var low := 0.

func check(ok: bool,note: String):
    if not ok:
        push_error(note)
        errors += 1

func compare(group: int,dir: Vector3,angles: Array,label: String):
    var az := deg_to_rad(angles[0]-(A.MALDON.y+2.)*sin(deg_to_rad(A.MALDON.x)))
    var h := deg_to_rad(angles[1])
    var expected := Vector3(sin(az)*cos(h),sin(h),-cos(az)*cos(h))
    var error := rad_to_deg(dir.angle_to(expected))
    worst[group] = maxf(worst[group],error)
    if absf(angles[1])<10.: low = maxf(low,error)
    check(error<.1,"%s error %.4f°"%[label,error])

func _initialize():
    var orbits := Planets.new()
    var stars := {}
    for row in JSON.parse_string(FileAccess.get_file_as_string("res://almanac/night/stars.json")):
        stars[str(int(row[0]))] = A.sphere(deg_to_rad(row[1]),deg_to_rad(row[2]))
    var samples = JSON.parse_string(FileAccess.get_file_as_string("res://almanac/night/check.json"))
    for pair in samples:
        var utc := Time.get_unix_time_from_datetime_string(pair[0])
        var frame := A.horizon(utc,A.MALDON)*A.precession(utc)
        var moon := A.lunar(utc)
        compare(0,moon.direction,pair[1].Moon,pair[0]+" Moon")
        for obj in orbits.positions(utc,A.MALDON):
            compare(1,obj.direction,pair[1][obj.name],pair[0]+" "+obj.name)
        for id in pair[1]:
            if id.is_valid_int(): compare(2,frame*stars[id],pair[1][id],pair[0]+" "+id)
    print("Worst Moon, planet, star separation in degrees ",worst," within 10 degrees of horizon ",low)
    integration.call_deferred(stars)

func integration(stars: Dictionary):
    var trial = load("res://trial.tscn").instantiate()
    root.add_child(trial)
    trial.set_physics_process(false)
    trial.set_process(false)
    var view = trial.view
    var watch = view.watch
    var menu = trial.options
    var reader = trial.companion
    check(watch.stars.size()==5044 and watch.planets.size()==7,"Sky catalogue")
    check(not watch.visible and watch.strength==0.,"Daylight")
    menu.perform(18)
    menu.perform(17)
    check(watch.visible and watch.moon.direction.y<0 and watch.strength==0.,"November watch")
    for id in ["11767","53910","54061","26311","25930","26727"]:
        var target: Vector3 = watch.frame*stars[id]
        var name: String = watch.identify(target,8.)
        var expected := "North Star" if id=="11767" else ("Plough" if id in ["53910","54061"] else "Belt")
        check(name.contains(expected),id+" telescope label "+name)
    check(watch.identify(Vector3.DOWN,10.)=="","Below deck")
    var line: Vector3 = stars["53910"].cross(stars["54061"]).normalized()
    check(absf(line.dot(stars["11767"]))<.05,"Pointer line passes near Polaris")
    var hythe: float = watch.limit(Vector3.UP,1.)
    trial.craft.position = Vector2(7600,3228)
    trial.water.clock.site = A.lat_lon(trial.craft.position)
    watch.update_sky(view)
    check(watch.limit(Vector3.UP,1.)>hythe,"Fainter stars off Osea")
    menu.perform(19)
    menu.perform(17)
    check(watch.strength>.44 and watch.moon.lit>.99,"Moon over river")
    check(watch.identify(watch.moon.direction,8.).begins_with("Moon"),"Moon in glass")
    check(view.sky_paint.get_shader_parameter("moon_dir")==view.surface.get_shader_parameter("moon_dir"),"Reflection direction")
    check(view.surface.get_shader_parameter("moon_power")>0.,"Lit water")
    check((-view.sun_light.basis.z).dot(watch.moon.direction)<-.9999,"Moonlight direction")
    var energy: float = view.air.ambient_light_energy
    menu.perform(20)
    menu.perform(17)
    check(view.air.ambient_light_energy<energy and not view.sun_light.visible,"Dark skies")
    for body in watch.planets:
        if body.name=="Jupiter": check(watch.identify(body.direction,6.).begins_with("Jupiter"),"Jupiter in glass")
    reader.open_book()
    var key := InputEventKey.new()
    key.keycode = KEY_N
    key.pressed = true
    reader.handle(key)
    await process_frame
    await process_frame
    check(reader.spread==reader.almanac_page()+1 and reader.watch_pages.charts.size()==2,"Finder charts")
    key.keycode = KEY_RIGHT
    reader.handle(key)
    await process_frame
    await process_frame
    check(reader.spread==reader.moon_page() and reader.watch_pages.rows.size()==8,"Planet table")
    var events: Dictionary = reader.watch_pages.crossings
    for name in ["rise","set"]:
        check(events.has(name),"Geometric crossing "+name)
        if events.has(name):
            var sign_y := 1. if name=="rise" else -1.
            check(A.lunar(events[name]-60).altitude*sign_y<0. and A.lunar(events[name]+60).altitude*sign_y>0.,"Crossing "+name)
    trial.free()
    await create_timer(.2).timeout
    print("Night failures ",errors)
    quit(errors)
