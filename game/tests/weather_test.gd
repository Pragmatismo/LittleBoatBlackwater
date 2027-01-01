extends SceneTree
const Wx = preload("res://weather/atmosphere.gd")
const OSEA = preload("res://blackwater.gd").BERTHS[1]
const H = Wx.ORIGIN
var errors := 0

func check(ok: bool, reason: String):
    if not ok:
        push_error(reason)
        errors+=1

func _initialize():
    var t := Wx.A.stamp(2026,6,14)+9*3600+900
    var w := Wx.new()
    w.set_pattern(Wx.WARM,308,t)
    var a := w.field(t,H)
    check(a.sky=="Cirrus" and a.rain==0.,"High cloud before rain")
    for i in 4:
        var state := w.field(t+(i+1)*3600,H)
        check(state.sky==["Cirrostratus","Altostratus","Altostratus","Nimbostratus"][i],"Lowering layers")
    var wet := w.field(t+5*3600,H)
    check(wet.rain>.5 and wet.solar<a.solar*.4 and wet.pressure<a.pressure,"Warm front sheet")
    check(w.field(t+8*3600,H).temperature>wet.temperature,"Warm sector")
    w.set_pattern(Wx.COLD,308,t)
    var cold := t+7200
    var line := w.field(cold,H)
    var before := w.field(cold-3600,H)
    var after := w.field(cold+3600,H)
    check(before.wind_from<line.wind_from and after.wind_from>line.wind_from and before.temperature>after.temperature,"Veer and cooling")
    check(line.squall>.95 and line.rain>w.field(cold,OSEA).rain and after.clearing>.6,"Sharp cold line and a break")
    var peak := 0.
    var lag := 0
    for i in 31:
        var rain: float = w.field(cold+60*i,OSEA).rain
        if rain>peak:
            lag=i
            peak=rain
    print("Cold line peak reaches Osea ",lag," min after the Hythe")
    check(lag>3 and lag<20,"Cold line travels downriver")
    w.set_pattern(Wx.OCCLUDED,308,t)
    check(w.field(t+10800,H).regime=="Occlusion","Lifted warm sector")
    w.set_pattern(Wx.FRET,308,t)
    check(w.field(t+3600,OSEA).visibility<1000 and w.field(t+3600,H).visibility>1000,"Fog comes inland")
    check(w.field(t+7200,H).visibility<1000 and w.field(t+28800,H).visibility>1000,"Fog clears")
    w.set_pattern(Wx.GALE,308,t)
    var gale: float = w.field(t+10800,H).wind_speed*Wx.KNOTS
    check(gale>=41 and gale<=47,"Force 9 at 10 m")
    w.set_pattern(Wx.SEASON,308,t)
    var cached := w.nearby(t,H)
    var rain_total := 0.
    for i in 366*4:
        var s := w.field(t+i*21600,OSEA)
        rain_total+=s.rain
        check(s.wind_speed*Wx.KNOTS<41 and s.dew_point<=s.temperature and s.humidity<=100. and s.visibility>0. and s.solar>=0. and s.solar<=1. and s.cloud>=0. and s.cloud<=1.,"Physical ranges")
    check(rain_total>0 and cached==w.nearby(t,H),"Pure sampling order")
    var slot := roundi((t-Wx.A.J2000)/(48.*3600))
    for i in range(slot,slot+100):
        var edge := Wx.A.J2000+roundi(1800.*(w.centre_hour(i)+w.centre_hour(i+1)))
        var l := w.field(edge-1,H)
        var r := w.field(edge+1,H)
        check(absf(l.wind_speed-r.wind_speed)<.02 and absf(l.wind_from-r.wind_from)<.05 and absf(l.pressure-r.pressure)<.01 and absf(l.cloud-r.cloud)<.01,"Smooth handover")
    w.set_pattern(Wx.SEASON,309,t)
    check(w.nearby(t,H)!=cached,"New seed evicts local cache")
    w.set_pattern(Wx.SEASON,308,t+86400)
    check(w.nearby(t,H)==cached,"Season follows calendar even after restart")
    var leap := Wx.A.stamp(2028,3,1)
    check(absf(Wx.Coast.normals(leap).sea-Wx.Coast.normals(leap-1).sea)<.001,"Leap month")
    integration.call_deferred()

