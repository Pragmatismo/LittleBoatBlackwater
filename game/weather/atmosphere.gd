## An analytic weather field. No simulation tick, no replay cursor. Asking
## about yesterday or the other shore never advances the live conditions.
extends RefCounted
const Coast = preload("res://weather/coast.gd")
const A = Coast.A
const ORIGIN = A.HYTHE
const HOUR := 3600.
const KNOTS := 3600./1852.
enum { MANUAL, SEASON, FAIR, WARM, COLD, OCCLUDED, FRET, GALE, THUNDER, SURGE }
const NAMES := ["Manual wind","Seasonal","Clear spell","Warm front","Cold front","Occlusion","Sea fog","Force 9 trial","Thunderstorm","North Sea surge"]
const NOTES := ["Wind dials control Aquarius. Clear air for comparison.",
    "A continuous sequence for this date and seed.",
    "High pressure and a clear sky for the night watch.",
    "Six hours to the warm front at the Hythe. Look for lowering cloud.",
    "A cold front crosses the Hythe in two hours. Showers follow.",
    "Two fronts meet over the estuary in three hours.",
    "Moist air moves inland over cold water. Check Osea first.",
    "Severe gale in about three hours. Watch the wind sea on I.",
    "Flashes over the Hythe from 7 s. F4 adjusts lightning and thunder.",
    "A northerly has been blowing for hours. Compare the two curves in the book on A."]
var mode := SEASON
var key := 308
var start := 0
var cells := {}

func set_pattern(pattern: int,number: int,anchor: int):
    mode=clampi(pattern,0,NAMES.size()-1)
    key=clampi(number,0,9999)
    start=anchor
    cells.clear()

func settings() -> Array:
    return [mode,key,start]

# Only the shared background is cached. The gust, shelter and local tide
# remain continuous. Integer lattice keys give the same results in any order.
func nearby(utc: int,p: Vector2) -> Dictionary:
    var tile := Vector2i((p/32.).round())
    var id := Vector3i(tile.x,tile.y,utc/4)
    if not cells.has(id):
        if cells.size()>=128: cells.clear()
        cells[id]=field(id.z*4,Vector2(tile)*32.)
    return cells[id]

static func pulse(x: float,width: float) -> float:
    return exp(-.5*x*x/(width*width))

# Smooth deterministic variation between synoptic systems.
func pick(index: int,salt: int) -> float:
    var x := posmod(index*7919+key*104729+salt*15485863,2147483647)
    x=posmod((x^(x>>16))*48271,2147483647)
    return posmod((x^(x>>12))*40692,2147483647)/2147483647.

static func humidity(t: float,td: float) -> float:
    return 100.*exp(17.67*(td/(243.5+td)-t/(243.5+t)))

# Relative arrival times in hours. Across-track curvature keeps frontal
# bands distinct from the smaller finite showers trailing the cold line.
func centre_hour(index: int) -> float:
    return 48.*index+lerpf(-10.,10.,pick(index,3))

