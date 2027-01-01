## A flight consists of neighbouring sections moving along a common turning path.
## The two clocks deliberately meet only at the draw boundary. All times in seconds.
extends RefCounted
const SkyTime = preload("res://almanac/sky.gd")
const SECTION := 24
const LIMIT := 64
const RANGE := 1850.
const SITES := {
    "knot": [Vector2(3490,2440),Vector2(3650,2450),Vector2(3820,2700)],
    "starling": [Vector2(2760,2020),Vector2(3140,1710),Vector2(2840,1930)]
}
# The bird calendar covers individual encounters. These are separate, illustrative
# weights for a substantial communal flight at these particular sites.
const GATHER := {
    "knot":[1.,1.,.42,0.,0.,0.,0.,0.,0.,.16,.72,1.],
    "starling":[1.,.82,.26,0.,0.,0.,0.,0.,.15,.56,1.,1.]
}
var key: String
var centre: Vector2
var launch: Vector2
var refuge: Vector2
var shelf: float
var day := -1
var sunset := 0.
var dusk := 0.
var strength := 0.
var stage := ""
var phase := 0.
var seconds := 0.
var sections := 0
var frames: Array[Transform3D] = []
var last_alarm := -INF
var strike := Vector3.ZERO
var across := Vector3.ZERO
var reacting := PackedByteArray()
var onset := PackedFloat32Array()
var flank := PackedFloat32Array()
var grounded := PackedByteArray()
var spread := PackedVector3Array()
var footings := PackedVector3Array()
var ledges := PackedVector3Array()
var delay := PackedFloat32Array()
var rhythm := PackedFloat32Array()

func _init(id: String, water):
    key = id
    reacting.resize(LIMIT)
    onset.resize(LIMIT)
    flank.resize(LIMIT)
    grounded.resize(LIMIT)
    centre = SITES[id][0]
    launch = SITES[id][1]
    refuge = SITES[id][2]
    var rng := RandomNumberGenerator.new()
    rng.seed = hash(["blackwater",id])
    var heights := PackedFloat32Array()
    for i in LIMIT:
        # Scatter groups across the tidal shelf or the final patch of cover.
        var delta := Vector2.from_angle(i*2.399963)*sqrt(float(i))
        var mud := launch+delta*Vector2(.68,2.2)
        var dry := refuge+delta*1.7
        var h: float = water.bottom(mud)
        heights.append(h)
        ledges.append(Vector3(mud.x,h+.095,mud.y))
        footings.append(Vector3(dry.x,water.bottom(dry)+.095,dry.y))
        delay.append(rng.randf_range(-1.,1.))
        rhythm.append(rng.randf_range(0.,TAU))
        frames.append(Transform3D.IDENTITY)
        spread.append(Vector3.ZERO)
    heights.sort()
    # Leave just before the upper feeding ledge floods. Use the lower
    # quartile so the last birds still have time to lift off.
    shelf = heights[LIMIT/4]
    if key=="knot":
        # Follow the contour inland a few metres where a section would have
        # been submerged before its neighbours began to lift.
        for i in LIMIT:
            var point := ledges[i]
            for step in 24:
                if point.y>=shelf+.095: break
                point.z += 1.
                point.y = water.bottom(Vector2(point.x,point.z))+.095
            ledges[i] = point

static func evening_peak(set_time: float,cover: float) -> float:
    return set_time-360.-480.*clampf(cover,0.,1.)

func season(clock):
    var date: Dictionary = clock.date
    if day==date.midnight: return
    day = date.midnight
    var month: int = date.month-1
    var fraction: float = (date.day-.5)/SkyTime.last_day(date.year,date.month)-.5
    var other := posmod(month+int(signf(fraction)),12)
    var window: Array = GATHER[key]
    strength = lerpf(window[month],window[other],absf(fraction))
    if key=="starling":
        sunset = SkyTime.from_wall(day+roundi(SkyTime.boundaries(day)[4]*60.))

# Pure decisions also support the Companion, tests and future mission planning.
static func gathering_size(flooded: float, scale: float) -> float:
    return scale*smoothstep(.95,2.23,flooded)

func tide(level: float, rate: float, flooded: float, scale: float):
    sections = 0
    stage = ""
    if scale<.10: return
    if level<shelf-.24: return
    # A small flood may shift birds along the shore without a mass flight.
    var size := gathering_size(flooded,scale)
    if size<.065: return
    sections = clampi(roundi(size*LIMIT),3,LIMIT)
    var retreat := .018
    if level<shelf and (rate>0. or level<=shelf-retreat):
        stage = "probe"
        phase = smoothstep(shelf-.24,shelf-retreat,level)
        sections = roundi(sections*smoothstep(0.,.65,phase))
    elif rate>0. and level<shelf+.135:
        stage = "bank"
        phase = (level-shelf)/.135
    elif level>=shelf:
        stage = "roost"
        phase = 1.
    elif rate<0.:
        stage = "fly"
        phase = clampf((shelf-level)/retreat,0.,1.)
    else:
        stage = ""
        sections = 0

