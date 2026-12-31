## A weather event belongs to a position and a time, independent of the
## camera, audio driver and frame rate. Points use scene metres, Y up.
extends RefCounted
const Wx = preload("res://weather/atmosphere.gd")
const SLOT := 28
const RANGE_M := 14500.

static func candidate(wx,slot: int,regional: bool) -> Dictionary:
    if wx.mode in [Wx.MANUAL,Wx.FAIR,Wx.FRET]: return {}
    var rng := RandomNumberGenerator.new()
    rng.seed=hash([wx.key,slot,wx.mode])
    var trial: bool=wx.mode==Wx.THUNDER
    var intro := trial and slot==0
    var utc: int=wx.start+slot*SLOT+(7 if intro else rng.randi_range(3,21))
    # The trial opens just downriver of the Hythe. After that, sample a
    # broad swathe of the estuary and reject sites outside the moving line.
    var site := Wx.ORIGIN+Vector2(rng.randf_range(-3100.,11600.),rng.randf_range(-4100.,5900.))
    if intro: site=Wx.ORIGIN+Vector2(412,1120)
    var field: Dictionary=wx.field(utc,site)
    var chance := 1. if trial else .51
    if rng.randf()>=field.electric*chance: return {}
    var cloud := not intro and rng.randf()<.31
    var origin := site if regional else site-Wx.ORIGIN
    return build(origin,utc,rng,cloud,field.temperature)

static func build(site: Vector2,utc: int,rng: RandomNumberGenerator,cloud: bool,temp: float) -> Dictionary:
    var channel := PackedVector3Array()
    var forks := []
    var shift := Vector2.from_angle(rng.randf_range(-PI,PI))
    var foot := Vector3(site.x,0.,site.y)
    var top := foot+Vector3(shift.x*.29,1.,shift.y*.29)*rng.randf_range(2350.,4210.)
    if cloud:
        foot.y=rng.randf_range(980.,1860.)
        top=foot+Vector3(shift.x,.28,shift.y)*rng.randf_range(2110.,4700.)
    channel.append(foot)
    channel.append(top)
    # Successively bend the long path, then put finer kinks on its limbs.
    for step in 7:
        var split := PackedVector3Array()
        for j in channel.size()-1:
            var a := channel[j]
            var b := channel[j+1]
            var kink := Vector3(rng.randfn(),rng.randfn()*.29,rng.randfn())*.124*a.distance_to(b)
            split.append(a)
            split.append(a.lerp(b,.5)+kink)
        split.append(top)
        channel=split
    for j in 9:
        var branch := PackedVector3Array([channel[rng.randi_range(9,61)]])
        var side := Vector2.from_angle(rng.randf_range(-PI,PI))
        var reach := rng.randf_range(6.,26.)
        for k in rng.randi_range(6,23):
            var tip := branch[-1]+Vector3(side.x+rng.randfn()*.65,-.77+rng.randfn()*.42,side.y+rng.randfn()*.65)*reach
            if tip.y<18.: break
            branch.append(tip)
        if branch.size()>1: forks.append(branch)
    return {"path":channel,"branches":forks,"cloud":cloud,"utc":utc,
        "energy":rng.randf_range(.77,1.21),"speed":331.3+.606*temp,"temperature":temp}

# Partition the path by length along the point list. In each section find
# the closest point on any segment, since an elevated bend can arrive first.
static func arrivals(event: Dictionary,ear: Vector3) -> Array:
    var points: PackedVector3Array=event.path
    var result := []
    for start in range(0,points.size()-1,32):
        var nearest := points[start]
        for i in range(start,mini(start+32,points.size()-1)):
            var q := Geometry3D.get_closest_point_to_segment(ear,points[i],points[i+1])
            if q.distance_squared_to(ear)<nearest.distance_squared_to(ear): nearest=q
        var metres := nearest.distance_to(ear)
        result.append({"point":nearest,"metres":metres,"delay":metres/event.speed})
    result.sort_custom(func(a,b): return a.delay<b.delay)
    return result
