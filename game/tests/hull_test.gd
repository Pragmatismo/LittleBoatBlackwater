extends SceneTree

const Drive = preload("res://drive.gd")
const Motion = preload("res://hull_motion.gd")
const Waterway = preload("res://waterway.gd")
const DT := 1./60.
var errors := 0

func check(ok: bool,reason: String):
    if not ok:
        if errors<10: push_error(reason)
        errors+=1

# A single train with no gusts or tidal flow. Tow the hull at a prescribed
# speed through an identical wave from different relative bearings.
func tow(degrees: float,speed: float,dt:=DT):
    var h := Motion.new(Drive.MASS)
    var mass := Drive.MASS
    if "--a1" in OS.get_cmdline_user_args():
        h=Drive.A1.new("solo")
        mass=Drive.A1.Data.CASES.solo.mass
    var k := Vector2.from_angle(deg_to_rad(degrees))*(TAU/10.)
    var omega := Waterway.Waves.intrinsic(k.length(),5.)
    var modes := PackedVector4Array([Vector4(k.x,k.y,.18,0.)])
    var sum := Vector3.ZERO
    var loads := Vector3.ZERO
    var drag := 0.
    var count := 0
    for i in roundi(45./dt):
        modes[0].w=(k.x*speed-omega)*i*dt
        h.sample(modes,1,Vector2.RIGHT)
        h.step(dt,mass,speed,0.,0.)
        if i*dt<5.: continue
        var angle := h.pose-h.rest+Vector3(0,.012*speed,0)
        sum+=angle*angle
        loads+=h.load*h.load
        drag+=h.resistance
        count+=1
    sum/=count
    loads/=count
    var result := [sqrt(sum.x),rad_to_deg(sqrt(sum.y)),rad_to_deg(sqrt(sum.z)),drag/count,sqrt(loads.z)]
    print("Travel %d°, tow %.1f m/s  RMS heave %.3f m, pitch %.2f°, roll %.2f°, mean drag %.1f N, RMS yaw moment %.1f Nm"%([degrees,speed]+result))
    return result

func hydrostatics():
    var h := Motion.new(Drive.MASS)
    print("Waterplane ",h.moments," centre from origin ",h.centre)
    check(h.strips.size()==9 and h.centre<0. and h.moments.x>10.,"Tapered waterplane")
    var volume := 0.
    for s in h.strips:
        volume-=2.*s.volume(s.bottom)
        check(s.volume(0.)==0. and is_equal_approx(s.volume(-1.),s.volume(-.66)),"Dry limit")
        for i in range(-66,51):
            check(s.volume(i*.01)<s.volume((i+1)*.01),"Positive incremental lift")
    print("Estimated shell volume below datum ",volume," m³")
    h.step(DT,Drive.MASS,0.,0.,0.)
    check(h.pose==Vector3.ZERO and h.load==Vector3.ZERO,"Zero datum")
    h.pose=Vector3(.12,-.067,.08)
    for i in 600: h.step(DT,Drive.MASS,0.,0.,0.)
    check(h.pose.length()<.0001 and h.rate.length()<.0001,"Free decay")
    for i in 300: h.step(DT,Drive.MASS,0.,0.,1200.)
    check(h.pose.z<-.01,"Wind from port heels starboard")
    h.reset()
    for i in h.strips.size():
        var s=h.strips[i]
        var middle: float=.05+.022*(s.x-h.centre)
        h.surface[i]=Vector2(middle-.04*s.y,middle+.04*s.y)
    h.step(0.,Drive.MASS,0.,0.,0.)
    check(h.pose.distance_to(Vector3(.05,.022,.04))<.0001,"Fit inclined waterplane")
    check(h.load.x<0 and h.load.y<0 and absf(h.load.z)<.01,"Downhill acceleration, no twist")
    h.reset()
    h.ready=true
    h.surface.fill(Vector2.ZERO)
    h.surface[1]=Vector2(.14,.14)
    h.step(DT,Drive.MASS,0.,0.,0.)
    check(h.rate.y>0 and is_zero_approx(h.rate.z),"Bow rises")
    h.reset()
    h.ready=true
    h.surface.fill(Vector2.ZERO)
    h.surface[7]=Vector2(.14,.14)
    h.step(DT,Drive.MASS,0.,0.,0.)
    check(h.rate.y<0 and is_zero_approx(h.rate.z),"Stern rises")