func evening(now: float, cover: float, scale: float):
    dusk = evening_peak(sunset,cover)
    sections = 0
    stage = ""
    if scale<.10: return
    phase = (now-dusk+660.)/1260.
    if phase<0. or phase>=1.: return
    sections = clampi(roundi(60.*scale),3,LIMIT)
    stage = "fly" if phase<.18 else ("roost" if phase>.946 else "murmurate")

var last_weather := -1
var cover := 0.
var crest := 0.
var last_tide := -1
func update(water,observer: Vector2):
    sections = 0
    stage = ""
    if observer.distance_to(centre)>RANGE: return
    var clock = water.clock
    var now: float = clock.utc+clock.fraction
    season(clock)
    if strength<.10: return
    # A stable local time base keeps the turns smooth and reproducible after waits.
    seconds = now-SkyTime.stamp(2026,1,1)
    if key=="starling":
        if absf(now-sunset)>1800.: return
        # Sample once near the start of the watch. A passing cloud must
        # never send a flock back to its approach after it has settled.
        sky_cover(water)
        var variation := .76+.24*(hash([day,key])%1000)/999.
        evening(now,cover,strength*variation)
    else:
        if water.level<shelf-.24: return
        sample_crest(water)
        tide(water.level,water.rate,crest,strength)
    if sections>0:
        arrange(water)
        reacting.fill(0)
        if seconds-last_alarm<17.: evade()

func sample_crest(water):
    var clock = water.clock
    var now: float = clock.utc+clock.fraction
    # Identify this high water, including the meteorological residual.
    # Refresh after a wait or when crossing into another tidal cycle.
    var slot := floori(now/1800.)
    var token := hash([slot,clock.replay_start,water.wind.weather.settings()])
    if last_tide!=token:
        last_tide = token
        crest = -INF
        for step in range(-7,8):
            crest = maxf(crest,clock.sample((slot+step)*1800.))

# A body of birds elongates in a fast run, bunches on the bends and banks
# in succession. Small overlapping sections follow slightly different arcs.
func track(t: float,lag: float,seed_phase: float) -> Vector3:
    var star := key=="starling"
    var a := t*(.127 if star else .166)
    var b := t*.081+sin(a*.47)
    var x := 79.*sin(a)+25.*sin(b)+7.*sin(seed_phase+b)
    var z := 57.*cos(a+.46*sin(b))+18.*sin(1.7*b)+8.*cos(seed_phase-a*.27)
    var y := 17.+5.*cos(a*1.97)+2.*sin(seed_phase+a)
    if star:
        y = 56.+21.*sin(b*1.8)+12.*cos(a*1.32+lag)+8.*sin(seed_phase+b)
        x += lag*18.*cos(b)
        z += lag*13.*sin(a*1.25)
    return Vector3(centre.x+x,y,centre.y+z)

func arrange(water):
    var starlings := key=="starling"
    var returning := not starlings and stage=="fly"
    for i in sections:
        var lag := delay[i]
        var seed_phase := rhythm[i]
        var u := phase
        if starlings:
            # Loose tributaries merge, then pour into the roost in succession.
            var join := .12*(lag+1.)
            var settle := .95+.05*lag
            u = (phase-join)/(settle-join)
        elif stage=="bank":
            u = (phase-.015*(lag+1.))/.96
        var start := ledges[i]
        var end := footings[i]
        if not starlings and stage in ["probe","roost"]:
            var at := end
            if stage=="probe":
                at = start
                at.z -= (16.+lag*15.)*(1.-phase)
                at.y = water.bottom(Vector2(at.x,at.z))+.095
                if at.y<water.level+.05: at = start
            frames[i] = Transform3D(Basis(Vector3.UP,seed_phase),at)
            spread[i] = Vector3(1.65,0.,1.65)
            continue
        if starlings:
            var direction := Vector2.from_angle(seed_phase)
            start = Vector3(centre.x+direction.x*440.,22.,centre.y+direction.y*440.)
        elif returning:
            # On the ebb, stream directly back in small parties. The lift
            # off the mud is the only watch with sustained banking.
            u = clampf((phase-.23*(lag+1.))/.53,0.,1.)
            var arch := Vector3(0.,11.+3.*lag,0.)
            var location := end.lerp(start,u)+arch*sin(PI*u)
            var heading := (start-end+arch*PI*cos(PI*u)).normalized()
            var side := heading.cross(Vector3.UP).normalized()
            frames[i] = Transform3D(Basis(heading,side.cross(heading),side),location)
            spread[i] = Vector3(1.65,0.,1.65)+Vector3(7.,1.8,4.)*maxf(0.,sin(PI*u))
            continue
        var t := seconds+lag*(4.6 if starlings else 3.2)
        var p := track(t,lag,seed_phase)
        var v := track(t+.12,lag,seed_phase)-p
        var entry := smoothstep(0.,.085 if starlings else .082,u)
        var exit := smoothstep(.945 if starlings else .90,1.,u)
        var lift := entry*(1.-exit)
        var at := start.lerp(p,entry).lerp(end,exit)
        var direction := v.normalized()
        if entry<1.: direction = start.direction_to(p).lerp(direction,entry).normalized()
        if exit>0.: direction = direction.lerp(p.direction_to(end),exit).normalized()
        var lateral := direction.cross(Vector3.UP).normalized()
        var turn := sin(.37*t+.74*sin(t*.19))
        var roll := (1.09 if not starlings else .74)*turn*lift
        var axes := Basis(direction,lateral.cross(direction),lateral)*Basis(Vector3.RIGHT,roll)
        frames[i] = Transform3D(axes,at)
        var width := 6.+2.*sin(t*.33+lag)
        spread[i] = Vector3(1.65,0.,1.65).lerp(Vector3(width*1.5,width*(.96 if starlings else .39),width),lift)
        if starlings and (u<=0. or u>=1.): spread[i] = Vector3.ZERO

