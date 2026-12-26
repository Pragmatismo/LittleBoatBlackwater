## A compressed, hand-shaped waterfront. Local metres, north is -Z.
## This is stage geography. No soundings or local current predictions.
extends RefCounted

const START = Vector2(-400,-220)
const SIZE = Vector2(800,440)
const STEP = 1.
const COLS = 801
const ROWS = 441
const HOME = Vector2(323,29)
const ROUTE = [Vector2(245,19),Vector2(87,5),Vector2(-110,4),Vector2(-220,-40),Vector2(-259,-111),
    Vector2(-220,-40),Vector2(-110,4),Vector2(87,5),Vector2(245,19),HOME]
const NAMES = ["Byrhtnoth","Promenade","Marine Lake","St Mary’s","Hythe Quay"]
var heights := PackedFloat32Array()
var silt := FastNoiseLite.new()

func _init():
    silt.seed = 991
    silt.frequency = .035
    silt.fractal_octaves = 3
    heights.resize(COLS*ROWS)
    for j in ROWS:
        for i in COLS:
            heights[j*COLS+i] = relief(i+START.x,j+START.y)

# Top edge of the promenade, from the bend by the lake to the statue.
static func wall(x: float) -> float:
    return 42.+minf(0.,x+122.)*.46+maxf(0.,x-159.)*.27

func relief(x: float,z: float) -> float:
    var n := silt.get_noise_2d(x,z)
    var west := -291.-x
    if west>=0:
        return 3.6+smoothstep(12,245,west)*27.+n*smoothstep(18,85,west)*3.
    var inland := z-wall(x)
    var spit := minf(249.-x,minf(inland,wall(x)+17.-z))
    # The club is sheltered behind the spit. Keep a shallow entrance at the east.
    var cove := minf(153.-x+.22*(z-88.),inland)
    var south := maxf(cove,spit)
    # The inside of the club cove slopes down through a rough, narrow fringe.
    if inland>17 and x>125:
        south += n*4.5
        if south>=0 and south<6: return lerpf(1.49+.52*n,3.36,smoothstep(0.,6.,south))

    if south>=0:
        return 3.36+.026*minf(35.,maxf(0.,cove-6.))
    var north := -101.+minf(0.,x+130.)*.82+13.*sin(x*.017)+n*31.-z
    var shelf := maxf(north,z-191.+n*24.)
    var opposite := clampf(shelf*.065+.28+n*.51,-2.85,2.81)+n*.18
    var edge := maxf(south,west)
    var mud := clampf(1.25+edge*.119+n*.67,-2.87,1.6)
    if x < -228.: mud = lerpf(mud,-2.76,smoothstep(228,272,-x))
    if x>147. and z>63.:
        var bay := .22+.73*n-1.68*smoothstep(180,283,x)
        mud = maxf(mud,lerpf(-3.,bay,smoothstep(63,100,z)))
    return maxf(mud,opposite)

func blocks(p: Vector2) -> bool:
    return Rect2(312,32,22,4).grow(1.25).has_point(p) or Rect2(-292,-135,13,85).grow(2).has_point(p) or Rect2(175,87,26,10).grow(2).has_point(p)
