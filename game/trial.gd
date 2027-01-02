extends Node3D
const Waterway = preload("res://waterway.gd")
const Drive = preload("res://drive.gd")
const View = preload("res://view/estuary.gd")
const HelmConsole = preload("res://view/console.gd")
@export var boat_visual: PackedScene = preload("res://view/launch.tscn")
const ROUTE = [Vector2(-176,2),Vector2(-55,-3),Vector2(71,-18),Vector2(210,-14),Vector2(316,0),Vector2(210,-14),Vector2(71,-18),Vector2(-55,-3),Vector2(-176,2),Drive.HOME]
var route := ROUTE
var water := Waterway.new(false,true)
var craft := Drive.new()
var view := View.new()
var wind_sound := preload("res://audio/soundscape.gd").new()
var sound_panel := preload("res://audio/panel.gd").new()
var hud := HelmConsole.new()
var binder := preload("res://binder/guide.gd").new()
var companion := preload("res://book/reader.gd").new()
var options := preload("res://almanac/options.gd").new()
var pad
var gate := 0
const TIME_SCALES := [1,4,12,24]
var time_scale := 1
var paused := false
var choosing := false
var selection := 0
var complete := false
var message := ""
var remaining := 0.0
var errand := preload("res://hat_run.gd").new()
var kit
var track := PackedVector2Array()

func _ready():
    add_child(wind_sound)
    if "--a1" in OS.get_cmdline_user_args(): craft.fit("solo",water)
    craft.berth(water)
    craft.pv.skipper=Drive.A1.Data.HELM
    craft.charge(0.,water)
    add_child(view)
    view.setup(water,craft,route,boat_visual)
    var layer := CanvasLayer.new()
    add_child(layer)
    hud.trial = self
    # The HUD only draws. Let pointer events reach the camera and chart.
    hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(hud)
    hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(companion)
    companion.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    binder.trial=self
    layer.add_child(binder)
    binder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    options.trial = self
    layer.add_child(options)
    options.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    sound_panel.sound=wind_sound
    layer.add_child(sound_panel)
    sound_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    setup_chart()

# Mission starts and the developer panel share one date setter.
func set_scenario_time(utc: int):
    water.clock.set_date(utc)
    sync_date()

# Weather-only edits keep the prop wash and the astronomical clock intact.
func sync_weather():
    water.advance(0.)
    craft.tick(0.,0.,0.,water)
    if pad: pad.sync()
    if companion.visible: companion.queue_redraw()
    wind_sound.thunder.reset()
    view.storm.reset(view)
    craft.air=water.air(craft.position)
    view.lit_at=-1
    view.refresh(0.,0.)
    hud.queue_redraw()

func reset_sound():
    wind_sound.reset()
    view.storm.reset(view)

func sync_date():
    craft.pv.reset_log()
    water.advance(0.)
    craft.tick(0.,0.,0.,water)
    view.wake.clear()
    view.spray.clear()
    reset_sound()
    view.lit_at = -1
    if companion.visible: companion.queue_redraw()
    if pad: pad.sync()
    view.refresh(0.,0.)
    hud.queue_redraw()

func visit(town: bool, berth: int = -1):
    hud.map_zoom=1.
    hud.preview_minutes=0
    if water.regional and berth>=0:
        water.margin.berth = berth
        recover()
        return
    if not water.regional and berth<0 and town==water.maldon: return
    reset_sound()
    var old := view
    Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    remove_child(old)
    old.queue_free()
    var clock := water.clock
    var wind := water.wind
    water = Waterway.new(town,berth>=0)
    if water.regional: water.margin.berth = berth
    water.clock = clock
    water.wind = wind
    water.advance(0)
    route = water.Town.ROUTE if town else ROUTE
    if craft.a1: craft.a1.move_skipper(Drive.A1.Data.HELM)
    craft.berth(water)
    craft.contact = ""
    craft.charge(0.,water)
    view = View.new()
    view.land_lock = old.land_lock
    view.grain = old.grain
    add_child(view)
    view.setup(water,craft,route,boat_visual)
    time_scale = 1
    gate = 0
    track.clear()
    complete = false
    remaining = 0.
    setup_chart()

func date_changed(_midnight):
    if companion.visible: companion.queue_redraw()

func skipper_position() -> Vector3:
    var crew = view.aboard
    if crew.mode==crew.WALK or crew.mode==crew.SEATED:
        return crew.eye()-Vector3.UP*(.61-.33*crew.duck)
    return Drive.A1.Data.HELM

