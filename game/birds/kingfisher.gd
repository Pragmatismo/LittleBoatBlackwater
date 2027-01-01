## A single adult visits a short stretch of sheltered bank. Movement stays on
## the fixed wildlife clock. The telescope and sound mixer only observe it.
extends "res://birds/bird.gd"

const FOOT := .035
var beat: String
var stations: Array
var station := 0
var active := false
var tilt := 0.
var day := -1
var draw := 1.
var next_check := 0.
var pipe := Vector2.INF
var landing := ""
var aim := Vector3.ZERO
var leaving := false

func _init(name: String,places: Array,profile: Dictionary):
    key = "kingfisher"
    beat = name
    stations = places
    data = profile

func reset():
    active = false
    pipe = Vector2.INF
    next_check = 0.
    day = -1
    ring_time = 99.
    action = ""

func strike_point(i: int) -> Vector3:
    return stations[i].tip+stations[i].out*1.35

func usable(r,i: int) -> bool:
    var tip: Vector3 = stations[i].tip
    var height: float = tip.y-r.water.level
    if height<.85 or height>3.05: return false
    var point := strike_point(i)
    var p := Vector2(point.x,point.z)
    if r.depth(p)<.32 or r.water.margin.blocks(p): return false
    point.y = r.water.level+.06
    return not r.line_of_sight.is_valid() or r.line_of_sight.call(tip,point)

func hint(r) -> String:
    if r.water.clock.sun.altitude< -6.: return "Return in daylight to watch the shallows."
    for i in stations.size():
        if usable(r,i): return "Hythe   ·   Scan the bare twigs opposite the quay."
    return "Hythe   ·   Try the branches at another state of tide."

func alternative(r,exclude: int) -> int:
    for j in stations.size():
        var i := (exclude+1+j)%stations.size()
        if i==exclude: continue
        var p: Vector3 = stations[i].tip
        if Vector2(p.x,p.z).distance_to(r.centre)<data.flush+5.: continue
        if usable(r,i): return i
    return -1

func visit(r):
    var p: Vector3 = stations[0].tip
    if Vector2(p.x,p.z).distance_squared_to(r.centre)>320.*320.:
        if active: reset()
        return
    var today: int = r.water.clock.date.midnight
    if day!=today:
        reset()
        day = today
        identity = "kingfisher/%s/%d"%[beat,day]
        draw = float(hash([beat,day,r.WORLD_SEED])%10000)/10000.
        plumage = data.male_form if hash([identity,"sex"])%2==0 else key
        rng.seed = hash(identity)
        phase = rng.randf()*TAU
    leaving = draw>=r.season.weights[key]*data.density
    if leaving or active or next_check>r.clock: return
    var arriving := next_check>0.
    next_check = r.clock+5.
    station = alternative(r,-1)
    if station<0: return
    active = true
    ring_time = 99.
    action = ""
    settle()
    if arriving:
        # Fly back in along the bank when water returns or the boat moves on.
        var target: Vector3 = pos
        pos = stations[(station+1)%stations.size()].tip+Vector3.UP*.32
        pipe = flat()
        flit(target,"perch")
    last_yaw = yaw
    previous = pos

func settle():
    post = stations[station].tip
    pos = post+Vector3.UP*FOOT
    aim = strike_point(station)
    yaw = Vector2(aim.x-pos.x,aim.z-pos.z).angle()
    tilt = 0.
    var pause := rng.randf_range(3.,9.)
    if action=="fly": pause += rng.randf_range(3.,25.)
    change("perch",pause)

func move_on(r):
    var i := alternative(r,station) if not leaving else -1
    pipe = flat()
    if i>=0:
        station = i
        flit(stations[i].tip+Vector3.UP*FOOT,"perch")
    else:
        # Leave along the bank if all the fishing places have dried or flooded.
        var delta: Vector3 = stations[1].tip-stations[0].tip
        delta.y = 0.
        if delta.dot(pos-Vector3(r.centre.x,pos.y,r.centre.y))<0.: delta = -delta
        flit(pos+delta.normalized()*95.,"leave")

func flit(to: Vector3,end: String):
    landing = end
    goal = to
    yaw = Vector2(to.x-pos.x,to.z-pos.z).angle()
    change("fly",maxf(.48,pos.distance_to(to)/data.cruise))

func plunge(r):
    goal = aim
    goal.y = r.water.level-.16
    yaw = Vector2(goal.x-pos.x,goal.z-pos.z).angle()
    change("plunge",.5)

func tick(r,dt: float):
    previous = pos
    last_yaw = yaw
    age += dt
    ring_time += dt
    var t := clampf(age/duration,0.,1.)
    match action:
        "perch","watch":
            if leaving or flat().distance_to(r.centre)<data.flush or not usable(r,station):
                move_on(r)
            elif t>=1.:
                if action=="perch":
                    change("watch",rng.randf_range(4.,12.))
                elif rng.randf()<.23:
                    move_on(r)
                elif rng.randf()<.28:
                    # Move out over the strike point before hovering.
                    flit(Vector3(aim.x,r.water.level+1.53,aim.z)-stations[station].out*.24,"hover")
                else:
                    plunge(r)
        "hover":
            pos.y = start_pos.y+.023*sin(age*10.)
            if leaving or flat().distance_to(r.centre)<data.flush or not usable(r,station):
                move_on(r)
            elif t>=1.: plunge(r)
        "plunge":
            pos = start_pos.lerp(goal,t)
            pos.y = lerpf(start_pos.y,goal.y,t*(.45+.55*t))
            tilt = atan2(pos.y-previous.y,Vector2(pos.x-previous.x,pos.z-previous.z).length())
            if t>=1.:
                splash(r,.38)
                flit(post+Vector3.UP*FOOT,"perch")
        "fly":
            pos = start_pos.lerp(goal,t)
            if start_pos.distance_to(goal)>5.:
                var low: float = maxf(r.water.level,r.water.bottom(flat()))+.45
                var run := smoothstep(0.,.16,t)*(1.-smoothstep(.82,1.,t))
                pos.y = maxf(low,lerpf(pos.y,low,run))
            else:
                pos.y += .38*sin(PI*t)
            tilt = atan2(pos.y-previous.y,Vector2(pos.x-previous.x,pos.z-previous.z).length())
            if t>=1.:
                if landing=="leave":
                    active = false
                    next_check = r.clock+90.
                elif landing=="hover": change("hover",rng.randf_range(1.2,2.7))
                else: settle()
