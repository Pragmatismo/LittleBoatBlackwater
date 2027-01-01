## Test craft. Horizontal metres: +X east and +Y south (Godot world +Z).
## Angle zero faces east, positive clockwise. All internal units SI except Wh.
extends RefCounted

const HOME = Vector2(-260,1)
const PIER = Rect2(-271,4,22,3)
const DRAUGHT = 0.70
const CAPACITY = 5120.0
const MASS = 1120.0
const HELM_DEGREES := 32.
const MAX_W = 3000.0
const PANEL_W = 400.0
const SHORE_W = 1000.0
const HOTEL_W = 28.0
const KNOTS = 1.943844
const Waterway = preload("res://waterway.gd")
var sea := preload("res://view/wind_sea.gd").new()
var hull := preload("res://hull_motion.gd").new(MASS)
const A1 = preload("res://a1.gd")
var a1: A1
var profile := "original"
var mass := MASS
var capacity := CAPACITY
var drag_scale := 1.
var home := HOME
var position := HOME
var velocity := Vector2.ZERO
var current := Vector2.ZERO
var air := Vector2.ZERO
var apparent: Vector2:
    get: return air-velocity
# Effective areas (Cd × m²), estimated for the cabin and hull above water.
const END_AREA := 2.45
const BEAM_AREA := 8.2
const AIR_DENSITY := 1.225
const PRESSURE_ARM := .42 # exposed cabin forward of lateral resistance
const YAW_INERTIA := MASS*(7.3*7.3+2.56*2.56)/12.

var angle := 0.0
var yaw := 0.0
var helm := 0.0
var lever := 0.0
var motor := 0.0
var pv := preload("res://solar.gd").new()
var solar := 0.0
var net := 0.0
var wh := 0.78*CAPACITY
var clearance := 0.0
var moored := true
var grounded := false
var contact := ""
var stw := 0.0

func bow() -> Vector2:
    return Vector2.from_angle(angle)

func fit(key: String,water,skipper:=A1.Data.HELM):
    if key==profile or not A1.PRESETS.has(key): return
    if (profile=="second_pack")!=(key=="second_pack"): pv.reset_log()
    var charge := wh/capacity
    profile=key
    capacity=CAPACITY*(2. if key=="second_pack" else 1.)
    wh=charge*capacity
    if key=="original":
        a1=null
        mass=MASS
        hull=preload("res://hull_motion.gd").new(mass)
        drag_scale=1.
    else:
        var previous := a1
        a1=A1.new(key)
        hull=a1
        mass=a1.data.mass
        a1.move_skipper(skipper)
        hull.reset()
        if previous and previous.ready:
            # Carry the current motion across a load transfer. Translate the
            # heave reference to the new centre of flotation without a jump.
            hull.pose=Vector3(previous.height()+hull.centre*sin(previous.pose.y),previous.pose.y,previous.pose.z)
            hull.rate=previous.rate
            hull.ready=true
            hull.resistance=previous.resistance
            hull.last_bow=previous.last_bow+previous.shoulder_height(previous.pose-previous.rest)-a1.shoulder_height(hull.pose-hull.rest)
        drag_scale=pow(mass/A1.Data.CASES.solo.mass,2./3.)
    clearance=gap(water,position)
    grounded=not moored and clearance<0.
    if clearance<0.: hull.reset()
    if grounded: stop()
    contact=""

func gap(water,p: Vector2) -> float:
    if a1: return a1.clearance_at(water,p,bow(),true)
    return water.depth(p)-DRAUGHT

func point_name() -> String:
    return a1.limiting if a1 else "keel"

func beam_area() -> float:
    return BEAM_AREA*a1.wind_scale if a1 else BEAM_AREA

func berth(water):
    hull.reset()
    sea.last=-1.
    moored = true
    home = water.Town.HOME if water.maldon else HOME
    position = home
    angle = -PI+.07 if water.maldon else 0.
    if water.regional:
        home = water.Region.BERTHS[water.margin.berth]
        position = home
        angle = water.Region.HEADINGS[water.margin.berth]
    stop()
    grounded = false
    clearance = gap(water,position)
    current = water.flow(position)
    air = water.air(position)

func stop():
    velocity = Vector2.ZERO
    yaw = 0
    helm = 0
    lever = 0
    motor = 0
    stw = 0

func can_moor() -> bool:
    return position.distance_to(home)<10 and velocity.length()<0.65

func charge(seconds: float,water):
    if not water is Waterway:
        energy(seconds,0.) # dark flat-water test tank
        return
    pv.measure(water,self,seconds==0.)
    energy(seconds,pv.watts)