func sky_cover(water):
    var token := hash([sunset,water.wind.weather.settings()])
    if last_weather!=token:
        cover = water.sky_at(int(sunset)-1200,centre).cloud
        last_weather = token

# Reader hints query the same habitat and time sources as the flight.
# Outside the active reach they can still help plan a trip.
func watch(water) -> String:
    season(water.clock)
    if strength<.10:
        return "Try Northey on a winter flood." if key=="knot" else "Try the Heybridge shore on an autumn evening."
    if key=="starling":
        sky_cover(water)
        var at := SkyTime.turn_time(roundi(evening_peak(sunset,cover)))
        return "Heybridge shore   ·   Watch the sky around %02d:%02d %s today."%[at.hour,at.minute,at.zone]
    if water.level>=shelf-.24:
        sample_crest(water)
        if gathering_size(crest,strength)<.065:
            return "Northey   ·   A quiet tide for knot. Search the edge for small parties."
    if water.level>=shelf and water.rate>0. and water.level<shelf+.135:
        return "Northey   ·   The last feeding ledge is going under. Look up."
    if water.level>shelf:
        return "Northey   ·   The ledge is covered. Scan higher ground for roosts."
    if water.rate<0.:
        return "Northey   ·   The water is falling. Look for birds returning to the mud."
    return "Northey   ·   Rising water has %.2f m to go before it covers the ledge."%(shelf-water.level)

# Freeze the point of alarm and the neighbours' distances when the pass starts.
# A wave reaches the far side later, even if the formation has turned by then.
func alarm(point: Vector3,velocity: Vector3,ground_only:=false):
    last_alarm = seconds
    strike = point
    across = velocity.cross(Vector3.UP).normalized()
    if across.length_squared()<.5: across = Vector3.RIGHT
    for i in LIMIT:
        onset[i] = INF
        if i>=sections or spread[i]==Vector3.ZERO: continue
        var delta := frames[i].origin-strike
        # A harrier can disturb a patch of mud. No alarm jumps between
        # widely separated streams of arriving starlings.
        if delta.length()>(9. if ground_only else 170.): continue
        grounded[i] = int(spread[i].y==0.)
        if ground_only and not grounded[i]: continue
        onset[i] = delta.length()/39.+.07*(1.+delay[i])
        flank[i] = 1. if delta.dot(across)>0. else -1.

func evade():
    for i in sections:
        var age := seconds-last_alarm-onset[i]
        if age<=0. or spread[i]==Vector3.ZERO: continue
        var resting := grounded[i]!=0
        var duration := 12. if resting else 6.
        if age>=duration: continue
        var t := age/duration
        var u := sin(PI*t)
        var frame := frames[i]
        var side := across*flank[i]
        if resting:
            # Lift off the mud in an arc, wheel back and fold on landing.
            var forward := Vector3.UP.cross(across)
            frame.origin += side*38.*u+forward*14.*sin(TAU*t)+Vector3.UP*13.*u
            var dir := ((side*38.+Vector3.UP*13.)*cos(PI*t)+forward*28.*cos(TAU*t)).normalized()
            var lateral := dir.cross(Vector3.UP).normalized()
            frame.basis = Basis(dir,lateral.cross(dir),lateral)
            spread[i] = spread[i].lerp(Vector3(6.,2.,4.),u)
        else:
            # The leading sections sheer away, then close up behind the pass.
            frame.origin += (side*17.+Vector3.UP*(6.+3.*delay[i]))*u*u
            spread[i] *= 1.-.37*u
        frame.basis *= Basis(Vector3.RIGHT,.87*flank[i]*sin(TAU*t)*u)
        frames[i] = frame
        reacting[i] = 1