func select_boat(key: String):
    if not Drive.A1.PRESETS.has(key): return
    reset_sound()
    var change_shell := (craft.a1==null)!=(key=="original")
    craft.pv.skipper=skipper_position()
    craft.fit(key,water,craft.pv.skipper)
    craft.charge(0.,water)
    if change_shell and view.aboard.available:
        # Retain the world, voyage, live mission, crew and instrument state.
        if kit:
            view.buoy_paints.erase(kit.wet)
            kit.queue_free()
        var old := view.boat
        view.boat=boat_visual.instantiate()
        view.boat.a1=craft.a1!=null
        view.add_child(view.boat)
        for id in old.lids:
            if id.begins_with("Bay"):
                view.boat.lids[id].position.x=old.lids[id].position.x
            else: view.boat.lids[id].transform=old.lids[id].transform
        view.signals.signals_on_water=view.signals.signals_on_water.filter(func(item): return item.part!=view.signals.ribbon)
        view.signals.bow(view.boat)
        view.squalls.windows=view.boat.get_node_or_null("CabinTop/Windows")
        view.spray.finish=view.boat.finish
        view.boat.finish.set_shader_parameter("film",view.spray.patches)
        view.boat.finish.set_shader_parameter("grain_map",view.grain)
        old.queue_free()
        setup_chart(true)
    view.refresh(0.,0.)
    if kit: kit.sync()
    say(Drive.A1.PRESETS[key]+"   ·   %.0f kg"%craft.mass)

func setup_chart(reuse:=false):
    companion.clock = water.clock
    companion.trial = self
    if not water.clock.day_changed.is_connected(date_changed): water.clock.day_changed.connect(date_changed)
    pad = null
    if view.aboard.available and view.boat.has_method("bake"):
        pad = preload("res://almanac/calendar.gd").new()
        pad.fit(view.boat,water.clock)
    if not reuse: hud.create_chart()
    errand.reading = false
    kit = null
    if water.regional and view.boat.has_method("bake") and view.aboard.available:
        kit = preload("res://view/salvage.gd").new()
        view.add_child(kit)
        kit.setup(view,errand)
    if view.aboard.available:
        view.boat.regional = water.regional
        view.boat.plotter.set_shader_parameter("chart",hud.chart)

func say(s: String):
    message = s
    remaining = 3.5

func nearby_berth() -> int:
    if craft.velocity.length()>=.65: return -1
    if water.regional:
        for i in water.Region.BERTHS.size():
            if craft.position.distance_to(water.Region.BERTHS[i])<10: return i
        return -1
    return 0 if craft.can_moor() else -1

func mooring():
    if craft.moored:
        craft.moored = false
        craft.pv.reset_log()
        if complete:
            gate = 0
            complete = false
            track.clear()
        say("Lines clear    /    Hold W to add power")
    elif nearby_berth()>=0:
        if water.regional: water.margin.berth=nearby_berth()
        craft.berth(water)
        if not water.regional and gate == route.size()-1:
            complete = true
    else:
        say("Come within 10 m of the berth below 1.25 kn")

func mouse_mode():
    var capture: bool = view.aboard.first_person() and not (choosing or options.visible or (pad and pad.reading) or paused or hud.large_chart or hud.help or errand.reading or binder.visible or companion.visible)
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE
    if not capture: view.aboard.binoculars = false

