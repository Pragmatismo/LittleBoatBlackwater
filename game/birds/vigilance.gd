## Head-up pauses among grazing neighbours. No persistent role or flock roster.
## Only a bird due to lift its head, or one newly alarmed, checks neighbours.
extends RefCounted

static func nearby(a,b,range_m: float) -> bool:
    return a!=b and a.key==b.key and not b.dormant and not b.retiring \
        and a.flat().distance_squared_to(b.flat())<=range_m*range_m

static func lift(b,settings: Dictionary):
    b.change("watch",settings.scan*b.rng.randf_range(.68,1.32))
    b.next_scan = b.duration+b.rng.randf_range(3.,8.)

static func tick(b,reach,dt: float):
    var settings: Dictionary = b.data.vigilance
    b.next_scan -= dt
    var distance: float = b.flat().distance_to(reach.centre)
    if distance>settings.notice+5.: b.alerted = false
    if b.action not in ["graze","walk","watch"] or not b.grazing(reach,b.flat()):
        b.warning_delay = -1.
        return
    if b.warning_delay>=0.:
        b.warning_delay -= dt
        if b.warning_delay<=0.:
            b.warning_delay = -1.
            b.alerted = true
            lift(b,settings)
    if b.action=="graze" and b.next_scan<=0. and b.age>.72:
        # A neighbour already scanning makes it easier to keep feeding.
        # Occasional overlap and gaps are intentional.
        for other in reach.birds:
            if other.action=="watch" and nearby(b,other,settings.radius) and b.rng.randf()<.86:
                b.next_scan = b.rng.randf_range(.9,2.6)
                return
        lift(b,settings)
    if b.action!="watch": return
    if distance<=settings.notice and not b.alerted:
        var boat := Vector3(reach.centre.x,reach.water.level+1.6,reach.centre.y)
        if reach.line_of_sight.is_valid() and not reach.line_of_sight.call(b.pos+Vector3.UP*settings.eye,boat): return
        b.alerted = true
        b.duration = maxf(b.duration,b.age+2.)
        for other in reach.birds:
            if other.action not in ["graze","walk"] or other.alerted or other.warning_delay>=0.: continue
            if nearby(b,other,settings.radius) and other.grazing(reach,other.flat()):
                other.warning_delay = b.rng.randf_range(.28,.95)
    if b.alerted:
        b.yaw = rotate_toward(b.yaw,(reach.centre-b.flat()).angle(),dt*2.1)
