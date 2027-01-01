## The drawing and the electrical calculation use the same mounting points.
## Boat axes are +X starboard, +Y up and -Z towards the bow.
extends RefCounted
const STAFF := Vector3(-.685,1.97,-3.08)
const ROOF := -.038
const BOW := .147
const EFFICIENCY := .96*.95 # wiring and conversion
var panels := []
var air := {}
var roof := 0.
var bow := 0.
var shade := 0.
var watts := 0.
var skipper := Vector3.ZERO # centre of the shadow caster, boat coordinates
var next_sample := -1.
var last_second := -1
var total_seconds := 0.
var generated_wh := 0.
var used_wh := 0.
var bank_wh := 0.
var trace := []
var minute_energy := 0.

static func module(p: Vector3,w: float,d: float,rake: float,cols: int,rows: int,rating: float) -> Dictionary:
    return {"p":p,"w":w,"d":d,"rake":rake,"cols":cols,"rows":rows,"rating":rating,
        "basis":Basis(Vector3.RIGHT,rake),"beam":0.,"poa":0.,"temperature":0.,"dc":0.,"shade":0.}

static func layout(a1: bool) -> Array:
    var out := []
    for side in [-1,1]:
        if a1:
            for dz in [-.402,.402]:
                var p: Vector3 = Vector3(.622*side,1.594,-.548)+Basis(Vector3.RIGHT,ROOF).z*dz
                out.append(module(p,.668,.78,ROOF,4,5,90.))
            out.append(module(Vector3(.432*side,1.025,-2.84),.35,.44,BOW,2,3,20.))
        else:
            out.append(module(Vector3(.589*side,1.594,-.548),.629,2.023,ROOF,3,10,180.))
            out.append(module(Vector3(.422*side,1.025,-2.84),.354,.84,BOW,2,4,20.))
    return out

# Project the coachroof onto the foredeck. The person and staff are idealised
# vertical capsules. Count overlapping shadows once, on the direct beam only.
static func shade_at(m: Dictionary,ray: Vector3,person: Vector3) -> float:
    if ray.y<=.001: return 0. # no obstacles above the plane along this ray
    var forward: bool=m.rake==BOW
    var lost := 0.
    var slope := Vector2(ray.x,ray.z)/ray.y
    var body := Vector2(person.x,person.z)
    var foot := Vector2(STAFF.x,STAFF.z)
    for i in 4:
        for j in 6:
            var q: Vector3=m.p+m.basis*Vector3(((i+.5)/4.-.5)*m.w,.025,((j+.5)/6.-.5)*m.d)
            var xy := Vector2(q.x,q.z)
            if forward and Rect2(-1.,-1.63,2.,2.27).has_point(xy+slope*(1.56-q.y)):
                lost+=1.
                continue
            var shadow := 0.
            if person.y+.76>q.y:
                var start := xy+slope*maxf(0.,person.y-.85-q.y)
                var stop := xy+slope*(person.y+.76-q.y)
                var distance := Geometry2D.get_closest_point_to_segment(body,start,stop).distance_to(body)
                shadow = 1.-smoothstep(.13,.26,distance)
                lost+=shadow
                if shadow>=1.: continue
            if forward or ray.z<0.:
                var post := Geometry2D.get_closest_point_to_segment(foot,xy+slope*maxf(0.,1.57-q.y),xy+slope*(STAFF.y-q.y))
                lost+=(1.-shadow)*.28*(1.-smoothstep(.008,.051,post.distance_to(foot)))
    return clampf(lost/24.,0.,1.)

func evaluate(light: Dictionary,rotation: Basis,wind: float,a1: bool):
    if panels.size()!=(6 if a1 else 4): panels=layout(a1)
    air=light
    var ray: Vector3=rotation.transposed()*air.ray
    roof=0.
    bow=0.
    shade=0.
    for m in panels:
        var facing: float=maxf(0.,ray.dot(m.basis.y))
        var sky: float=clampf((1.+(rotation*m.basis.y).y)*.5,0.,1.)
        m.shade=shade_at(m,ray,skipper) if air.beam>1. and facing>0. else 0.
        m.beam=air.beam*facing*(1.-m.shade)
        m.poa=m.beam+air.diffuse*sky+.08*air.horizontal*(1.-sky)
        m.temperature=air.temperature+m.poa/(25.+6.84*wind)
        m.dc=maxf(0.,m.rating*m.poa*.001*(1.-.0045*(m.temperature-25.)))
        shade+=m.rating*m.shade/400.
        if m.rake==BOW: bow+=m.dc
        else: roof+=m.dc
    roof=minf(360.,roof*EFFICIENCY)
    bow=minf(28.,bow*EFFICIENCY) # service pair cannot backfeed the bank
    watts=roof+bow

func measure(w,b,force: bool):
    var t: float=w.clock.utc+w.clock.fraction
    if not force and t<next_sample and t>=next_sample-.1: return
    next_sample=t+.1
    if last_second!=w.clock.utc or force:
        air=w.sunlight(w.clock.utc,b.position)
        last_second=w.clock.utc
    evaluate(air,Basis.from_euler(Vector3(b.hull.pose.y,-b.angle-PI/2,b.hull.pose.z)),b.apparent.length(),b.a1!=null)

func reset_log():
    total_seconds=0.
    generated_wh=0.
    used_wh=0.
    bank_wh=0.
    minute_energy=0.
    trace.clear()
    next_sample=-1.
    last_second=-1

# Real, accepted energy takes priority over shore input. Keep clipped generation
# separate. Minute bins cost a fixed amount even on long waits.
func record(dt: float,available: float,used: float,delta: float):
    if dt<=0.: return
    generated_wh+=available*dt/3600.
    used_wh+=used*dt/3600.
    bank_wh+=delta
    while dt>.00000001:
        var minute:=floori((total_seconds+.00000001)/60.)
        var step:=minf(dt,(minute+1)*60.-total_seconds)
        minute_energy+=available*step
        total_seconds+=step
        dt-=step
        if total_seconds+.00000001>=(minute+1)*60.:
            trace.append(minute_energy/60.)
            if trace.size()>60: trace.pop_front()
            minute_energy=0.
