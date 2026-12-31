## Run from the repo root with godot --headless --path game --script ../lab/aquarius/trials.gd
extends SceneTree
const Drive = preload("res://drive.gd")
const DT := 1./60.
const POWERS := [.1,.2,.4,.6,.8,1.]
const OUT := "res://binder/records.json"

# A local test basin, x east, y south. Drive deliberately bypasses the
# wave integrator for test tanks. No tide, wind, sunlight, bank or traffic.
class Basin:
    var limits := Rect2(-1000,-1000,2000,2000)
    var regional := false
    var maldon := false
    var level := 0.
    func bottom(_p): return -5.
    func depth(_p): return 5.
    func air(_p): return Vector2.ZERO
    func flow(_p): return Vector2.ZERO
    func panel_fraction(_p): return 0.

var water := Basin.new()
var failed := false

func boat(id: String, speed: float) -> Drive:
    var d := Drive.new()
    d.fit(id,water)
    d.moored=false
    d.position=Vector2.ZERO
    d.angle=-PI/2
    d.velocity=d.bow()*speed
    d.wh=d.capacity
    return d

func turn(id: String) -> Dictionary:
    var d := boat(id,2.)
    d.lever=.72
    var trace := [[0,0]]
    var angle := 0.
    var result := {}
    for i in range(1,3601):
        var p := d.position
        var old := angle
        d.tick(DT,1.,0.,water)
        angle+=d.yaw*DT
        if i%30==0: trace.append([roundi(d.position.x*100),roundi(-d.position.y*100)])
        for mark in [PI*.5,PI,TAU]:
            if old<mark and angle>=mark:
                var t := inverse_lerp(old,angle,mark)
                var q := p.lerp(d.position,t)
                if mark==PI*.5: result.advance=snappedf(-q.y,.01)
                elif mark==PI: result.diameter=snappedf(q.x,.01)
                else:
                    result.seconds=snappedf((i-1+t)*DT,.01)
                    trace.append([roundi(q.x*100),roundi(-q.y*100)])
                    result.cm=trace
                    return result
    failed=true
    push_error(id+" did not complete a turn")
    return result

func stop(id: String,lever: float) -> Array:
    var d := boat(id,2.)
    d.lever=lever
    for i in range(1,9001):
        d.tick(DT,0.,0.,water)
        if d.velocity.length()<=.2: return [snappedf(-d.position.y,.01),snappedf(i*DT,.01)]
    failed=true
    return []

func sweep(id: String) -> Array:
    var runs := []
    for lever in POWERS:
        var d := boat(id,0.)
        d.lever=lever
        for i in 3600: d.tick(DT,0.,0.,water)
        var knots := d.velocity.length()*Drive.KNOTS
        var hours := .8*d.capacity/-d.net
        runs.append([roundi(d.motor),snappedf(knots,.001),snappedf(hours,.001),snappedf(hours*knots,.01)])
    return runs

# Same regular-wave tow as game/tests/hull_test.gd. Remove equilibrium
# and the steady speed term before integrating the angular response.
func tow(id: String,degrees: float) -> float:
    var d := boat(id,2.)
    var k := Vector2.from_angle(deg_to_rad(degrees))*(TAU/10.)
    var omega := Drive.Waterway.Waves.intrinsic(k.length(),5.)
    var modes := PackedVector4Array([Vector4(k.x,k.y,.18,0.)])
    var total := 0.
    for i in 2700:
        modes[0].w=(k.x*2.-omega)*i*DT
        d.hull.sample(modes,1,Vector2.RIGHT)
        d.hull.step(DT,d.mass,2.,0.,0.)
        if i>=300:
            var motion := d.hull.pose-d.hull.rest
            var a := motion.z if degrees==90. else motion.y+.024
            total+=a*a
    return snappedf(rad_to_deg(sqrt(total/2400.)),.01)

func _initialize():
    var source: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://")+"../lab/aquarius/aquarius.json"))
    var out := {"runs":{},"electrical":source.electrical,"inventory":source.components,"changes":source.cases}
    for id in Drive.A1.PRESETS:
        var r := turn(id)
        r.reverse=stop(id,-.55)
        r.coast=stop(id,0.)
        r.power=sweep(id)
        r.pitch=tow(id,180.)
        r.roll=tow(id,90.)
        out.runs[id]=r
        print(id,"  90/180/time ",[r.advance,r.diameter,r.seconds],"  stop ",r.reverse,"  coast ",r.coast)
    if failed: quit(1)
    else:
        var text := JSON.stringify(out,"",true)+"\n"
        if "--check" in OS.get_cmdline_user_args():
            quit(0 if text==FileAccess.get_file_as_string(OUT) else 1)
        else:
            var file := FileAccess.open(OUT,FileAccess.WRITE)
            file.store_string(text)
            file.close()
            quit(0)
