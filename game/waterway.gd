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
var minutes := 465.0
var level := 0.0
var rate := 0.0

func _init(at_maldon:=false,upper:=false):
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
    var k := clampf(m / 15.0,0,96)
    var i := mini(95,floori(k))
    return lerpf(Data.LEVELS[i],Data.LEVELS[i+1],k-i)

func advance(seconds: float):
    minutes = fposmod(minutes+seconds/60.0,MINUTES)
    # Fade the last hour into the opening sample for continuous trial days.
    level = height_at(minutes)
    rate = (height_at(minutes+7.5)-height_at(minutes-7.5))/900.0
    if minutes>1380:
        level = lerpf(height_at(1380),height_at(0),(minutes-1380)/60.0)
        rate = (height_at(0)-height_at(1380))/3600.0

func cell(p: Vector2) -> Vector2:
    return ((p-WEST_NORTH)/CELL).clamp(Vector2.ZERO,Vector2(79.9999,43.9999))

func bottom(p: Vector2) -> float:
    if not Rect2(margin.START,margin.SIZE).has_point(p):
        return 5. if regional else grid_bottom(p)
    if regional and Region.HYTHE.has_point(p):
        return sample_grid(margin.detail,1281,p-Region.HYTHE.position)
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
    if depth(p)<0.05:
        return Vector2.ZERO
    if regional:
        return margin.ebb(p)*clampf(-rate*1700.,-.55,.55)*smoothstep(.05,1.4,depth(p))
    if maldon:
        var direction := Vector2(-1,-smoothstep(100.,275.,-p.x)).normalized()
        return direction*clampf(rate*1650.,-.45,.45)*smoothstep(.05,1.4,depth(p))
    var c := cell(p)
    var band := clampf(level*5+5,0,16.9999)
    var i := floori(band)
    var u := vector_at(c,flows[i]).lerp(vector_at(c,flows[i+1]),band-i)
    return (u*(rate/0.0002)).limit_length(1.45)
