## Local directional wind sea. Metres, seconds and grid travel vectors.
## Rebuild from the clock and wind history, never from the boat's track.
## Equations, numerical limits and game assumptions in lab/waves.
extends RefCounted
const Region = preload("res://blackwater.gd")
const Wind = preload("res://wind.gd")
const G := 9.81
const SECTORS := 24
const DRY := .05
const BREAKER := .55
const WINDOW := 7200
const TRANSIT := 1.25 # representative group speed for the wet-path test, m/s
const AGES := [0,10,25,50,90,150,240,360,540,780,1080,1500,2040,2700,3600,4500,5400,6300,WINDOW]

# Young & Verhagen (1996), eqs 25–30. x = variance m0 (m²), y = Tp (s).
static func growth(u10: float,fetch: float,mean_depth: float) -> Vector2:
    if u10<.5 or fetch<=0. or mean_depth<=0.: return Vector2.ZERO
    var scale := u10*u10/G
    var d := mean_depth/scale
    var x := fetch/scale
    var a := tanh(.493*pow(d,.75))
    var b := tanh(.331*pow(d,1.01))
    var m0 := .00364*scale*scale*pow(a*tanh(.00313*pow(x,.57)/a),1.74)
    var tp := u10/(.133*G)*pow(b*tanh(.0005215*pow(x,.73)/b),.37)
    return Vector2(m0,tp)

static func intrinsic(k: float,h: float) -> float:
    return sqrt(G*k*tanh(k*h))

static func group(k: float,h: float) -> float:
    var x := 2.*k*h
    return .5*intrinsic(k,h)/k*(1.+(x/sinh(x) if x<40. else 0.))

# Solve omega = sigma(k,d) + k U on the positive group velocity branch.
# In an adverse current the upper bracket is the turning point, not
# the second root which would carry action back towards the source.
static func wavenumber(omega: float,h: float,u: float) -> float:
    if omega<=0. or h<=DRY or u<=-sqrt(G*h): return 0.
    var lo := 0.
    var hi := omega*omega/G+omega/sqrt(G*h)
    if u<0.:
        while group(hi,h)>-u and intrinsic(hi,h)+hi*u<omega: hi*=2.
        if group(hi,h)<=-u:
            for i in 22:
                var mid := .5*(lo+hi)
                if group(mid,h)>-u: lo=mid
                else: hi=mid
            lo=0.
            if intrinsic(hi,h)+hi*u<omega: return 0.
    for i in 24:
        var mid := .5*(lo+hi)
        if intrinsic(mid,h)+u*mid<omega: lo=mid
        else: hi=mid
    return .5*(lo+hi)

# Propagate one narrow band from the generating reach into local water.
# Conserve action flux E*(cg+U)/sigma along a constant-width ray.
static func transfer(period: float,source_depth: float,h: float,source_u: float,u: float) -> Vector3:
    if period<=0. or h<=DRY or source_depth<=DRY: return Vector3.ZERO
    var sigma := TAU/period
    var k0 := wavenumber(sigma,source_depth,0.)
    var cg0 := group(k0,source_depth)
    var omega := sigma+k0*source_u
    if cg0+source_u<=0.: return Vector3.ZERO
    var k := wavenumber(omega,h,u)
    if k==0.: return Vector3.ZERO
    var flux := group(k,h)+u
    if flux<=0.: return Vector3.ZERO
    var gain := (cg0+source_u)*intrinsic(k,h)/(flux*sigma)
    return Vector3(k,omega,minf(gain,3.)*smoothstep(0.,.18,flux/cg0))

# Stop at the first emergent bank. Further than the playable area we
# still have the surveyed terrain apron, but no offshore wave boundary.
static func reach(w,p: Vector2,axis: Vector2,level: float,utc: int,bars: Array) -> Vector2:
    var span := 0.
    var integral := 0.
    var regional: bool=w.regional
    var step := 4. if regional else 2.
    var raster: PackedFloat32Array=w.margin.heights if regional else PackedFloat32Array()
    var shallowest := 2.
    var next_tide := 0.
    var past := level
    var end := 12000. if w.regional else 1600.
    var distance := step*.5
    while distance<end:
        var q := p-axis*distance
        # A newly covered bar cannot instantly admit distant wave energy.
        if distance>=next_tide:
            past=w.clock.sample(utc-minf(WINDOW,distance/TRANSIT))
            next_tide=distance+96.
        var bed: float
        if regional:
            if not Rect2(Region.START,Region.SIZE).has_point(q): break
            if Region.HYTHE.has_point(q):
                if w.margin.lock_contact(q): break
                bed=w.bottom(q)
            else:
                # Inline the bilinear four-metre sample on long offshore rays.
                var x := q.x*.25-.5
                var y := q.y*.25-.5
                var i := int(y)*Region.COLS+int(x)
                var f := x-int(x)
                bed=lerpf(lerpf(raster[i],raster[i+1],f),lerpf(raster[i+Region.COLS],raster[i+Region.COLS+1],f),y-int(y))
        else:
            if not w.limits.has_point(q): break
            bed=w.bottom(q)
        var depth := level-bed
        var clearance := minf(depth,past-bed)
        if clearance<=DRY: break
        # A farther bar only adds a constraint if it is shallower.
        # Record the water available for regrowth on the near side.
        if clearance<shallowest:
            bars.append(Vector3(span,integral/maxf(step,span),clearance))
            shallowest=clearance-.025
        integral+=depth*step
        span+=step
        distance+=step
    return Vector2(span,integral/maxf(step,span))