func energy(seconds: float, panel_watts: float):
    solar = panel_watts
    var load := HOTEL_W+motor
    var supply := solar+(SHORE_W if moored else 0.0)
    net = (supply-load)*(0.93 if supply>load else 1.0)
    var old := wh
    wh = clampf(wh+net*seconds/3600.0,0,capacity)
    var used := minf(solar,load+maxf(0.,capacity-old)*3600./(.93*maxf(seconds,.000001)))
    pv.record(seconds,solar,used,wh-old)
    if seconds>0. and (wh==capacity or wh==0.):
        net = (wh-old)*3600/seconds
    elif (wh==capacity and net>0.) or (wh==0. and net<0.):
        net=0.

# Signed angle from bow to track through the water. Only meaningful ahead.
func leeway():
    var through := velocity-current
    if moored or grounded or through.dot(bow())<.20: return null
    return rad_to_deg(bow().angle_to(through))

func sample_hull(water,dt: float):
    if not water is Waterway: return # flat-water test tank
    var now: float=water.clock.utc+water.clock.fraction
    var jump := sea.last<0. or now<sea.last or now-sea.last>.2 or position.distance_squared_to(sea.previous)>900.
    sea.update(water,position)
    if grounded or clearance<0. or dt>.1:
        hull.reset()
        return
    if jump: hull.reset()
    var f := bow()
    var side_force := .5*AIR_DENSITY*beam_area()*apparent.length()*f.cross(apparent)
    var forward := 0. if moored else (velocity-current).dot(f)
    hull.sample(sea.packed,sea.count,f)
    hull.step(dt,mass,forward,yaw,side_force)

func tick(dt: float, steer: float, throttle: float, water):
    current = water.flow(position)
    air = water.air(position)
    clearance = gap(water,position)
    contact = ""
    if moored or clearance<0:
        stop()
        grounded = not moored
        if dt>.1: hull.reset()
        else: sample_hull(water,dt)
        charge(dt,water)
        return
    grounded = false
    sample_hull(water,dt)
    helm = move_toward(helm,steer,dt*2.25)
    lever = clampf(lever+throttle*dt*0.56,-0.62,1.0)
    if wh<=0:
        lever = 0
    motor = minf(absf(lever)*MAX_W,wh*3600.0/maxf(dt,.001))
    charge(dt,water)
    var f := bow()
    var side := Vector2(-f.y,f.x)
    var relative := velocity-current
    var along := relative.dot(f)
    var across := relative.dot(side)
    # Propeller thrust is bounded at bollard pull and by available shaft power.
    var thrust := signf(lever)*minf(940.0*pow(absf(lever),0.71),motor*(.45 if a1 else .54)/maxf(0.45,absf(along)))
    var shallow := 1.0+0.4*clampf(1.0-clearance,0,1)
    var resistance := along*(28+absf(along)*60+pow(absf(along),3)*6)*shallow*drag_scale
    var lateral := -across*(640+700*absf(across))*(a1.depth_scale if a1 else 1.)
    var turn := helm*(0.103*along+0.053*thrust/940.0)
    # Resolve air drag separately from underwater resistance. The bow
    # pays off downwind. Flow past the hull damps that response under way.
    var scale := .5*AIR_DENSITY*apparent.length()
    var wind_along := scale*END_AREA*(a1.wind_scale if a1 else 1.)*apparent.dot(f)
    var wind_across := scale*beam_area()*apparent.dot(side)
    var yaw_damping := .78+.60*absf(along)
    var inertia := a1.yaw_inertia if a1 else YAW_INERTIA
    var wind_turn := wind_across*PRESSURE_ARM/(inertia*yaw_damping)
    var wave_turn := hull.load.z/(inertia*1.6)
    yaw += (turn+wind_turn+wave_turn-yaw)*(1-exp(-1.6*dt*YAW_INERTIA/inertia))
    var previous_angle := angle
    var previous_point := point_name()
    angle = wrapf(angle+yaw*dt,-PI,PI)
    velocity += (f*(thrust-resistance+wind_along+hull.load.x)+side*(lateral+wind_across+hull.load.y))*dt/mass
    var candidate := position+velocity*dt
    if not water.limits.has_point(candidate):
        contact = "Trial boundary"
    elif (water.maldon or water.regional) and water.margin.blocks(candidate):
        contact = "Heybridge Sea Lock" if water.regional and water.margin.lock_contact(candidate) else "Moored craft"
    elif not water.regional and not water.maldon and (PIER.grow(1.25).has_point(candidate) or Rect2(-263,5,5,50).has_point(candidate)):
        contact = "Pontoon"
    else:
        var at_end := gap(water,candidate)
        if at_end<0.:
            contact = point_name().capitalize()+" touching"
            if a1 and a1.limiting in ["keel","chine"]: contact="Hull on mud"
        elif a1:
            clearance=at_end
    if contact!="":
        if a1:
            angle=previous_angle
            yaw=0.
            a1.limiting=previous_point
        velocity = Vector2.ZERO
        lever = 0
        motor = 0
    else:
        position = candidate
    stw = (velocity-current).length()
