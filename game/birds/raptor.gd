## A wider hunting range than the feeding cells. One nearby visitor of each
## species at most. Decisions use simulation time and never the telescope.
extends "res://birds/bird.gd"

const SITES := {
    "harrier": [Vector2(3690,2530),Vector2(4350,3020),Vector2(6200,5900)],
    "peregrine": [Vector2(3510,2450),Vector2(2760,2020),Vector2(7600,3190)]
}
const QUARRY := ["knot","starling","blackhead","lapwing"]
var anchor := Vector2.INF
var slot := -1
var active := false
var velocity := Vector3.ZERO
var pitch := 0.
var bank := 0.
var heading := 0.
var route_time := 0.
var air_speed := 0.
var wind := Vector2.ZERO
var sight := 0.
var check_air := 0.
var check_pass := 0.
var quarry
var section := -1
var recovery := 0.

func _init(id: String):
    key = id

func reset():
    active = false
    quarry = null
    slot = -1
    section = -1
    anchor = Vector2.INF

static func watch(id: String,altitude: float) -> String:
    if altitude< -6.: return "Try again in daylight, when the hunting birds are out."
    if id=="harrier": return "Northey   ·   Sweep the glass low along the marsh edge."
    return "Heybridge and Northey   ·   Scan above the flocks."

func conditions(r):
    wind = r.water.air(flat()).limit_length(19.)
    var sky: Dictionary = r.water.sky_at(r.water.clock.utc,flat())
    sight = clampf(sky.visibility*.23,24.,260.)
    check_air = 3.

func visit(r):
    var now: int = r.water.clock.utc
    var window := floori(now/900.)
    var nearest := Vector2.INF
    var weight: float = r.season.weights[key]
    if weight<=0.:
        reset()
        return
    if window==slot and anchor.distance_to(r.centre)<925.: return
    for site in SITES[key]:
        if site.distance_to(r.centre)>850.: continue
        var draw := float(hash([site,window,key])%10000)/10000.
        if draw>=weight*data.density: continue
        # Adjacent occupied windows at the same site are one visit.
        if site==anchor:
            slot = window
            return
        if site.distance_to(r.centre)<nearest.distance_to(r.centre): nearest = site
    reset()
    if nearest==Vector2.INF: return
    anchor = nearest
    slot = window
    identity = "%s/%d/%d"%[key,slot,int(anchor.x)]
    rng.seed = hash(identity)
    phase = rng.randf()*TAU
    route_time = float(now%900)+phase*19.
    active = true
    bank = 0.
    pitch = 0.
    check_pass = 0.
    recovery = 0.
    cooldown = rng.randf_range(4.,11.)
    plumage = data.get("male_form",key) if hash([identity,"sex"])%2==0 else key
    pos = Vector3(anchor.x,0,anchor.y)
    conditions(r)
    if key=="harrier":
        # Run successive strips across the breeze, drifting along the margin.
        heading = wind.angle()+PI*.5 if wind.length()>1. else phase
        pos = strip(r,route_time)
        velocity = (strip(r,route_time+.1)-pos)*10.
        change("quarter",900.)
    else:
        var theta := route_time*.148
        heading = theta+PI*.5
        pos += Vector3(cos(theta)*108.,78.+14.*sin(phase),sin(theta)*108.)
        velocity = Vector3(-sin(theta)*16.,0.,cos(theta)*16.)
        air_speed = 16.
        change("glide",900.)
    previous = pos
    yaw = Vector2(velocity.x,velocity.z).angle()
    last_yaw = yaw

func strip(r,seconds: float) -> Vector3:
    var a := seconds*.079
    var sweep := Vector2((96.+10.*sin(a*.38))*sin(a),27.*sin(a*.33)+27.*cos(a)+6.*sin(2.*a))
    var p := anchor+sweep.rotated(heading)
    var bed := maxf(r.water.level,r.water.bottom(p))
    return Vector3(p.x,bed+3.8+1.2*sin(a*2.6),p.y)

func quarter(r,dt: float):
    var old := strip(r,route_time)
    var dir := strip(r,route_time+.15)-old
    var along := wind.dot(Vector2(dir.x,dir.z).normalized())
    route_time += dt*clampf(1.+along*.045,.62,1.32)
    var next := strip(r,route_time)
    next.y = maxf(move_toward(pos.y,next.y,2.8*dt),maxf(r.water.bottom(Vector2(next.x,next.z)),r.water.level)+1.8)
    velocity = (next-pos)/dt
    pos = next
    var beat := route_time*1.29+phase+sin(route_time*.54)
    var state := "glide" if cos(beat)>.32 and velocity.y<1. else "quarter"
    if state!=action: change(state,900.)

func clear_view(r,to: Vector3) -> bool:
    return pos.distance_squared_to(to)<=sight*sight and (not r.line_of_sight.is_valid() or r.line_of_sight.call(pos,to))

# A fast bird cannot turn on the spot. Wait for a line it can actually fly.
func intercept_cost(point: Vector3) -> float:
    var delta := point-pos
    var range_m := delta.length()
    if range_m<44. or range_m>sight: return INF
    var bearing := Vector2(delta.x,delta.z)
    var turn := absf(angle_difference(heading,bearing.angle()))
    if turn>1.24 or bearing.length()<28.*turn: return INF
    return range_m+55.*turn