# Normalised directional spreading. Unit sum keeps the variance of a
# uniform basin independent of how many rays are used.
static func spreading(angle: float) -> PackedFloat32Array:
    var result := PackedFloat32Array()
    var total := 0.
    for j in SECTORS:
        var dot := cos(TAU*j/SECTORS-angle)
        var weight := pow(dot,16.) if dot>.65 else 0.
        total+=weight
        result.append(weight)
    for j in SECTORS: result[j]/=total
    return result

# Each interval is [young age, old age, U10, normalised direction weights].
# Split exactly at manual changes, even when accelerated or waiting.
static func history(w,p: Vector2,utc: int) -> Array:
    var wind=w.wind
    var manual: bool=wind.weather.mode==Wind.Weather.MANUAL
    var edges := AGES.duplicate()
    if manual:
        for edit in wind.sea_edits:
            var age: int=utc-edit[0]
            if age>0 and age<WINDOW and not edges.has(age): edges.append(age)
        edges.sort()
    var site := Wind.SkyTime.lat_lon(p) if w.regional else Wind.SkyTime.MALDON
    var result := []
    var bed: float=w.bottom(p)
    for i in range(edges.size()-1):
        var t: int=utc-floori(.5*(edges[i]+edges[i+1]))
        if w.clock.sample(t)<=bed+DRY: break
        var speed: float
        var bearing: float
        if manual:
            speed=wind.speed/.84
            bearing=wind.from_deg
            for edit in wind.sea_edits:
                if edit[0]>t:
                    speed=edit[1]/.84
                    bearing=edit[2]
                    break
        else:
            var field: Dictionary=wind.weather.field(t,p if w.regional else Wind.Weather.ORIGIN+p)
            speed=field.wind_speed
            bearing=field.wind_from
        if speed>=.5:
            result.append([edges[i],edges[i+1],speed,spreading(Wind.towards(bearing,site).angle())])
    return result

# Energy and first period moment of the arriving wind sea. Exponential
# memory stands in for the distribution of transit times along a fetch.
static func memory(rows: Array,j: int,path: Vector2,bars: Array) -> Vector2:
    var sum := Vector2.ZERO
    # Use a fixed reference breeze for transit, so switching the wind
    # off cannot retroactively change the decay rate of an old system.
    var ref := growth(8.,path.x,path.y)
    var speed := group(wavenumber(TAU/ref.y,path.y,0.),path.y)
    var tau := clampf(path.x/(2.*speed),20.,1500.)
    for row in rows:
        var weight: float=row[3][j]
        if weight==0.: continue
        var forcing := growth(row[2],path.x,path.y)
        for bar in bars:
            var transmitted := pow(BREAKER*bar.z/4.,2)
            if transmitted>=forcing.x: continue
            var lee := growth(row[2],bar.x,bar.y)
            if lee.x+transmitted<forcing.x:
                # Cap the energy which can cross the sill. Recombine
                # transmitted and locally generated period moments.
                forcing=Vector2(transmitted+lee.x,(transmitted*forcing.y+lee.x*lee.y)/(transmitted+lee.x))
        var share := weight*(exp(-row[0]/tau)-exp(-row[1]/tau))/(1.-exp(-WINDOW/tau))
        sum+=Vector2(1.,forcing.y)*forcing.x*share
    return sum

static func sample(w,p: Vector2,utc: int,level: float,rate: float,current: Vector2) -> Dictionary:
    var h: float=maxf(0.,level-w.bottom(p))
    var sea := {"depth":h,"hs":0.,"period":0.,"length":0.,"fetch":0.,"towards":Vector2.ZERO,
        "along":0.,"change":0.,"bands":[],"blocked":0}
    if h<=DRY: return sea
    var rows := history(w,p,utc)
    var total := 0.
    var peak := 0.
    var mean_k2 := 0.
    for j in SECTORS:
        var active := false
        for row in rows:
            if row[3][j]>.0001:
                active=true
                break
        if not active: continue
        var dir := Vector2.from_angle(j*TAU/SECTORS)
        var bars := []
        var path := reach(w,p,dir,level,utc,bars)
        if path.x==0.: continue
        var moments := memory(rows,j,path,bars)
        if moments.x<1.0e-10: continue
        var period := moments.y/moments.x
        var along := current.dot(dir)
        var upstream := 0.
        if w.regional:
            var mid := p-dir*(path.x*.5)
            upstream=w.regional_flow(mid,level,rate).dot(dir)
        var wave := transfer(period,path.y,h,upstream,along)
        if wave.z<=0.:
            sea.blocked+=1
            continue
        var variance := moments.x*wave.z
        total+=variance
        mean_k2+=variance*wave.x*wave.x
        sea.bands.append({"id":j,"dir":dir,"m0":variance,"k":wave.x,"omega":wave.y})
        if variance>peak:
            peak=variance
            sea.towards=dir
            sea.period=TAU/wave.y
            sea.length=TAU/wave.x
            sea.fetch=path.x
            sea.along=along
            sea.change=along-upstream
    if total>0.:
        # Bulk breaking and RMS slope bounds are tuning limits, not
        # per-crest breaking predictions. Preserve relative band energy.
        var hs := minf(4.*sqrt(total),minf(BREAKER*h,.52*sqrt(total/mean_k2)))
        sea.hs=hs
        for band in sea.bands: band.m0*=hs*hs/(16.*total)
    return sea
