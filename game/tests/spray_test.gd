extends SceneTree

const DT := 1./60.
var errors := 0

func check(ok: bool,reason: String):
    if not ok:
        push_error(reason)
        errors+=1

func _initialize():
    run.call_deferred()

# Run south of Osea with a simple heading hold. Angles are relative to
# wave travel, so 180 is directly into the sea.
func passage(t,start: int,pattern: int,degrees: float) -> float:
    var w=t.water
    var b=t.craft
    var s=t.view.spray
    w.wind.weather.set_pattern(pattern,308,start)
    w.clock.set_date(start+10800)
    w.advance(0.)
    b.berth(w)
    b.position=Vector2(7600,3600)
    b.moored=false
    b.lever=1.
    var course: float=wrapf(w.sea_at(w.clock.utc,b.position).towards.angle()+deg_to_rad(degrees),-PI,PI)
    b.angle=course
    t.sync_date()
    var peak := 0.
    var count := 0
    var panes := Vector2.ZERO
    var wet_seconds := Vector2.ZERO
    var cockpit := false
    for i in 2100:
        w.advance(DT)
        b.tick(DT,clampf(4.*wrapf(course-b.angle,-PI,PI)-4.*b.yaw,-1.,1.),0.,w)
        t.view.wake.tick(DT,b,w)
        s.tick(DT,b,w)
        count=maxi(count,s.flying.size())
        panes=panes.max(s.glass)
        # Both panes can saturate on a single crest. Compare exposure over the run.
        wet_seconds+=s.glass*DT
        for plume in s.flying:
            peak=maxf(peak,plume.point.y-w.level)
    for y in range(46,80):
        for x in 32:
            if s.film.get_pixel(x,y).r>0.: cockpit=true
    print(pattern," at ",degrees,"° peak ",peak," m, groups ",count,", glass ",panes,", wet seconds ",wet_seconds,", cockpit ",cockpit)
    check(count>0 and count<=s.CAPACITY,"Bounded spray")
    if pattern==w.Wind.Weather.FAIR:
        check(panes==Vector2.ZERO and s.rain_coat==0.,"Fair weather leaves windows clear")
    elif degrees==180.:
        check(cockpit and panes.x*panes.y>0. and s.rain_coat>0.,"Spray over the roof in a head sea")
    elif degrees==135.:
        check(wet_seconds.y>wet_seconds.x,"Starboard bow takes spray")
    elif degrees==225.:
        check(wet_seconds.x>wet_seconds.y,"Port bow takes spray")
    return peak

func run():
    var t=load("res://trial.tscn").instantiate()
    root.add_child(t)
    t.set_process(false)
    t.set_physics_process(false)
    var s=t.view.spray
    var wx=t.water.Wind.Weather
    var start: int=t.water.clock.utc
    var fair := passage(t,start,wx.FAIR,180.)
    var following := passage(t,start,wx.GALE,0.)
    passage(t,start,wx.GALE,135.)
    passage(t,start,wx.GALE,225.)
    var head := passage(t,start,wx.GALE,180.)
    check(head>1.7 and head>2.*maxf(following,fair),"Hard entries throw water higher")
    t.view.refresh(0.,0.)
    check(t.view.wake.batch.visible_instance_count<t.view.wake.MAX_STAMPS,"Wake has spare capacity")
    check(s.batch.visible_instance_count==s.flying.size() and not s.dirty,"Render consumes wet map and groups")
    t.paused=true
    var saved=[s.flying.size(),s.glass,s.film_peak,s.rain_coat,s.cooldown]
    t._physics_process(DT)
    check(saved==[s.flying.size(),s.glass,s.film_peak,s.rain_coat,s.cooldown],"Pause")
    t.paused=false
    s.weather(300.,0.,1.,6.)
    check(s.film_peak==0. and s.glass==Vector2.ZERO and s.rain_coat==0.,"Drying")
    s.splash(Vector3(0.,0.,1.),.8)
    t.recover()
    t._physics_process(DT)
    t.view.refresh(0.,0.)
    check(s.batch.visible_instance_count==0 and s.film_peak==0.,"Return to berth")
    for shader in [s.finish.shader,s.paint.shader,t.view.squalls.beads.shader,t.view.squalls.streaks.shader]:
        check(not shader.get_shader_uniform_list().is_empty(),"Compile "+shader.resource_path)
    t.queue_free()
    print("Spray failures ",errors)
    quit(errors)