func integration():
    var game = load("res://trial.tscn").instantiate()
    root.add_child(game)
    game.set_process(false)
    game.set_physics_process(false)
    var c=game.water.clock
    var menu=game.options
    var w=game.water.wind.weather
    var t: int=c.utc
    var p: Vector2=game.craft.position
    menu.edit()
    menu.pattern=Wx.WARM
    menu.perform(17)
    var tide: float=game.water.level
    check(tide==c.sample(t),"Pattern edit refreshes the live river")
    var clear: float=game.craft.solar
    var future := t+5*3600
    var preview=game.water.state_at(future,p)
    check(preview.weather.rain>.4 and c.utc==t and game.water.level==tide,"Future weather leaves watch alone")
    menu.edit()
    menu.selected=3
    menu.bump(5)
    menu.perform(17)
    check(w.start==t and c.utc==future and game.craft.solar<clear*.4,"Time jump into the rain")
    check(game.craft.air==preview.wind and game.water.level==preview.level,"Forecast matches passage")
    check(game.view.sun_light.light_energy<.1 and game.view.watch.transmission<.1,"Dull daylight")
    var squalls=game.view.squalls
    var drops=squalls.drops
    var reflection=game.view.reflection.eye
    check(not game.view.air.fog_enabled and (reflection.cull_mask & squalls.curtain.layers)!=0,"Same air in both cameras")
    check(squalls.haze.get_shader_parameter("weather_map")==game.view.clouds.atlas,"Haze samples the cloud atlas")
    check(squalls.haze.get_shader_parameter("station")==game.view.clouds.origin,"Haze and clouds share a viewpoint")
    check(drops.visible and drops.multimesh.visible_instance_count>0 and (reflection.cull_mask & drops.layers)==0,"Rain only falls once")
    check(game.view.surface.get_shader_parameter("rain")==squalls.rain,"Deck rain drives surface impacts")
    var falling: Vector3=squalls.streaks.get_shader_parameter("fall")
    check(falling.y<0. and Vector2(falling.x,falling.z).is_equal_approx(.78*game.craft.air),"Time jump uses destination wind")
    game.view.aboard.mode=game.view.aboard.HELM
    game.view.refresh(.05,0.)
    check(squalls.windows.material_overlay==squalls.beads,"Wet glazing at helm")
    game.view.aboard.binoculars=true
    game.view.refresh(0.,0.)
    check(squalls.windows.material_overlay==null,"Keep telescope clear")
    game.view.aboard.binoculars=false
    game.view.aboard.mode=game.view.aboard.OUTSIDE
    var travel: Vector3=squalls.travel
    game.view.refresh(0.,0.)
    check(travel!=Vector3.ZERO and travel==squalls.travel,"Paused drops remain still")
    for mat in [squalls.haze,squalls.streaks,squalls.beads,game.view.surface]:
        check(mat.shader.get_shader_uniform_list().size()>0,"Weather shader compiles")
    menu.save_path="user://weather-%d.cfg"%Time.get_ticks_usec()
    menu.save_slot()
    menu.edit()
    menu.perform(31)
    menu.perform(17)
    check(w.start==future and game.craft.solar>clear*.7,"Restart at this hour")
    check(not drops.visible and drops.multimesh.visible_instance_count==0,"Dry air retires the rain batch")
    menu.restore_slot()
    DirAccess.remove_absolute(ProjectSettings.globalize_path(menu.save_path))
    check(w.start==t and w.mode==Wx.WARM and w.field(future,p).rain>.4,"Resume inside the system")
    var reader=game.companion
    reader.open_book()
    var key := InputEventKey.new()
    key.keycode=KEY_W
    key.pressed=true
    reader.handle(key)
    reader.pointer=Vector2(1249,434)
    await process_frame
    await process_frame
    check(reader.spread==reader.last_page()-2 and reader.weather_page.rows.size()==145 and c.utc==future,"Weather preview")
    if reader.weather_page.rows.size()>0: check("rain" in reader.weather_page.note(),"Reading the rain")
    game.water.wind.configure(0.,0.,false)
    reader.queue_redraw()
    await process_frame
    await process_frame
    check(reader.weather_page.rows[36].here.wind_speed==null,"Manual air has no 10 m observation")
    reader.close_book()
    menu.edit()
    menu.pattern=Wx.FRET
    menu.perform(17)
    game.set_scenario_time(future+7200)
    check(game.view.squalls.extinction>.01,"Fog reaches the scene")
    menu.edit()
    menu.perform(19)
    menu.perform(17)
    var moon: Vector3=game.view.watch.moon.direction
    check(game.view.watch.identify(moon,8.)!="","Clear watch")
    w.set_pattern(Wx.FRET,308,c.utc-7200)
    game.sync_weather()
    check(game.view.watch.strength==0. and game.view.watch.identify(moon,8.)=="","Fog obscures Moon in glass")
    game.free()
    await create_timer(.2).timeout
    print("Weather failures ",errors)
    quit(errors)