func field(utc: int,p: Vector2) -> Dictionary:
    var n := Coast.normals(utc)
    var km := (p-ORIGIN)*.001
    var h := (utc-A.J2000)/HOUR
    var local := (utc-start)/HOUR
    var slot := roundi(h/48.)
    var season := mode==SEASON
    # Use the closest moving system in time. Their centres are 28–68 hours
    # apart, so a procession of fronts need not keep the same time of day.
    var centre := local
    var weight := 1. if mode!=MANUAL else 0.
    if season:
        if h>.5*(centre_hour(slot)+centre_hour(slot+1)): slot+=1
        elif h<.5*(centre_hour(slot)+centre_hour(slot-1)): slot-=1
        centre=h-centre_hour(slot)
        var adjacent := slot+1 if centre>=0 else slot-1
        var edge := .5*absf(centre_hour(adjacent)-centre_hour(slot))
        weight=1.-smoothstep(edge-6.,edge,absf(centre))
    var serial := slot if season else 0
    var drift := Vector2.from_angle(lerpf(-.55,.32,pick(serial,1)))
    if mode==SURGE: drift=Vector2(-.25,.968246)
    var x := km.dot(drift)
    var y := km.cross(drift)
    var advect := x+.018*y*y+1.1*sin(y*.26)
    var speed := lerpf(22.,43.,pick(serial,2)) # km/h
    var active := OCCLUDED if mode==SURGE else mode
    if season:
        var draw := pick(slot,4)
        # Decide the packet once, even when a monthly threshold is crossed.
        var ref := Coast.normals(A.J2000+slot*48*3600)
        var front_odds := clampf(ref.wet*1.36,.28,.73)
        if draw<front_odds:
            active=OCCLUDED if pick(slot,5)<.14 else WARM
        elif draw<front_odds+.10 and ref.hi>ref.sea+1.8: active=FRET
        else: active=FAIR
    var system := active in [WARM,COLD,OCCLUDED,GALE,THUNDER]
    var front := weight if system else 0.
    var intensity := lerpf(.6,1.36,pick(serial,6)) if season else 1.
    var warm_at := -4. if season else 6.
    var cold_at := warm_at+lerpf(7.,13.,pick(serial,7))
    if active==THUNDER:
        cold_at=.045
        warm_at=-9.
    elif active==COLD or active==GALE:
        cold_at=2. if active==COLD else 3.
        warm_at=cold_at-10.
    elif active==OCCLUDED:
        warm_at=0. if season else 3.
        cold_at=warm_at
    if mode==SURGE:
        warm_at=-1.
        cold_at=warm_at
    var warm := centre-warm_at-advect/speed
    var cold := centre-cold_at-advect/(speed*1.48)
    # Once the cold boundary catches up, the warm air is lifted.
    var join := (1.-smoothstep(0.,2.,warm-cold))*front
    var sector := smoothstep(-.6,.65,warm)*(1.-smoothstep(-.32,.37,cold))*(1.-join)*front
    var behind := smoothstep(-.3,.6,cold)*front
    var high := smoothstep(-8.,-5.,warm)*(1.-smoothstep(-2.,.5,warm))*front
    # A weak veil can pass without rain. A clue is not a countdown.
    if season and active==FAIR and pick(serial,14)<.35:
        high=.64*pulse(warm+4.,2.8)*weight
    var mid := smoothstep(-5.,-2.8,warm)*(1.-smoothstep(-.7,.8,warm))*front
    var sheet := smoothstep(-2.9,-1.35,warm)*(1.-smoothstep(.25,1.5,warm))*front
    var line := pulse(cold,.27)*front
    var wrap := join*pulse(cold,1.75)
    var fresh := behind*(1.-smoothstep(4.,9.,cold))
    var shower := 0.
    for i in 4:
        var along := (centre-cold_at-1.25-i*1.47)*speed*.84-x
        var across := y-(pick(serial,10+i)-.5)*10.
        shower=maxf(shower,fresh*pulse(along,2.8)*pulse(across,2.1))
    var uplift := maxf(line,shower)
    # A repeatable choice per system. Wind strength alone never electrifies it.
    var charged := active==THUNDER or (season and pick(serial,28)<lerpf(.08,.46,smoothstep(8.,22.,n.hi)))
    if not season and active in [COLD,GALE]: charged=pick(serial,28)<.37 or key==308
    var electric := smoothstep(.44,.88,uplift) if charged else 0.
    var rain: float = (sheet*.84+wrap*.70+line*3.7+shower*5.3)*intensity*n.mm/5.75
    if active==THUNDER: rain+=electric*4.5
    # Maritime fog bank, separate from frontal rain. Trial supplies a moist
    # air mass in any month. Seasonal episodes favour a cool sea in spring.
    var bank := 0.
    if active==FRET:
        var entry := (centre+(4. if season else -1.1))+km.x/9.+.08*sin(km.y)
        bank=smoothstep(-.5,.28,entry)*(1.-smoothstep(3.,6.,entry))*weight
    var trough := front*pulse(cold,6.7)
    var deep := pulse(cold,2.7) if active==GALE else 0.
    var syn := h-km.x/35.
    var pressure := 1018.+4.1*sin(syn*.054+key)+2.7*sin(syn*.027+key*.3)
    pressure-=intensity*(14.*trough+4.*sheet+3.*wrap)+24.*deep
    # Airmass contrast and diurnal range. Dampen daytime heating beneath
    # thick layers. Mean sea temperature changes much more slowly than air.
    var phase := cos((posmod(utc,86400)/HOUR-14.)*TAU/24.)
    var anomaly := 2.6*sin(.033*syn+.33*key)+1.5*sin(.091*syn)
    var low := maxf(maxf(sheet,wrap),maxf(uplift,bank))
    var temp: float = .5*(n.hi+n.lo)+anomaly+.5*(n.hi-n.lo)*phase*(1.-.65*low)
    temp+=3.6*sector-2.4*fresh-.8*uplift
    var sea: float=n.sea
    var maritime := lerpf(maxf(temp,sea+2.6),sea+.5,bank)
    temp=lerpf(temp,maritime,bank)
    var spread := maxf(1.,4.4+2.3*phase+1.4*sin(.17*syn))
    spread=lerpf(spread,1.8,sector)
    spread=lerpf(spread,.4,maxf(low,mid*.56))
    spread=lerpf(spread,.08,bank)
    var dew: float = temp-spread
    var rh := humidity(temp,dew)
    var fog := bank*smoothstep(.0,.4,dew-sea)*smoothstep(95.,99.,rh)
    var vis := lerpf(30000.,6700.,smoothstep(75.,100.,rh))/(1.+.69*rain)
    vis=lerpf(vis,240.,fog)
    # Wind at 10 m is a scenario mean. Gusts and bank shelter belong to
    # the separate deck sampler. The gale is deliberately opt-in.
    var from_true := 235.+52.*sin(syn*.048+key*.16)+34.*sin(syn*.119)
    var mean_speed: float = n.wind*(.90+.21*sin(.127*syn+key)+.14*sin(.276*syn))
    if active==FRET:
        from_true=lerpf(from_true,88.,weight)
        mean_speed=lerpf(mean_speed,2.8,weight)
    if system:
        var sweep := 154.+65.*smoothstep(-2.,1.,warm)+72.*smoothstep(-.4,.55,cold)
        var influence := front*smoothstep(-12.,-5.,warm)*(1.-smoothstep(5.,12.,cold))
        from_true=lerpf(from_true,sweep,influence)
        mean_speed+=intensity*(3.75*trough+1.6*uplift+1.1*sheet)
    mean_speed=lerpf(mean_speed,22.65,deep)
    # The player joins this trial behind a low, after several hours of
    # northerly wind. No water level is prescribed by the weather scenario.
    if mode==SURGE:
        var duration := smoothstep(-9.,-4.,cold)*(1.-smoothstep(1.,6.,cold))
        pressure-=9.*duration
        from_true=rad_to_deg(lerp_angle(deg_to_rad(from_true),deg_to_rad(16.),duration))
        mean_speed=lerpf(mean_speed,17.8,duration)
    if mode==MANUAL: pressure=1013.25
    var broken := clampf((.40-.024*n.sun+.13*sin(syn*.39))+.24*fresh,.04,.74)
    if active==FAIR and not season: broken=.035
    if mode==MANUAL: broken=0.
    var bottom := maxf(broken,maxf(.98*low,.51*sector))
    var middle := maxf(mid*.93,maxf(sheet,wrap))
    var upper := maxf(high*.91,uplift*.78)
    var cloud := 1.-(1.-bottom)*(1.-middle)*(1.-upper)
    var opacity := 1.-(1.-bottom*.78)*(1.-middle*.67)*(1.-upper*.31)
    var direct := (1.-opacity)*(1.-.88*fog)*(1.-.85*low)
    var diffuse := .25*opacity*(1.-.6*low)
    # Give layer motion a continuous background between successive systems.
    var transport := Vector2.RIGHT.rotated(.2*sin(syn*.07))*8.
    if system: transport=transport.lerp(drift*speed/3.6,front)
    if active==FRET: transport=transport.lerp(Vector2.LEFT*2.5,weight)
    var kind := "Cumulus" if bottom>.18 else "Fair sky"
    if sector>.35: kind="Stratocumulus"
    if high>.2: kind="Cirrus" if warm< -5. else "Cirrostratus"
    if mid>.3: kind="Altostratus"
    if sheet>.15 or wrap>.15: kind="Nimbostratus"
    if uplift>.06: kind="Towering cumulus" if uplift<.66 else "Cumulonimbus"
    if bank>.3: kind="Stratus"
    if fog>.45: kind="Sea fog"
    var regime := "Settled"
    if sector>.35: regime="Warm sector"
    if high>.18 or mid>.2 or sheet>.18: regime="Warm front" if system else "Passing veil"
    if behind>.45: regime="Cool air"
    if line>.1: regime="Cold front"
    if shower>.13: regime="Shower"
    if wrap>.15: regime="Occlusion"
    if bank>.12: regime="Sea fog bank"
    if deep>.6: regime="Deep low"
    if electric>.55: regime="Thunderstorm"
    if mode==MANUAL: regime="Manual wind"
    return {"electric":electric,"regime":regime,"sky":kind,"pressure":pressure,"temperature":temp,"sea":sea,
        "dew_point":dew,"humidity":rh,"visibility":vis,"fog":fog,"rain":rain,
        "wind_from":fposmod(from_true,360.) if mode!=MANUAL else null,
        "wind_speed":mean_speed if mode!=MANUAL else null,"squall":uplift,
        # Keep the warm veil distinct from ice blown off a thunderhead.
        "ice":high,"veil":high*smoothstep(-5.45,-4.45,warm),
        "cloud":cloud,"cover":Vector3(bottom,middle,upper),
        "base":Vector3(maxf(30.,125.*spread),lerpf(3700.,1900.,sheet),7400.),
        "motion":transport,"layer_motion":[transport,transport*1.36,transport.rotated(-.18)*1.97],
        "band_motion":drift*speed*(1.48 if absf(cold)<absf(warm) else 1.)/3.6 if system else transport,
        "direct":direct,"diffuse":diffuse,
        "solar":clampf(direct+diffuse,0.,1.),"clearing":fresh*(1.-low)}
