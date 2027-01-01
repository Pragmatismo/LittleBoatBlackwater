extends RefCounted

const Data = preload("res://fleet.gd")
const MINUTES = 1440.0
const WEST_NORTH = Vector2(-600,-420)
const CELL = 20.0
const BOUNDS = Rect2(-485,-320,1360,675)
const Margin = preload("res://intertidal.gd")
const Town = preload("res://maldon.gd")
const Region = preload("res://blackwater.gd")
var regional := false
var limits := BOUNDS
var maldon := false
var margin
var bed := PackedFloat32Array()
var flows: Array[PackedVector2Array] = []
const Almanac = preload("res://almanac/clock.gd")
var clock := Almanac.new()
const Wind = preload("res://wind.gd")
var wind := Wind.new()

func air(p: Vector2) -> Vector2:
    return wind.at(self,p,clock.utc+clock.fraction,level)

func sky_at(at: int,p: Vector2) -> Dictionary:
    return wind.weather.nearby(at,p if regional else Wind.Weather.ORIGIN+p)

var light := preload("res://weather/irradiance.gd").new()

func sunlight(at: int,p: Vector2) -> Dictionary:
    return light.read(wind.weather,at,p if regional else Wind.Weather.ORIGIN+p)

func panel_fraction(p: Vector2) -> float:
    return sunlight(clock.utc,p).horizontal/1000.

# Legacy trial scripts set a time of day on the current local date.
var minutes: float:
    get: return clock.local_minutes()
    set(value):
        var at := Almanac.SkyTime.from_wall(clock.date.midnight+roundi(value*60.))
        clock.restore(at,clock.replay_start,0.)
var level := 0.0
var rate := 0.0

func _init(at_maldon:=false,upper:=false):
    clock.surge.wind = wind
    minutes = 515.
    regional = upper
    if regional:
        margin = Region.new()
        limits = Region.LIMITS
        minutes = 615.
        advance(0)
        return
    maldon = at_maldon
    if maldon:
        margin = Town.new()
        for j in 45:
            for i in 81:
                bed.append(margin.relief(i*20.-600.,j*20.-420.))
        advance(0)
        return
    var bytes := Marshalls.base64_to_raw(Data.BED)
    for i in 81*45:
        bed.append(bytes.decode_s16(i*2)*0.01)
    for row in Data.FLOW:
        bytes = Marshalls.base64_to_raw(row)
        var field := PackedVector2Array()
        for i in 81*45:
            field.append(Vector2(bytes.decode_s16(i*4),bytes.decode_s16(i*4+2))*0.0001)
        flows.append(field)
    margin = Margin.new(self)
    advance(0)

func height_at(m: float) -> float:
    return clock.sample(Almanac.SkyTime.from_wall(clock.date.midnight+roundi(m*60.)))

func advance(seconds: float):
    clock.advance(seconds)
    var t := clock.utc+clock.fraction
    level = clock.sample(t)
    rate = clock.slope(t)

# Non-mutating upper Blackwater query for mission planning and instruments.
func state_at(at: int,position: Vector2) -> Dictionary:
    var data := clock.state_at(at,Almanac.SkyTime.lat_lon(position))
    data.weather = null
    data.irradiance = null
    data.wind_source = null
    if data.level!=null and limits.has_point(position):
        data.weather = sky_at(at,position).duplicate()
        data.cloud = data.weather.cloud
        data.irradiance=sunlight(at,position).duplicate()
        data.weather.panel_fraction=data.irradiance.horizontal/1000.
        data.weather.trend=data.weather.pressure-sky_at(at-10800,position).pressure
        data.wind = wind.at(self,position,at,data.level)
        data.wind_source = "Simulated deck wind · m/s grid east, south"
    data.current = null
    data.current_source = null
    if regional and data.level!=null and limits.has_point(position):
        data.current = regional_flow(position,data.level,clock.slope(at))
        data.current_source = "Modelled tidal stream · m/s grid east, south"
    return data

# Query separately so plotting the tidal stream does not trace wave rays.
const Waves = preload("res://waves.gd")
func sea_at(at: int,p: Vector2):
    if not limits.has_point(p): return null
    if clock.replay_start and (at<clock.start or at>clock.start+clock.SPAN): return null
    var height := clock.sample(at)
    var slope := clock.slope(at)
    var current := regional_flow(p,height,slope) if regional else Vector2.ZERO
    return Waves.sample(self,p,at,height,slope,current)

func regional_flow(p: Vector2,height: float,slope: float) -> Vector2:
    if margin.lock_contact(p): return Vector2.ZERO
    return margin.stream.sample(p,height-bottom(p),height,slope)

func cell(p: Vector2) -> Vector2:
    return ((p-WEST_NORTH)/CELL).clamp(Vector2.ZERO,Vector2(79.9999,43.9999))

func bottom(p: Vector2) -> float:
    if not Rect2(margin.START,margin.SIZE).has_point(p):
        return 5. if regional else grid_bottom(p)
    if regional and Region.HYTHE.has_point(p):
        return sample_grid(margin.detail,Region.DETAIL_COLS,p-Region.HYTHE.position)
    var heights: PackedFloat32Array = margin.heights
    var cols: int = margin.COLS
    var q: Vector2 = (p-margin.START)/margin.STEP
    # A coordinate just inside the east/south border can round up to the last sample.
    return sample_grid(heights,cols,q.min(Vector2(cols-1,margin.ROWS-1)))

func sample_grid(heights: PackedFloat32Array,cols: int,q: Vector2) -> float:
    var cell := q.floor().min(Vector2(cols-2,heights.size()/cols-2))
    var k := int(cell.y)*cols+int(cell.x)
    var f := q-cell
    return lerpf(lerpf(heights[k],heights[k+1],f.x),lerpf(heights[k+cols],heights[k+cols+1],f.x),f.y)

func grid_bottom(p: Vector2) -> float:
    var c := cell(p)
    var i := floori(c.y)*81+floori(c.x)
    var f := c-c.floor()
    return lerpf(lerpf(bed[i],bed[i+1],f.x),lerpf(bed[i+81],bed[i+82],f.x),f.y)

func depth(p: Vector2) -> float:
    return maxf(0,level-bottom(p))

func vector_at(c: Vector2, field: PackedVector2Array) -> Vector2:
    var i := floori(c.y)*81+floori(c.x)
    var f := c-c.floor()
    return field[i].lerp(field[i+1],f.x).lerp(field[i+81].lerp(field[i+82],f.x),f.y)

func flow(p: Vector2) -> Vector2:
    if regional: return regional_flow(p,level,rate)
    if depth(p)<0.05: return Vector2.ZERO
    if maldon:
        var direction := Vector2(-1,-smoothstep(100.,275.,-p.x)).normalized()
        return direction*clampf(rate*1650.,-.45,.45)*smoothstep(.05,1.4,depth(p))
    var c := cell(p)
    var band := clampf(level*5+5,0,16.9999)
    var i := floori(band)
    var u := vector_at(c,flows[i]).lerp(vector_at(c,flows[i+1]),band-i)
    return (u*(rate/0.0002)).limit_length(1.45)