func choose(r,flights):
    var best := INF
    quarry = null
    section = -1
    for batch in flights.values():
        var f = batch.flight
        for i in range(0,f.sections,4):
            if f.spread[i]==Vector3.ZERO: continue
            var point: Vector3 = f.frames[i].origin
            var cost := intercept_cost(point)
            if cost<best and clear_view(r,point):
                quarry = f
                section = i
                best = cost
    for b in r.birds:
        if b.key not in QUARRY or b.retiring or b.dormant: continue
        var cost := intercept_cost(b.pos)
        if cost<best and clear_view(r,b.pos):
            quarry = b
            section = -1
            best = cost
    if quarry==null:
        cooldown = 2.
        return
    var point := mark(r)
    var steep := pos.y-point.y>42. and (pos.y-point.y)>pos.distance_to(point)*.38
    change("stoop" if steep else "pursue",10.)

func mark(r) -> Vector3:
    if section>=0:
        if section>=quarry.sections or quarry.spread[section]==Vector3.ZERO: return Vector3.INF
        return quarry.frames[section].origin
    if quarry.dormant or quarry.retiring or not r.birds.has(quarry): return Vector3.INF
    return quarry.pos

func falcon(r,flights,dt: float):
    cooldown -= dt
    recovery -= dt
    if quarry==null and cooldown<=0.: choose(r,flights)
    var aim := Vector3.ZERO
    if quarry!=null:
        var target := mark(r)
        if not target.is_finite() or age>=duration or pos.distance_to(target)<11. or not clear_view(r,target):
            quarry = null
            section = -1
            cooldown = rng.randf_range(40.,95.)
            recovery = 3.
            change("glide",900.)
        else:
            # Aim a little ahead, then pull out even on a missed pass.
            var lead: Vector3 = quarry.frames[section].basis.x*7. if section>=0 and quarry.spread[section].y>0. else Vector3.ZERO
            if section<0: lead = ((quarry.pos-quarry.previous)*6.).limit_length(9.)
            aim = target+lead+Vector3.UP*3.-pos
            if action=="stoop" and aim.y>-12.:
                change("pursue",minf(4.,duration-age))
    if quarry==null:
        var radial := flat()-anchor
        var tangent := radial.normalized().rotated(PI*.5)
        var turn := tangent*36.+radial.normalized()*(106.-radial.length())
        aim = Vector3(turn.x,80.+16.*sin(route_time*.073)-pos.y,turn.y)
        if recovery>0.: aim = Vector3(velocity.x,11.,velocity.z)
    var fast := action=="stoop" and pitch<-.28
    var goal_speed := 36. if fast else (23. if action=="pursue" else 16.)
    air_speed = move_toward(air_speed,goal_speed,dt*(7. if fast else 5.))
    var horizontal := Vector2(aim.x,aim.z)
    var desired := horizontal.angle()
    heading = rotate_toward(heading,desired,dt*clampf(19./air_speed,.45,1.1))
    var slope := clampf(atan2(aim.y,horizontal.length()),-1.35,.34)
    if absf(angle_difference(heading,desired))>.64 and slope<0.: slope = -.14
    pitch = move_toward(pitch,slope,dt*.95)
    var travel := Vector2.from_angle(heading)*cos(pitch)*air_speed+wind*.30
    velocity = Vector3(travel.x,air_speed*sin(pitch),travel.y)
    pos += velocity*dt
    var floor_y := maxf(r.water.level,r.water.bottom(flat()))+3.
    if pos.y<floor_y:
        pos.y = floor_y
        pitch = maxf(0.,pitch)
        velocity.y = (pos.y-previous.y)/dt
    route_time += dt

func approaching(point: Vector3,limit: float) -> bool:
    var diff := point-pos
    if diff.length_squared()>limit*limit: return false
    return diff.length()<limit*.36 or velocity.normalized().dot(diff.normalized())>.35

func disturb(r,flights):
    var falcon_pass := key=="peregrine"
    if falcon_pass and action not in ["stoop","pursue"]: return
    var radius := 62. if falcon_pass else 29.
    for b in r.birds:
        if b.dormant or b.retiring or b.cooldown>0. or b.action in ["fly","dive","bank","display"]: continue
        var wary: bool = b.data.has("vigilance") and b.action in ["graze","walk"]
        if not wary and b.key not in QUARRY and b.key not in ["pintail","shelduck","mallard","oystercatcher","curlew"]: continue
        if not approaching(b.pos,radius) or not clear_view(r,b.pos+Vector3.UP*.1): continue
        if wary:
            b.change("watch",2.8)
            b.yaw = (flat()-b.flat()).angle()
            b.next_scan = 5.
            b.cooldown = 8.
        else:
            b.depart(r,true,flat())
    for batch in flights.values():
        var f = batch.flight
        if f.sections==0 or f.seconds<f.last_alarm+26.: continue
        for i in f.sections:
            if f.spread[i]==Vector3.ZERO: continue
            var spot: Vector3 = f.frames[i].origin
            if not falcon_pass and f.spread[i].y>0.: continue
            if approaching(spot,radius) and clear_view(r,spot):
                f.alarm(spot,velocity,not falcon_pass)
                break

func tick(r,flights,dt: float):
    previous = pos
    last_yaw = yaw
    age += dt
    check_air -= dt
    if check_air<=0.: conditions(r)
    if key=="harrier": quarter(r,dt)
    else: falcon(r,flights,dt)
    yaw = Vector2(velocity.x,velocity.z).angle()
    bank = move_toward(bank,clampf(angle_difference(last_yaw,yaw)*9.,-.94,.94),dt*2.4)
    check_pass -= dt
    if check_pass<=0.:
        disturb(r,flights)
        check_pass = .2
