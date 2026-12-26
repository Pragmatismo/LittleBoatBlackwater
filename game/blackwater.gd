## Four metre terrain samples at cell centres in EPSG:27700.
## Origin E584000 N209000. Positive X east, positive Z south.
extends RefCounted

const COLS = 3000
const ROWS = 2000
const STEP = 4.
const START = Vector2(2,2)
const SIZE = Vector2(11996,7996)
const LIMITS = Rect2(460,260,9290,6900)
const BERTHS = [Vector2(1788,2140), Vector2(7600,3228), Vector2(6335,6340)]
const HEADINGS = [1.29, -.15, -1.85]
const OFFSETS = [Vector2(-5,0),Vector2(0,-5),Vector2(5,0)]
const NAMES = ["Hythe Quay","Osea Island","Maylandsea"]
const HYTHE = Rect2(1442,1762,1280,960)
var detail := PackedFloat32Array()
var heights := PackedFloat32Array()
var vectors := PackedVector2Array()
var places: Dictionary
var berth := 0

static func unpack(asset: String) -> PackedByteArray:
    var data := FileAccess.get_file_as_bytes("res://upper/"+asset+".bin")
    return data.decompress_dynamic(25000000,FileAccess.COMPRESSION_GZIP)

func _init():
    for i in 5:
        heights.append_array(unpack("bed%d"%i).to_float32_array())
    for i in 3:
        detail.append_array(unpack("maldon%d"%i).to_float32_array())
    vectors = unpack("flow").to_vector2_array()
    places = JSON.parse_string(unpack("shore").get_string_from_utf8())
    assert(detail.size()==1281*961)
    assert(heights.size()==COLS*ROWS and vectors.size()==600*400)

func ebb(p: Vector2) -> Vector2:
    var q := p/20.
    var i := floori(q.y)*600+floori(q.x)
    var f := q-q.floor()
    return vectors[i].lerp(vectors[i+1],f.x).lerp(vectors[i+600].lerp(vectors[i+601],f.x),f.y)

func area(p: Vector2) -> String:
    var x := p.x
    var z := p.y
    if x<1620 and z<1900: return "River Chelmer"
    if x<1850 and z<2060: return "Maldon  ·  Chelmer mouth"
    if x<1880 and z<2360: return "Maldon  ·  Hythe Quay"
    if x<2590 and z<2790:
        if x>2290 and z>2518: return "Maldon Yacht Club"
        if x>2390: return "Promenade Park  ·  Byrhtnoth"
        return "Maldon  ·  Promenade Park"
    if x<3360 and z<2030: return "Heybridge Basin"
    if z>4890 or (z>3950 and x>5700):
        if z>5970 and x<6100: return "Mundon Creek"
        if z>6200 and x<6520: return "Maylandsea  ·  Blackwater Marina"
        if z>5810 and x<7100: return "Maylandsea"
        if x>7530 and z>4780: return "Mayland Creek  ·  Steeple Bay" if z<5300 else "Mayland Creek"
        if x>7290 and z>4510: return "Steeple Bay"
        if z<4450 and x<7710: return "Mundon Stone Point"
        return "Lawling Creek"
    if x>8820 and z>2530: return "Marconi Sailing Club"
    if x>8700 or (x>8100 and z<2550): return "Osea  ·  Eastern reach"
    if x>5600 and z<2320:
        if p.distance_to(Vector2(6260,2160))<260: return "Osea  ·  The Stumble"
        if z<1350: return "Goldhanger Creek"
        return "Osea  ·  North channel"
    if x>6240 and z<3950: return "Osea Island  ·  South shore"
    if x>5100 and z<2900: return "Goldhanger Creek"
    if x>=4210 and z<2130: return "Osea Leisure Park"
    if x<3540 and z<2460: return "Heybridge Basin"
    if z>=3050 and x<5700:
        if x<3480: return "Northey causeway"
        return "Southey Creek"
    if x<4750: return "Northey Island"
    return "River Blackwater"

func blocks(p: Vector2) -> bool:
    for i in BERTHS.size():
        var half := Vector2(7,2) if i==1 else Vector2(2,7)
        if Rect2(BERTHS[i]+OFFSETS[i]-half,half*2).has_point(p): return true
    return Rect2(1746,2112,10,36).has_point(p) or Rect2(1765,2160,10,36).has_point(p)
