## Regression checks for the model, never a validation of local navigation.
extends SceneTree
const A = preload("res://almanac/sky.gd")
const Craft = preload("res://drive.gd")
const SOUTH := Vector2(7600,3600)
const MSC := Vector2(8998,2801)
var errors := 0
var trial

func check(ok: bool,reason: String):
    if not ok:
        errors+=1
        if errors<12: push_error(reason)

func key(code: Key):
    var e := InputEventKey.new()
    e.keycode=code
    e.pressed=true
    trial._unhandled_input(e)

func _initialize():
    run.call_deferred()

func run():
    trial=load("res://trial.tscn").instantiate()
    root.add_child(trial)
    trial.set_process(false)
    trial.set_physics_process(false)
    var w = trial.water
    var c = w.clock
    var start: int = c.utc
    var day: int = c.date.midnight
    var stations := [Vector2(1788,2140),Vector2(2400,2350),Vector2(3419,2226),SOUTH,MSC,Vector2(7400,1540),Vector2(7100,4830)]
    var into := [Vector2.UP,Vector2.LEFT,Vector2(-1,1),Vector2.LEFT,Vector2.LEFT,Vector2.LEFT,Vector2.DOWN]
    for j in stations.size():
        var p: Vector2 = stations[j]
        var live: Vector2 = w.flow(p)
        var queried: Dictionary = w.state_at(start,p)
        check(live.is_equal_approx(queried.current),"Live and forecast disagree")
        check(live.dot(into[j])>.06,"Flood direction at "+str(p))
        var ebb: Vector2 = w.state_at(start+4*3600,p).current
        check(ebb.dot(into[j])<-.06,"Ebb direction at "+str(p))
        print(p," flood ",w.Region.Stream.describe(live)," / ebb ",w.Region.Stream.describe(ebb))
    var peaks := []
    var means := []
    for offset in [0,10,4,12]:
        var mean := 0.
        var peak := 0.
        var t := A.from_wall(day+offset*A.DAY)
        for i in 288:
            var v: Vector2 = w.regional_flow(MSC,c.sample(t),c.slope(t))
            check(v.is_finite() and v.length()<=1.451,"Invalid rate")
            peak=maxf(peak,v.length())
            mean+=v.length()/288.
            t+=300
        peaks.append(peak)
        means.append(mean)
    # The steepest part of a single rise can be similar even on days of
    # different range. Compare whole days as well as the larger June swing.
    print("Marconi 14, 24, 18, 26 June · mean and peak m/s ",means," / ",peaks)
    check(means[0]>means[1]*1.15 and means[2]>means[3]*1.15,"Spring / neap transport")
    check(peaks[2]>peaks[3]*1.15,"Spring / neap peak contrast")
    var high: int = c.turns(day)[1].utc
    var at_turn: Vector2 = w.state_at(high,MSC).current
    check(at_turn.x<-.04 and w.state_at(high+2400,MSC).current.x>0.,"Reversal lag")
    print("Marconi at Osea high water ",w.Region.Stream.describe(at_turn))
    check(c.utc==start and w.flow(MSC)==w.state_at(start,MSC).current,"Forecast advanced the boat clock")
    for p in [Vector2(6262,2164),Vector2(3075,3260)]:
        check(w.regional_flow(p,-1.,.00025)==Vector2.ZERO,"Dry road leaks")
        check(w.regional_flow(p,1.8,.00018).length()>.005,"Flooded crossing stopped")
    var pool := Vector2(7774,402)
    check(w.bottom(pool)<1.92 and w.regional_flow(pool,1.92,.00025)==Vector2.ZERO,"Disconnected wet cell")
    check(w.regional_flow(w.margin.lock_outer,1.9,.00025)==Vector2.ZERO,"Closed lock")
    # Isolate the tidal stream. A boat under a crosswind can still make
    # appreciable way through the water with the motor stopped.
    var weather: Array = w.wind.weather.settings()
    w.wind.weather.set_pattern(w.Wind.Weather.MANUAL,308,0)
    var speed: float = w.wind.speed
    w.wind.speed=0.
    var launch := Craft.new()
    launch.berth(w)
    var home: Vector2 = launch.position
    launch.tick(1.,0.,0.,w)
    check(launch.position==home,"Moored boat drifted")
    launch.moored=false
    launch.position=SOUTH
    var flood: Vector2=w.flow(SOUTH)
    for i in 1800: launch.tick(1./60.,0.,0.,w)
    check((launch.position-SOUTH).dot(flood)>2. and launch.stw<.15,"Drifting with motor off")
    w.wind.speed=speed
    w.wind.weather.set_pattern(weather[0],weather[1],weather[2])
    key(KEY_M)
    key(KEY_J)
    key(KEY_BRACKETRIGHT)
    var hud = trial.hud
    check(hud.show_stream and hud.preview_minutes==30,"Forecast keys")
    for zoom in [1.,8.,32.]:
        hud.map_zoom=zoom
        if zoom>1.: hud.map_start=SOUTH-hud.OVERVIEW*.5/zoom
        hud.queue_redraw()
        await process_frame
        await process_frame
        check(hud.arrow_points.size()>10 and hud.arrow_colours.size()*2==hud.arrow_points.size(),"Missing chart arrows")
    key(KEY_0)
    check(hud.preview_minutes==0 and c.utc==start,"Preview changed time")
    key(KEY_J)
    check(not hud.show_stream,"Hide stream")
    c.replay_gauge()
    w.advance(0.)
    check(w.state_at(c.start-1,SOUTH).current==null,"Prediction before gauge")
    check(w.state_at(c.start,SOUTH).current==w.flow(SOUTH),"Replay mismatch")
    trial.queue_free()
    await process_frame
    print("Stream failures ",errors)
    quit(errors)
