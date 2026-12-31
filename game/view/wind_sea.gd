## Resolve a local sea state into world-space crests. No steering input.
## A fixed bearing owns each pair of modes, even during a wind reversal.
extends RefCounted
const Sea = preload("res://waves.gd")
const COUNT := Sea.SECTORS*2
var state := {}
var centres := PackedVector4Array()
var target := PackedVector4Array()
var crest_lag := PackedVector2Array()
var packed := PackedVector4Array()
var station := Vector2.ZERO
var previous := Vector2.ZERO
var sampled := -1
var last := -1.
var settings := []
var count := 0

func _init():
    centres.resize(COUNT)
    target.resize(COUNT)
    packed.resize(COUNT)
    crest_lag.resize(COUNT)

func project():
    target.fill(Vector4.ZERO)
    for band in state.bands:
        var i: int=2*band.id
        var k: float=band.k
        # Split variance 80:20. Use the intrinsic dispersion relation for
        # the shorter companion and carry both with the same stream.
        var u: float=(band.omega-Sea.intrinsic(k,state.depth))/k
        var short := k*(1.37+.24*sin(5.23*i))
        target[i]=Vector4(k,band.omega,sqrt(1.6*band.m0),0.)
        target[i+1]=Vector4(short,Sea.intrinsic(short,state.depth)+u*short,sqrt(.4*band.m0),0.)

func update(w,p: Vector2):
    var now: float=w.clock.utc+w.clock.fraction
    var dt := now-last
    var signature: Array=w.wind.weather.settings()+[w.wind.speed,w.wind.from_deg,w.clock.replay_start,w.wind.sea_edits.size()]
    var reset := last<0. or dt<0. or dt>5. or previous.distance_squared_to(p)>900.
    # A lerp at 1 can retain a rounding bit from the preceding sea.
    # Multiplying that frequency error by years of elapsed time changes
    # the starting phase on a second visit to the same berth.
    if reset: centres.fill(Vector4.ZERO)
    if reset or signature!=settings or w.clock.utc-sampled>=5 or station.distance_squared_to(p)>=64.:
        sampled=w.clock.utc
        settings=signature
        station=p
        state=Sea.sample(w,p,sampled,w.level,w.rate,w.flow(p))
        project()
    # Keep phase continuous when wavelength changes. Transport the
    # previous phase to the new anchor before changing the wave vector.
    var blend := 1. if reset else 1.-exp(-dt/2.)
    count=0
    for i in COUNT:
        var old := centres[i]
        var goal := target[i]
        if goal.z==0. and old.z<.00005:
            centres[i]=Vector4.ZERO
            continue
        var axis := Vector2.from_angle((i/2)*TAU/Sea.SECTORS)
        var wave := old.lerp(goal,blend)
        if goal.z==0.:
            wave.x=old.x
            wave.y=old.y
        elif old.z==0.:
            wave.x=goal.x
            wave.y=goal.y
        var phase := old.w+old.x*axis.dot(p-previous)-.5*(wave.y+old.y)*dt
        if reset or old.z==0.:
            phase=axis.dot(p)*wave.x+3.71*i*i-wave.y*(now-1609459200.)
        wave.w=wrapf(phase,-PI,PI)
        centres[i]=wave
        if wave.z<.00005: continue
        packed[count]=Vector4(axis.x*wave.x,axis.y*wave.x,wave.z,wave.w)
        crest_lag[count]=Vector2.from_angle(.2*wave.y)
        count+=1
    previous=p
    last=now

func bind(mat: ShaderMaterial):
    mat.set_shader_parameter("sea_origin",previous)
    mat.set_shader_parameter("sea_count",count)
    mat.set_shader_parameter("sea_modes",packed)

# Point sample, excluding the launch's own wake.
func sample(p: Vector2) -> Vector3:
    var sample_at := p-previous
    var result := Vector3.ZERO
    for i in count:
        var mode := packed[i]
        var k := Vector2(mode.x,mode.y)
        var phase := k.dot(sample_at)+mode.w
        result+=Vector3(sin(phase),k.x*cos(phase),k.y*cos(phase))*mode.z
    return result
