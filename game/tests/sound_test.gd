extends SceneTree

var errors := 0
var t
var sound
var tap := AudioEffectCapture.new()

func _initialize():
    run.call_deferred()

func check(ok: bool,reason: String):
    if not ok:
        push_error(reason)
        errors+=1

func press(key):
    var e := InputEventKey.new()
    e.keycode=key
    e.pressed=true
    t._unhandled_input(e)

func settle():
    for i in 20: sound.listen(t.view,.1)

func measure(label: String,quiet:=false):
    await create_timer(.15).timeout
    tap.clear_buffer()
    await create_timer(.61).timeout
    var frames := tap.get_frames_available()
    check(frames>0,"Audio driver supplied samples")
    if not frames: return
    var pcm := tap.get_buffer(frames)
    var peak := 0.
    var power := 0.
    for pair in pcm:
        peak=maxf(peak,maxf(absf(pair.x),absf(pair.y)))
        power+=pair.length_squared()
    var rms := sqrt(power/(2.*frames))
    print(label," RMS ",snappedf(rms,.00001)," peak ",snappedf(peak,.0001))
    check(peak<.99 and is_finite(power),"Headroom "+label)
    check(peak<.0005 if quiet else rms>.001,"Audibility "+label)

func run():
    var original := AudioServer.bus_count
    t=load("res://trial.tscn").instantiate()
    root.add_child(t)
    t.set_process(false)
    t.set_physics_process(false)
    sound=t.wind_sound
    var b=t.craft
    var v=t.view
    var w=t.water
    sound.levels.fill(100)
    sound.apply_master()
    check(sound.beds.size()==8 and sound.bank.size()==5,"All clips loaded")
    for key in sound.beds:
        var player: AudioStreamPlayer=sound.beds[key]
        check(player.playing and player.stream.get_length()>3.,key+" loop running")
    tap.buffer_length=2.
    AudioServer.add_bus_effect(AudioServer.get_bus_index(sound.mix),tap)
    w.wind.configure(0.,0.,false)
    t.sync_weather()
    b.current=Vector2.ZERO
    v.wind_sea.state.hs=0.
    v.squalls.rain=0.
    settle()
    check(sound.rig.hum==0. and sound.rig.taps==0,"Still air leaves the spars quiet")
    await measure("Still berth")
    b.current=Vector2.RIGHT*2.
    settle()
    check(sound.beds.rush.volume_db> -16.,"Tide past moored hull")
    b.moored=false
    b.velocity=b.current
    settle()
    check(sound.beds.rush.volume_db< -70.,"No passing water when carried by tide")
    b.motor=b.MAX_W
    b.lever=1.
    b.velocity=Vector2.RIGHT*2.4
    b.current=Vector2.ZERO
    settle()
    var idle: float=sound.beds.drive.pitch_scale
    check(sound.beds.drive.volume_db> -18.,"Power applied")
    await measure("Underway")
    b.motor=0.
    settle()
    check(sound.beds.drive.volume_db< -70. and sound.beds.rush.volume_db> -16.,"Coast on X")
    check(sound.beds.drive.pitch_scale<idle,"Spin down")
    b.clearance=-1.
    settle()
    check(sound.beds.rush.volume_db< -70. and sound.beds.lap.volume_db< -70.,"Drying out")
    b.berth(w)
    w.wind.configure(90.,4.,false)
    t.sync_weather()
    settle()
    check(sound.rig.hum>0. and sound.rig.taps>0,"Rigs at the Hythe")
    check(sound.pan(sound.right)>0 and sound.pan(-sound.right)<0,"Camera-relative stereo")
    await measure("Breeze at the Hythe")
    w.wind.configure(90.,10.,false)
    t.sync_weather()
    v.squalls.rain=1.
    settle()
    var exposed: float=sound.volume_db
    var rain: float=sound.beds.rain.volume_db
    v.aboard.change(v.aboard.SEATED)
    v.aboard.seat="Sofa"
    settle()
    check(sound.volume_db<exposed-8. and sound.cutoff.cutoff_hz<1500.,"Cabin shelter")
    check(sound.beds.rain.volume_db>rain+2.,"Rain on roof")
    await measure("Cabin")
    v.aboard.change(v.aboard.HELM)
    settle()
    check(sound.cutoff.cutoff_hz>16000.,"Return to cockpit")
    press(KEY_F4)
    press(KEY_DOWN)
    press(KEY_HOME)
    check(t.sound_panel.visible and sound.levels[1]==0,"Mixer keyboard")
    await process_frame
    press(KEY_BACKSPACE)
    t.sound_panel.changed=false # don't overwrite player preferences
    press(KEY_F4)
    check(not t.sound_panel.visible and sound.levels[1]==100,"Close mixer")
    t.paused=true
    t._process(.1)
    for player in sound.beds.values(): check(player.stream_paused,"Loop pause")
    await measure("Paused",true)
    t.paused=false
    t.visit(false,2)
    t._process(.1)
    settle()
    check(sound.rig.hum>0.,"Maylandsea pontoons")
    var start: int=w.clock.utc
    w.wind.weather.set_pattern(w.Wind.Weather.GALE,308,start)
    w.clock.set_date(start+10800)
    w.advance(0.)
    b.position=Vector2(7600,3600)
    b.moored=false
    b.lever=1.
    b.angle=w.sea_at(w.clock.utc,b.position).towards.angle()+PI
    t.sync_date()
    var normal: int=sound.hits
    for i in 200:
        t._physics_process(1./60.)
        sound.listen(v,1./60.)
        if i%30==0: await process_frame
    print("First 3.33 s of head sea at 1x, contacts ",sound.hits-normal)
    check(sound.hits>normal and sound.hits-normal<=12,"One knock per crest")
    t.time_scale=24
    # Allow the short tails from the non-real-time pass to finish.
    await create_timer(1.8).timeout
    var before: int=sound.hits
    for i in 48:
        t._physics_process(1./60.)
        t._process(1./60.)
    check(sound.hits>before and sound.hits-before<=6,"Substep peaks with bounded polyphony")
    check(sound.rig.hum==0.,"Silent rigging away from shore")
    check(sound.pitch_scale<1.6 and sound.beds.rain.pitch_scale<1.4,"Natural pitch at 24x")
    print("Open reach wind ",b.apparent.length()," rain ",v.squalls.rain," Hs ",v.wind_sea.state.hs," contacts ",sound.hits-before)
    await measure("Open reach")
    t.recover()
    check(sound.contact==Vector2.ZERO and sound.spray==Vector2.ZERO,"No queued contacts on return")
    for player in sound.voices: check(not player.playing,"Clear voices on return")
    t.free()
    # Allow the mixer thread to retire playback handles before driver shutdown.
    await create_timer(.18).timeout
    check(original==AudioServer.bus_count,"Restore audio buses")
    print("Sound failures ",errors)
    quit(errors)