func _unhandled_input(e):
    var crew = view.aboard
    if e is InputEventKey and e.pressed:
        if sound_panel.handle(e): return
        if sound_panel.visible and e.keycode in [KEY_F2,KEY_F3,KEY_H,KEY_P,KEY_M,KEY_E]:
            sound_panel.close()
    if choosing:
        if e is InputEventKey and e.pressed and not e.echo:
            var keys := Drive.A1.PRESETS.keys()
            match e.keycode:
                KEY_UP,KEY_LEFT: selection=posmod(selection-1,keys.size())
                KEY_DOWN,KEY_RIGHT: selection=posmod(selection+1,keys.size())
                KEY_ENTER,KEY_KP_ENTER:
                    select_boat(keys[selection])
                    choosing=false
                KEY_ESCAPE,KEY_F3: choosing=false
            if not choosing: mouse_mode()
        return
    if options.visible:
        options.handle(e)
        return
    if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F2:
        options.edit()
        return
    if binder.visible:
        if binder.handle(e):
            binder.hide()
            hud.show()
            if e is InputEventKey and e.keycode==KEY_Q: crew.change(crew.HELM)
            mouse_mode()
        return
    if pad and pad.reading:
        if e is InputEventKey and e.pressed and not e.echo:
            if e.keycode==KEY_X: craft.lever = 0.
            if e.keycode in [KEY_E,KEY_Q,KEY_ESCAPE]:
                pad.reading = false
                if e.keycode==KEY_Q: crew.change(crew.HELM)
                mouse_mode()
        return
    if companion.visible:
        if e is InputEventKey and e.pressed and e.keycode==KEY_X: craft.lever = 0.
        if companion.handle(e):
            companion.close_book()
            hud.show()
            if e is InputEventKey and e.keycode==KEY_Q: crew.change(crew.HELM)
            mouse_mode()
        return
    if errand.reading:
        if e is InputEventKey and e.pressed and not e.echo:
            errand.reading = false
            mouse_mode()
            if e.keycode==KEY_ENTER and errand.finish:
                errand.replay()
                return
            if e.keycode in [KEY_E,KEY_ESCAPE]: return
        else: return
    if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F3:
        choosing=true
        selection=Drive.A1.PRESETS.keys().find(craft.profile)
        mouse_mode()
        return
    if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE,KEY_P,KEY_H,KEY_M]:
        match e.keycode:
            KEY_ESCAPE,KEY_P: paused = not paused
            KEY_H: hud.help = not hud.help
            KEY_M:
                hud.large_chart = not hud.large_chart
                hud.map_zoom = 1.
                hud.preview_minutes = 0
        mouse_mode()
        return
    if paused: return
    if hud.large_chart and crew.first_person() and e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_E:
        hud.large_chart = false
        mouse_mode()
        return
    if hud.large_chart and water.regional and e is InputEventKey and e.pressed and not e.echo:
        if hud.stream_key(e.keycode): return
        if e.keycode==KEY_G:
            hud.toggle_survey()
            return
    if hud.large_chart and water.regional and e is InputEventMouse:
        if e is InputEventMouseButton and e.pressed:
            if e.button_index==MOUSE_BUTTON_WHEEL_UP: hud.zoom_sheet(2.)
            if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: hud.zoom_sheet(.5)
        if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
            hud.pan_sheet(e.relative)
        return
    if crew.first_person() and e is InputEventMouse:
        if hud.help or hud.large_chart: return
        if e is InputEventMouseMotion: crew.turn(e.relative)
        if e is InputEventMouseButton:
            if e.button_index==MOUSE_BUTTON_RIGHT: crew.binoculars = e.pressed
            if crew.binoculars and e.pressed:
                if e.button_index==MOUSE_BUTTON_WHEEL_UP: crew.power = minf(10.,crew.power+1.)
                if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: crew.power = maxf(2.,crew.power-1.)
        return
    if e is InputEventMouseButton and e.pressed:
        if e.button_index==MOUSE_BUTTON_WHEEL_UP: view.zoom = maxf(10 if view.land_lock and not view.overhead else 6,view.zoom*.87)
        if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: view.zoom = minf(50,view.zoom/.87)
    if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
        view.orbit += e.relative.x*.006
        view.pitch = clampf(view.pitch+e.relative.y*.005,.08,1.35)
    if not e is InputEventKey or not e.pressed or e.echo: return
    if e.keycode in [KEY_TAB,KEY_L,KEY_C,KEY_V]:
        if crew.available:
            var next = crew.OUTSIDE
            if e.keycode==KEY_TAB and not crew.first_person(): next = crew.HELM
            if e.keycode==KEY_L and crew.mode!=crew.PLAN: next = crew.PLAN
            crew.change(next)
            if next!=crew.OUTSIDE: view.overhead = false
            hud.large_chart = false
            hud.help = false
            mouse_mode()
    if crew.first_person() and not (hud.help or hud.large_chart):
        match e.keycode:
            KEY_CTRL: crew.toggle_crouch()
            KEY_SPACE: crew.climb()
            KEY_E:
                if pad and pad.in_view(crew):
                    pad.reading = true
                    mouse_mode()
                elif binder.in_view(crew):
                    hud.hide()
                    binder.open()
                    mouse_mode()
                elif companion.in_view(crew):
                    hud.hide()
                    if view.wildlife: companion.last_seen = view.wildlife.last_seen
                    companion.open_book()
                    mouse_mode()
                elif kit and errand.plotter_in_view(crew):
                    hud.large_chart = true
                    hud.map_zoom = 2.
                    hud.preview_minutes = 0
                    var span: Vector2 = hud.OVERVIEW/hud.map_zoom
                    # Keep the whole western bend in frame near Hythe.
                    var centre := Vector2(maxf(3570.,craft.position.x),craft.position.y)
                    hud.map_start = (centre-span*.5).clamp(hud.TOP_LEFT,hud.TOP_LEFT+hud.OVERVIEW-span)
                    mouse_mode()
                elif kit and errand.use(view,water):
                    mouse_mode()
                else: crew.use()
            KEY_Q: crew.change(crew.HELM)
    if e.keycode==KEY_F and not crew.driving():
        if crew.mode==crew.WALK and not (hud.help or hud.large_chart or crew.binoculars):
            if kit and errand.locker_in_view(crew): crew.opened.Bench = false
            else: crew.use(true)
        return
    match e.keycode:
        KEY_I: hud.wind_visible = not hud.wind_visible
        KEY_B: view.land_lock = not view.land_lock
        KEY_V: view.overhead = not view.overhead
        KEY_C:
            view.pitch = .30
            view.orbit = 0
            view.zoom = 14
            view.overhead = false
        KEY_1: visit(false)
        KEY_2: visit(true)
        KEY_3, KEY_4, KEY_5: visit(false,e.keycode-KEY_3)
        KEY_SPACE:
            if crew.driving(): mooring()
        KEY_X: craft.lever = 0.0
        KEY_T: time_scale = TIME_SCALES[(TIME_SCALES.find(time_scale)+1)%TIME_SCALES.size()]
        KEY_F:
            if craft.moored or craft.grounded:
                craft.pv.skipper=skipper_position()
                view.wake.clear()
                view.spray.clear()
                reset_sound()
                for i in 30:
                    if water.clock.ended: break
                    var step := 60.
                    if water.clock.replay_start:
                        step = minf(step,water.clock.start+water.clock.SPAN-water.clock.utc-water.clock.fraction)
                    # Follow passing shadows during the wait. Hull and wet
                    # surfaces can still settle in coarse one-minute steps.
                    for second in ceili(step):
                        var dt:=minf(1.,step-second)
                        water.advance(dt)
                        craft.air=water.air(craft.position)
                        craft.charge(dt,water)
                    view.spray.dampen(step,craft,water)
                    craft.hull.reset()
                    craft.tick(0.,0.,0.,water)
                    if not craft.moored and not craft.grounded: break
                say("Waited at the berth" if craft.moored else "Waiting for water" if craft.grounded else "Afloat again")
            else: say("Wait while tied up or grounded")
        KEY_R: recover()

