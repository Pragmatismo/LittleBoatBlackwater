## Upper Blackwater depth-averaged tidal stream, grid east/south in m/s.
## Offline solves and accuracy limits in lab/stream. No per-frame grid solve.
extends RefCounted

const COLS := 750
const ROWS := 500
const STEP := 16.
const OMEGA := TAU/(12.4206*3600.)
const LIMIT := 1.45
const ZERO := preload("res://almanac/tide.gd").ZERO
var response: Array[PackedInt32Array] = []
var sill: PackedByteArray

func _init(region):
    for band in 14:
        var field: PackedInt32Array = region.unpack("stream%02d"%band).to_int32_array()
        assert(field.size()==COLS*ROWS)
        response.append(field)
    sill=region.unpack("spill")
    assert(sill.size()==16*COLS*ROWS)

# Real and quadrature velocity gains for a one-metre Osea oscillation.
# Unsigned bytes biased by 128, east and south in each pair.
static func gains(word: int) -> Vector4:
    return Vector4((word&255)-128,((word>>8)&255)-128,((word>>16)&255)-128,((word>>24)&255)-128)

static func spatial(field: PackedInt32Array,i: int,u: float,v: float) -> Vector4:
    return gains(field[i]).lerp(gains(field[i+1]),u).lerp(
        gains(field[i+COLS]).lerp(gains(field[i+COLS+1]),u),v)

func sample(p: Vector2,depth: float,level: float,rate: float) -> Vector2:
    if depth<=.05 or p.x<0 or p.y<0 or p.x>=12000 or p.y>=8000: return Vector2.ZERO
    var opening := sill[floori(p.y/4.)*3000+floori(p.x/4.)]
    if opening==255: return Vector2.ZERO
    var connected := smoothstep(-.05,.09,level-(opening-52)*.05)
    if connected<=0.: return Vector2.ZERO
    var band := clampf((level+2.6)*2.5,0.,13.)
    var k := mini(floori(band),12)
    var q := (p/STEP-Vector2(.5,.5)).clamp(Vector2.ZERO,Vector2(COLS-1,ROWS-1))
    var x := mini(floori(q.x),COLS-2)
    var y := mini(floori(q.y),ROWS-2)
    var i := x+y*COLS
    var gain := spatial(response[k],i,q.x-x,q.y-y).lerp(spatial(response[k+1],i,q.x-x,q.y-y),band-k)
    # For eta=A cos(wt), eta'/w=-A sin(wt). Storage and inertia leave a
    # residual at the turn. The clock supplies the actual spring/neap swing.
    var velocity := Vector2(gain.x,gain.y)*((level-ZERO)/512.)+Vector2(gain.z,gain.w)*(rate/(OMEGA*192.))
    return velocity.limit_length(LIMIT)*connected*smoothstep(.05,.42,depth)

static func describe(v: Vector2) -> String:
    if v.length()<.025: return "Near slack"
    return "%.2f kn to %03d° grid"%[v.length()*1.943844,posmod(roundi(rad_to_deg(v.angle())+90),360)]
