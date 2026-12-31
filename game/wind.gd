## Simulated near-deck wind. The vector is where air goes in grid m/s.
## The dial gives the true bearing it comes FROM. See lab/wind.
extends RefCounted

const SkyTime = preload("res://almanac/sky.gd")
const KNOTS := 3600./1852.
const Weather = preload("res://weather/atmosphere.gd")
var weather := Weather.new()
var speed := 6./KNOTS
var from_deg := 45.
var variable := true

static func convergence(site: Vector2) -> float:
    return deg_to_rad(site.y+2.)*sin(deg_to_rad(site.x))

static func towards(degrees_from: float,site: Vector2) -> Vector2:
    return Vector2.DOWN.rotated(deg_to_rad(degrees_from)-convergence(site))

static func bearing(v: Vector2,site: Vector2) -> int:
    return posmod(roundi(rad_to_deg(v.angle()+convergence(site))+90.),360)

static func reading(v: Vector2,site: Vector2) -> String:
    if v.length()<.05: return "Calm"
    return "%03d°T   %.1f kn"%[bearing(-v,site),v.length()*KNOTS]

# Old manual settings apply BEFORE each edit. The first choice is a
# developed sea. Restart the trial to discard prior wind directions.
var sea_edits := []

func configure(degrees_from: float,metres_per_second: float,gusts: bool,at: int=0):
    if at==0 or weather.mode!=Weather.MANUAL:
        sea_edits.clear()
    elif speed!=metres_per_second or from_deg!=degrees_from:
        while sea_edits and sea_edits.back()[0]>at: sea_edits.pop_back()
        if not sea_edits or sea_edits.back()[0]!=at:
            sea_edits.append([at,speed,from_deg])
        while sea_edits.size()>64 or (sea_edits and sea_edits.front()[0]<at-43200):
            sea_edits.pop_front()
    weather.set_pattern(Weather.MANUAL,weather.key,0)
    from_deg = fposmod(degrees_from,360.)
    speed = clampf(metres_per_second,0.,24./KNOTS)
    variable = gusts

# A low bank does less to shelter the deck when covered by a spring tide.
# Sample a fan upwind. The centre ray follows the mean rather than the gust.
static func exposure(water,p: Vector2,down: Vector2,level: float) -> float:
    var shelter := 0.
    var crosswind := Vector2(-down.y,down.x)
    for distance in [14.,38.,85.]:
        var centre: Vector2 = p-down*distance
        var spread: Vector2 = crosswind*(.24*distance)
        var crest: float = .5*water.bottom(centre)+.25*(water.bottom(centre-spread)+water.bottom(centre+spread))
        shelter = maxf(shelter,smoothstep(.01,.16,(crest-level-.65)/distance))
    return 1.-.48*shelter

func at(water,p: Vector2,utc: float,level: float) -> Vector2:
    var generated := weather.mode!=Weather.MANUAL
    var base := speed
    var direction := from_deg
    var squall := 0.
    if generated:
        var field := weather.nearby(int(utc),p if water.regional else Weather.ORIGIN+p)
        base=field.wind_speed*.84
        direction=field.wind_from
        squall=field.squall
    if base<=0.: return Vector2.ZERO
    var axis := towards(direction,SkyTime.lat_lon(p) if water.regional else SkyTime.MALDON)
    if not generated and not variable: return axis*speed
    # Advect the same gust past neighbouring masts, including across midnight.
    var t := utc-SkyTime.J2000
    # Use a fixed advection frame for fine gusts so that changing the
    # synoptic direction cannot jump their phase thousands of metres away.
    var frame := axis
    if generated:
        frame=Vector2.LEFT if weather.mode==Weather.FRET else Vector2.RIGHT
    var s := t-p.dot(frame)/(6. if generated else maxf(base,1.))
    var y := p.cross(frame)
    var gust := .17*sin(.233*s+.016*y)+.095*sin(.581*s-.031*y)+.05*sin(1.27*s+.07*y)
    var veer := .10*sin(.049*s-.005*y)+.055*sin(.38*s+.01*y)
    var strength := 1.+gust+.10*sin(t*.018)+squall*(.17+.11*sin(s*1.83))
    var factor := exposure(water,p,axis,level) if water.regional else 1.
    return axis.rotated(veer)*base*strength*factor
