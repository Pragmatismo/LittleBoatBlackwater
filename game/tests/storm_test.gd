extends SceneTree
const Wx = preload("res://weather/atmosphere.gd")
const Lightning = preload("res://weather/lightning.gd")
var errors := 0
var t

func check(ok: bool,why: String):
    if not ok:
        errors+=1
        push_error(why)

func key(code):
    var e := InputEventKey.new()
    e.keycode=code
    e.pressed=true
    t._unhandled_input(e)

func _initialize():
    run.call_deferred()

func step(seconds: float):
    t.water.advance(seconds)
    t._process(seconds)

func run():
    var w := Wx.new()
    var start := 1781427600
    for kind in [Wx.MANUAL,Wx.FAIR,Wx.WARM,Wx.FRET,Wx.GALE,Wx.THUNDER]:
        w.set_pattern(kind,308,start)
        var count := 0
        for i in 480:
            var hit := Lightning.candidate(w,i,true)
            if hit.is_empty(): continue
            count+=1
            var p: Vector3=hit.path[0]
            check(w.field(hit.utc,Vector2(p.x,p.z)).electric>0.,"Strike under charged cloud")
            check(hit.path==Lightning.candidate(w,i,true).path,"Repeatable strike")
        if kind in [Wx.MANUAL,Wx.FAIR,Wx.FRET]: check(count==0,"No clear-air strikes")
        if kind in [Wx.THUNDER,Wx.GALE]: check(count>2,"Trial brings storms")
        print(Wx.NAMES[kind]," first 224 minutes, candidate count ",count)
    var rng := RandomNumberGenerator.new()
    rng.seed=303
    var high := Lightning.build(Vector2(2000.,0.),start,rng,true,20.)
    var hot: Array=Lightning.arrivals(high,Vector3.ZERO)
    high.speed=331.3
    var cold: Array=Lightning.arrivals(high,Vector3.ZERO)
    check(cold[0].delay>hot[0].delay and cold[3].delay>=cold[0].delay,"Propagation and temperature")
    var sample := {"path":PackedVector3Array([Vector3(343,0,0),Vector3(343,2000,0)]),"speed":343.}
    check(is_equal_approx(Lightning.arrivals(sample,Vector3.ZERO)[0].delay,1.),"One second")
    t=load("res://trial.tscn").instantiate()
    root.add_child(t)
    t.set_process(false)
    t.set_physics_process(false)
    var v=t.view
    var storm=v.storm
    var mixer=t.wind_sound
    var thunder=mixer.thunder
    mixer.flashes=2
    mixer.levels.fill(0)
    mixer.levels[0]=100
    mixer.levels[6]=100
    mixer.apply_master()
    var capture := AudioEffectCapture.new()
    capture.buffer_length=2.
    AudioServer.add_bus_effect(AudioServer.get_bus_index(mixer.mix),capture)
    key(KEY_F2)
    t.options.pattern=Wx.THUNDER
    t.options.number=308
    t.options.restart=true
    t.options.perform(17)
    check(not t.options.visible and t.water.wind.weather.mode==Wx.THUNDER,"F2 thunderstorm")
    step(6.99)
    check(storm.last.is_empty(),"Before the first strike")
    step(.02)
    check(not storm.last.is_empty(),"Opening strike")
    if storm.last.is_empty():
        quit(1)
        return
    for mat in [storm.paint,v.sky_paint,v.surface,v.squalls.haze]:
        check(mat.shader.get_shader_uniform_list().size()>0,"Shader uniforms")
    var hit: Dictionary=storm.last
    var delay: float=hit.arrivals[0].delay
    print("First range ",hit.arrivals[0].metres," delay ",delay," last ",hit.arrivals[3].delay)
    check(delay>2. and delay<4.,"Opening strike audible in a few seconds")
    check(storm.bolt.visible and storm.bolt.mesh.get_surface_count()==1 and storm.lamp.visible,"Visible ground stroke")
    check(storm.strength>.4 and v.air.ambient_light_energy>storm.baseline,"World lights up")
    for mat in [v.surface,v.sky_paint,v.squalls.haze]:
        check(mat.get_shader_parameter("flash")==storm.strength,"Common flash")
    check(thunder.pending.size()==4 and thunder.heard==0,"Four paths in flight")
    t.paused=true
    var stamp: float=thunder.time
    t._process(10.)
    check(thunder.time==stamp and storm.age==0.,"Pause holds the event")
    t.paused=false
    t.time_scale=24
    t.water.advance(24.*(delay-.03))
    t._process(delay-.03)
    check(thunder.heard==0 and not storm.lamp.visible and v.air.ambient_light_energy==storm.baseline,"No early clap at 24x, flash decays")
    await create_timer(.18).timeout
    capture.clear_buffer()
    t._process(.04)
    check(thunder.heard>0 and not thunder.active.is_empty(),"First arrival")
    await create_timer(.65).timeout
    var pcm := capture.get_buffer(capture.get_frames_available())
    var peak := 0.
    for frame in pcm: peak=maxf(peak,frame.abs()[frame.abs().max_axis_index()])
    print("Isolated clap peak ",peak)
    check(peak>.05 and peak<.98,"Thunder actually reaches the mixer")
    t.companion.open_book()
    key(KEY_L)
    check(t.companion.spread==t.companion.last_page()-3,"Lightning page")
    await process_frame
    await process_frame
    t.companion.hide()
    key(KEY_F4)
    key(KEY_L)
    check(mixer.flashes==0,"Disable flashes")
    t.sound_panel.changed=false
    key(KEY_F4)
    t.recover()
    check(storm.last.is_empty() and thunder.pending.is_empty() and thunder.active.is_empty(),"No ghost thunder after warp")
    t.water.wind.weather.set_pattern(Wx.THUNDER,308,t.water.clock.utc)
    t.sync_weather()
    step(7.04)
    check(storm.strength==0. and not storm.bolt.visible and thunder.pending.size()==4,"Audio without flash")
    t.recover()
    mixer.flashes=1
    t.water.wind.weather.set_pattern(Wx.THUNDER,308,t.water.clock.utc)
    t.sync_weather()
    step(7.04)
    step(.3)
    check(storm.strength>0. and storm.strength<.23 and not storm.bolt.visible,"Soft flash")
    t.water.wind.weather.set_pattern(Wx.FAIR,308,t.water.clock.utc)
    t.sync_weather()
    check(not storm.lamp.visible and thunder.pending.is_empty(),"Switch weather")
    t.free()
    await create_timer(.18).timeout
    print("Storm failures ",errors)
    quit(errors)
