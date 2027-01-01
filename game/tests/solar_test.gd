extends SceneTree
const Water = preload("res://waterway.gd")
const Drive = preload("res://drive.gd")
const PV = preload("res://solar.gd")
const Wx = preload("res://weather/atmosphere.gd")
const A = Wx.A
const H = Wx.ORIGIN
const JUNE := 1781395200
var errors:=0

func check(ok: bool,note: String):
    if not ok:
        errors+=1
        push_error(note)

func _initialize():
    run.call_deferred()

# Fixed site, level hull, 5 m/s cooling air. Generated energy before bank
# limits. Five-minute samples are a comparison, never a production forecast.
func day(w,start: int,mode: int) -> float:
    var wx=w.wind.weather
    wx.set_pattern(mode,308,start+6*3600)
    var pv:=PV.new()
    var top:=0.
    var wh:=0.
    for i in 288:
        var light: Dictionary=w.sunlight(start+i*300+150,H)
        pv.evaluate(light,Basis.IDENTITY,5.,true)
        check(pv.watts>=0. and pv.watts<=388. and pv.bow<=28.,"Controller limits")
        if light.ray.y<=0.: check(pv.watts==0.,"Dark panel")
        top=maxf(top,pv.watts)
        wh+=pv.watts/12.
    print(A.date_label(A.civil(start))," ",Wx.NAMES[mode]," Wh ",wh," peak W ",top)
    return wh

func run():
    var trial=load("res://trial.tscn").instantiate()
    root.add_child(trial)
    trial.set_physics_process(false)
    trial.set_process(false)
    var w=trial.water
    var b=trial.craft
    var c=w.clock
    var wx=w.wind.weather
    var clouds=trial.view.clouds
    var pv:=PV.new()
    var june:=day(w,JUNE,Wx.FAIR)
    var grey:=day(w,JUNE,Wx.WARM)
    var winter:=day(w,A.stamp(2026,12,11),Wx.FAIR)
    check(june>grey and grey>winter and winter>0.,"Seasonal and weather ordering")
    var t:=JUNE+9*3600
    wx.set_pattern(Wx.COLD,308,t)
    var darkest:=1.
    var brightest:=0.
    var max_gap:=0.
    for i in 30:
        var at:=t+3600+240*i
        c.set_date(at)
        clouds.update(w,H)
        var lit: Dictionary=w.sunlight(at,H)
        var beam: float=clouds.through(lit.ray)
        darkest=minf(beam,darkest)
        brightest=maxf(beam,brightest)
        max_gap=maxf(max_gap,absf(beam-lit.low))
        if beam<.01: check(lit.diffuse>0.,"Skylight through overcast")
    print("Transmission ",darkest," to ",brightest," · worst atlas / CPU gap ",max_gap)
    check(darkest<.1 and brightest>.7 and max_gap<.015,"Same clouds as the sky")
    var from_above: Dictionary=w.sunlight(t+7200,H)
    w.sunlight(t,H+Vector2(5400,300))
    check(from_above==w.sunlight(t+7200,H),"Forecast restores sky")
    wx.set_pattern(Wx.FAIR,308,t)
    var noon: Dictionary=w.sunlight(JUNE+43200,H)
    pv.evaluate(noon,Basis.IDENTITY,5.,true)
    var level:=pv.watts
    check(pv.panels.size()==6 and pv.roof>0. and pv.bow>0.,"A1 fitted panels")
    pv.evaluate(noon,Basis.IDENTITY,0.,true)
    check(pv.watts<level,"Cell temperature and cooling")
    pv.evaluate(noon,Basis(Vector3.RIGHT,-.4),5.,true)
    check(absf(pv.watts-level)>5.,"Pitch changes incidence")
    pv.skipper=Vector3(.18,2.45,-.93)
    pv.evaluate(noon,Basis.IDENTITY,5.,true)
    check(pv.shade>0. and pv.watts<level,"Skipper on roof")
    pv.evaluate(noon,Basis.IDENTITY,5.,false)
    check(pv.panels.size()==4,"Original paired strips")
    var shadow=clouds.patch.get_texture()
    check(clouds.projection.shader.get_shader_uniform_list().size()>0,"Projection shader")
    for mat in [trial.view.surface,trial.view.squalls.haze]:
        check(mat.get_shader_parameter("sun_patch")==shadow,"Shadow is shared")
    var reset:=t+5500
    wx.set_pattern(Wx.COLD,308,t)
    trial.set_scenario_time(reset)
    b.wh=1000.
    var event:=InputEventKey.new()
    event.keycode=KEY_F
    event.pressed=true
    trial._unhandled_input(event)
    var result: float=b.wh
    var collected: float=b.pv.generated_wh
    check(b.pv.trace.size()==30 and absf(result-1000.-b.pv.bank_wh)<.001,"Wait log covers half an hour")
    trial.set_scenario_time(reset)
    b.wh=1000.
    for i in 1800:
        w.advance(1.)
        b.charge(1.,w)
    print("Passing front at berth · Wh ",collected," · wait difference ",result-b.wh)
    check(collected>0. and absf(result-b.wh)<.1,"Wait accounts for changing irradiance")
    b.pv.reset_log()
    b.wh=b.capacity
    b.energy(60.,200.)
    check(b.net==0. and absf(b.pv.used_wh-28./60.)<.001,"Full battery curtails surplus")
    b.energy(0.,200.)
    check(b.net==0.,"A display refresh cannot create charging headroom")
    pv.reset_log()
    pv.record(30.,100.,100.,.5)
    pv.record(30.,300.,300.,2.)
    check(pv.trace==[200.] and pv.bank_wh==2.5,"Split minute and bank delta")
    pv.record(3601.,80.,80.,76.)
    check(pv.trace.size()==60 and pv.trace.front()==80. and pv.minute_energy==80.,"Rolling hour")
    check(absf(pv.generated_wh-(12000.+3601.*80.)/3600.)<.00001,"Whole log outlives trace")
    b.wh=1000.
    b.energy(1800.,0.)
    check(absf(b.wh-1451.98)<.01,"Dark shore charge")
    var reader=trial.companion
    reader.open_book()
    reader.go(reader.almanac_page()+reader.MARKS.find("solar"))
    b.energy(3642.,110.)
    reader.pointer=Vector2(1242,265)
    reader.queue_redraw()
    await process_frame
    await process_frame
    check(b.pv.trace.size()==60 and b.pv.minute_energy>0.,"Live graph with partial minute")
    trial.mooring()
    check(b.pv.total_seconds==0. and b.pv.trace.is_empty(),"Cast off starts a new passage")
    trial.free()
    await create_timer(.2).timeout
    print("Solar failures ",errors)
    quit(errors)