func trial():
    var w := Waterway.new(false,true)
    var b := Drive.new()
    if "--a1" in OS.get_cmdline_user_args(): b.fit("solo",w)
    var p := Vector2(7600,3600)
    var start: int=w.clock.utc
    w.wind.weather.set_pattern(w.Wind.Weather.GALE,308,start)
    w.advance(10800.)
    b.position=p
    var peak := Vector3.ZERO
    for i in 600:
        w.advance(DT)
        b.tick(DT,0.,0.,w)
        peak=peak.max(b.hull.pose.abs())
    print("Osea tied peak ",peak," Hs ",b.sea.state.hs)
    check(b.position==p and b.velocity==Vector2.ZERO and peak.z>.005,"Moored motion without drift")
    b.moored=false
    b.lever=1.
    var drag := 0.
    var run := Time.get_ticks_usec()
    for i in 3600:
        w.advance(DT)
        b.tick(DT,clampf(-3.*b.angle-4.*b.yaw,-1.,1.),0.,w)
        check(b.hull.pose.is_finite() and b.velocity.is_finite() and b.hull.rate.is_finite(),"Stable in storm")
        drag+=b.hull.resistance
        peak=peak.max(b.hull.pose.abs())
    print("Force 9, peak ",peak," drag ",drag/3600," mean tick us ",(Time.get_ticks_usec()-run)/3600.)
    check(drag>1. and peak.x>.02 and peak.y>.01 and b.position.distance_to(p)>20,"Under way in waves")
    w.advance(1800.)
    b.tick(0.,0.,0.,w)
    check(b.hull.entry==Vector2.ZERO and b.hull.resistance==0. and b.hull.rate==Vector3.ZERO,"Wait clears history")
    b.position=Vector2(5000,500)
    check(w.depth(b.position)<Drive.DRAUGHT,"Dry test point")
    b.tick(DT,0.,0.,w)
    check(b.grounded and b.hull.pose==b.hull.rest and b.hull.load==Vector3.ZERO,"Grounding")

func _initialize():
    hydrostatics()
    var head=tow(180.,2.)
    var beam=tow(90.,2.)
    var following=tow(0.,2.)
    var slow=tow(180.,.6)
    var port=tow(-45.,2.)
    var starboard=tow(45.,2.)
    var finer=tow(90.,2.,DT*.5)
    check(head[1]>beam[1] and beam[2]>head[2] and head[2]<.01,"Head pitch and beam roll")
    check(head[3]>following[3] and head[3]>slow[3],"Head sea costs more, slowing helps")
    check(port[4]>10. and absf(port[4]-starboard[4])<.01,"Quartering symmetry")
    check(absf(beam[2]-finer[2])<.15,"Roll converges at 60 Hz")
    trial()
    playback.call_deferred()

func playback():
    var t=load("res://trial.tscn").instantiate()
    root.add_child(t)
    t.set_process(false)
    t.set_physics_process(false)
    var w=t.water
    var b=t.craft
    var base: int=w.clock.utc
    w.wind.weather.set_pattern(w.Wind.Weather.GALE,308,base)
    var results=[]
    for speed in [1,24]:
        w.clock.set_date(base+10800)
        w.advance(0.)
        b.berth(w)
        b.position=Vector2(7600,3600)
        b.moored=false
        b.angle=2.3
        b.lever=1.
        t.time_scale=speed
        t.sync_date()
        for i in (480/speed):
            t._physics_process(1./60.)
            if i%6==0: t.view.refresh(1./60.,speed/60.)
        t.view.refresh(0.,0.)
        var end=[b.position,b.velocity,b.angle,b.hull.pose,b.hull.rate,b.hull.resistance]
        results.append(end)
        t.paused=true
        for i in 12:
            t._physics_process(1./60.)
            t._process(.015)
        check(end==[b.position,b.velocity,b.angle,b.hull.pose,b.hull.rate,b.hull.resistance],"Pause freezes response")
        t.paused=false
    check(results[0]==results[1],"1x and 24x match after eight seconds at full power")
    t.queue_free()
    print("Hull failures ",errors)
    quit(errors)