func recover():
    view.wake.clear()
    view.spray.clear()
    reset_sound()
    craft.berth(water)
    craft.charge(0.,water)
    craft.contact = ""
    time_scale = 1
    gate = 0
    complete = false
    track.clear()
    view.heading = craft.angle
    say("Returned to the berth    /    Battery and time retained")

func _physics_process(dt):
    if choosing or paused or options.visible or water.clock.ended: return
    remaining -= dt
    var arrows := not sound_panel.visible
    var steer := float(Input.is_key_pressed(KEY_D) or (arrows and Input.is_key_pressed(KEY_RIGHT)))-float(Input.is_key_pressed(KEY_A) or (arrows and Input.is_key_pressed(KEY_LEFT)))
    var throttle := float(Input.is_key_pressed(KEY_W) or (arrows and Input.is_key_pressed(KEY_UP)))-float(Input.is_key_pressed(KEY_S) or (arrows and Input.is_key_pressed(KEY_DOWN)))
    var crew = view.aboard
    if kit: errand.tick(water,dt,time_scale)
    if not crew.driving():
        if not (hud.large_chart or hud.help or errand.reading or binder.visible or companion.visible or (pad and pad.reading)): crew.walk(Vector2(steer,-throttle),dt)
        steer = 0.
        throttle = 0.
    craft.pv.skipper=skipper_position()
    if craft.a1: craft.a1.move_skipper(craft.pv.skipper)
    if water.regional: water.clock.site = water.clock.SkyTime.lat_lon(craft.position)
    for i in time_scale:
        if water.clock.ended: break
        water.advance(dt)
        craft.tick(dt,steer,throttle if i==0 else 0.0,water)
        if water.regional: view.cruisers.update(water.level,craft.sea,craft.position)
        view.wake.tick(dt,craft,water)
        view.spray.tick(dt,craft,water)
        wind_sound.sample(craft,view.spray.flush)
        if kit: errand.pass_hull(craft)
        if not craft.moored:
            if track.is_empty() or craft.position.distance_squared_to(track[-1])>25:
                track.append(craft.position)
                if track.size()>(5000 if water.regional else 1000): track.remove_at(0)
            if not water.regional and gate<route.size()-1 and craft.position.distance_to(route[gate])<(16 if water.maldon else 12):
                gate += 1
                say("Turn for home" if gate==5 else "Mark %d passed"%(gate if gate<5 else 10-gate))

func _process(dt):
    if companion.visible: companion.queue_redraw()
    if pad: pad.sync()
    if water.clock.ended and not options.visible: options.edit()
    var elapsed: float = 0.0 if choosing or paused or options.visible or water.clock.ended else dt
    view.storm.flashes=wind_sound.flashes
    view.refresh(elapsed,elapsed*time_scale)
    wind_sound.listen(view,elapsed)
    if kit: kit.sync()
    hud.queue_redraw()
