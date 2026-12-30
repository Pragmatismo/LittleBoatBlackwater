extends SceneTree

const Waterway = preload("res://waterway.gd")
const Sea = Waterway.Waves
const Renderer = preload("res://view/wind_sea.gd")
const SOUTH := Vector2(7600,3600)
const HYTHE := Vector2(1788,2140)
var failures := 0

func check(ok: bool,why: String):
    if not ok:
        if failures<12: push_error(why)
        failures+=1

func tank():
    var yv := Sea.growth(10.,2000.,2.)
    check(absf(4.*sqrt(yv.x)-.21169835)<.00001 and absf(yv.y-1.911724)<.00001,"YV reference")
    check(Sea.growth(0.,5000.,3.)==Vector2.ZERO,"Calm")
    check(Sea.growth(10.,2000.,.3).x<yv.x and Sea.growth(10.,100.,2.).x<yv.x,"Depth and fetch")
    for h in [.06,.2,1.,5.,60.]:
        for period in [.35,.75,1.,1.7,2.9,4.]:
            for u in [-1.45,-.7,-.15,0.,.15,.7,1.45]:
                var omega: float=TAU/period
                var k := Sea.wavenumber(omega,h,u)
                if k==0.:
                    check(u<0.,"Only opposing currents can block")
                else:
                    check(Sea.group(k,h)+u>0.,"Incoming branch")
                    check(absf(Sea.intrinsic(k,h)+k*u-omega)<.0001,"Dispersion residual")
    var slack := Sea.transfer(2.,4.,4.,0.,0.)
    var adverse := Sea.transfer(2.,4.,4.,0.,-.35)
    var following := Sea.transfer(2.,4.,4.,0.,.35)
    check(adverse.x>slack.x and slack.x>following.x and adverse.z>1. and following.z<1.,"Compression and action")
    check(Sea.transfer(1.,3.,3.,0.,-1.)==Vector3.ZERO,"Blocking")
    var uniform := Sea.transfer(2.,4.,4.,.3,.3)
    check(absf(uniform.x-slack.x)<.00001 and uniform.y>slack.y,"Uniform drift changes encounter, not k")
    var history := [[0,7200,12.,Sea.spreading(0.)]]
    var fetch := Vector2(3000.,3.)
    var open := Sea.memory(history,0,fetch,[])
    var over_bar := Sea.memory(history,0,fetch,[Vector3(60.,2.,.12)])
    var lee := Sea.memory(history,0,Vector2(60.,2.),[])
    check(lee.x<over_bar.x and over_bar.x<open.x*.2,"Bar attenuates waves and allows local regrowth")
    for angle in range(360):
        var total := 0.
        for weight in Sea.spreading(deg_to_rad(angle)): total+=weight
        check(absf(total-1.)<.00001,"Angular integral")

func sector_energy(sea: Dictionary,sign_x: float) -> float:
    var sum := 0.
    for band in sea.bands:
        if sign_x*band.dir.x>0.: sum+=band.m0
    return sum

func _initialize():
    tank()
    var w := Waterway.new(false,true)
    var t := w.clock.utc
    w.wind.configure(90.,10.,false)
    var inner: Dictionary=w.sea_at(t,HYTHE)
    var outer: Dictionary=w.sea_at(t,SOUTH)
    check(inner.hs>0. and outer.hs>3.*inner.hs and outer.fetch>inner.fetch,"Sheltered berth and open reach")
    print("Hythe / Osea south Hs ",inner.hs," / ",outer.hs)
    var round_trip: Dictionary=w.sea_at(t+3600,SOUTH)
    check(w.clock.utc==t and w.sea_at(t,SOUTH)==outer and round_trip!=outer,"Forecast isolation")
    check(w.sea_at(t,Vector2.ZERO)==null,"Off map")
    w.wind.configure(270.,10.,false,t)
    check(w.sea_at(t,SOUTH)==outer,"Wind shift preserves established sea")
    var crossed: Dictionary=w.sea_at(t+300,SOUTH)
    check(sector_energy(crossed,-1.)>0. and sector_energy(crossed,1.)>0.,"Crossing trains")
    check(sector_energy(w.sea_at(t+7200,SOUTH),-1.)==0.,"Old direction gone")
    w.wind.configure(0.,0.,false,t+300)
    check(w.sea_at(t+480,SOUTH).hs>0. and w.sea_at(t+7500,SOUTH).hs==0.,"Lull and decay")
    w.wind.configure(90.,10.,false)
    var view := Renderer.new()
    view.update(w,SOUTH)
    var here := view.sample(SOUTH)
    var energy := 0.
    for i in view.count: energy+=.5*pow(view.packed[i].z,2)
    check(absf(4.*sqrt(energy)-outer.hs)<.001,"Crest variance matches instrument")
    var packed_index := 0
    for wave in view.centres:
        if wave.z<.00005: continue
        var lag := view.crest_lag[packed_index]
        var shifted := Vector2(sin(wave.w),cos(wave.w)).dot(lag)
        check(absf(shifted-sin(wave.w+.2*wave.y))<.00001,"Foam follows the preceding crest")
        packed_index+=1
    check(packed_index==view.count and packed_index>0,"All active modes carry foam phase")
    view.update(w,SOUTH+Vector2.RIGHT)
    check(here.distance_to(view.sample(SOUTH))<.0001,"Moving the observer leaves crests in place")
    w.advance(.125)
    view.update(w,SOUTH)
    check(here.distance_to(view.sample(SOUTH))>.0001,"Phase runs on simulation time")
    w.advance(1800.)
    view.update(w,SOUTH)
    var restored := Renderer.new()
    restored.update(w,SOUTH)
    check(view.sample(SOUTH)==restored.sample(SOUTH),"Wait reconstructs wave field")
    var wx=w.wind.weather
    var largest := 0.
    for mode in [wx.SEASON,wx.COLD,wx.GALE]:
        wx.set_pattern(mode,308,t)
        for step in 25:
            for p in [HYTHE,SOUTH,Vector2(8998,2801),Vector2(7400,1540),Vector2(6240,2160)]:
                var sea: Dictionary=w.sea_at(t+step*900,p)
                check(is_finite(sea.hs) and sea.hs>=0. and sea.hs<=.55*sea.depth+.00001,"Depth limit")
                check(sea.period>=0. and sea.length>=0. and sea.bands.size()<=Sea.SECTORS,"Finite modes")
                largest=maxf(largest,sea.hs)
    print("Largest Hs over 375 samples ",largest)
    check(largest>.4,"Exposed storm develops")
    w.clock.replay_gauge()
    check(w.sea_at(w.clock.start-1,SOUTH)==null,"Gauge limits")
    for name in ["view/water","view/buoy","view/millinery","birds/feather","birds/rings"]:
        var shader=load("res://"+name+".gdshader")
        check(shader.get_shader_uniform_list().size()>=7,"Wave uniforms "+name)
    print("Wave failures ",failures)
    quit(failures)
