## Each spar has its own voice, slack and next strike. Locations belong to
## the scene. Never retain the old scene's mast nodes across a berth change.
extends RefCounted

# Provisional rigs at mapped pier heads in the Maylandsea scene.
const PONTOONS = [Vector2(6355,6345),Vector2(6376,6323),Vector2(6366,6335),
    Vector2(6353,6385),Vector2(6387,6313),Vector2(6338,6413)]
const LIMIT := 155.
var spars := {}
var hum := 0.
var balance := 0.
var tension := 0.
var taps := 0
var energy := 0.
var weighted_pan := 0.
var weighted_wind := 0.
var clock := 0.

func clear():
    spars.clear()
    hum=0.
    balance=0.
    tension=0.
    clock=0.

func update(scene,mixer,dt: float):
    clock+=dt
    energy=0.
    weighted_pan=0.
    weighted_wind=0.
    var flags=scene.signals
    for item in flags.signals_on_water:
        if item.kind!=flags.BURGEE or item.part.get_parent()!=scene.tide: continue
        var pos: Vector3=item.part.global_position
        var p := Vector2(pos.x,pos.z)
        if p.distance_squared_to(mixer.listener)<LIMIT*LIMIT:
            spar(mixer,p,item.velocity.length(),item.length>2.,dt)
    if scene.water.regional:
        for p in PONTOONS:
            if p.distance_squared_to(mixer.listener)>=LIMIT*LIMIT: continue
            if not spars.has(p) or clock>=spars[p].refresh:
                spar(mixer,p,scene.water.air(p).length(),false,dt)
                spars[p].refresh=clock+.23
            else:
                spar(mixer,p,spars[p].speed,false,dt)
    hum=minf(.32,sqrt(energy))
    balance=weighted_pan/maxf(energy,.000001)
    tension=weighted_wind/maxf(energy,.000001)

func spar(mixer,p: Vector2,speed: float,wood: bool,dt: float):
    if not spars.has(p):
        var random := RandomNumberGenerator.new()
        random.seed=hash(p)
        spars[p]={"random":random,"voice":random.randf_range(.73,1.27),
            "slack":random.randf_range(.65,1.7),"next":random.randf_range(.3,2.8),
            "echo":false,"refresh":0.,"speed":speed}
    var state: Dictionary=spars[p]
    state.speed=speed
    var relative: Vector2=p-mixer.listener
    var distance := relative.length()
    var reach := (1.-smoothstep(74.,LIMIT,distance))/(1.+distance*.039)
    var air := smoothstep(1.4,13.,speed)
    var singing := reach*(.13*smoothstep(2.3,8.,speed)+.16*smoothstep(7.,21.,speed))
    energy+=singing*singing
    weighted_pan+=singing*singing*mixer.pan(relative)
    weighted_wind+=singing*singing*air
    if speed<1.5:
        state.echo=false
        return
    state.next-=dt
    if state.next>0.: return
    var rng: RandomNumberGenerator=state.random
    var gain: float=reach*(.13+.85*sqrt(air))*(1.-.54*mixer.cabin)*smoothstep(1.5,3.,speed)
    gain*=rng.randf_range(.68,1.)*(.48 if state.echo else 1.)
    if gain>.003:
        mixer.strike("wood" if wood else "mast",relative,gain,state.voice*rng.randf_range(.965,1.04))
        taps+=1
    state.echo=not state.echo and rng.randf()<.32
    if state.echo: state.next=rng.randf_range(.09,.24)
    else: state.next=state.slack*rng.randf_range(.53,1.85)*lerpf(4.4,.86,sqrt(air))
