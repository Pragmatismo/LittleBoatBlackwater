## Stage 2A. One astronomical surface for the estuary, metres AOD.
## See lab/tide for the Harwich expansion, Osea transfer and validation.
extends RefCounted
const STEP := 900
const EPOCH := 946684800.
const ZERO := .05
const LAG := 2160.
const LAG_SWING := 720.
const GAINS := {"M2":1.95/1.31757243, "S2":.45/.3659488}
var terms: Array = JSON.parse_string(FileAccess.get_file_as_string("res://almanac/harmonics.json"))
var points := {}
var blocks := {}
var days := {}

func _init():
    for row in terms:
        row.append(row[1]*GAINS.get(row[0],1.25))

# UTC seconds. Column 1 is the original amplitude, column 6 the game amplitude.
func anomaly(at: float, local:=false) -> float:
    var d := (at-EPOCH)/86400.
    var y := 0.
    var index := 6 if local else 1
    for row in terms:
        y += row[index]*cos(row[2]+d*(row[3]+d*(row[4]+d*row[5])))
    return y

func exact(at: float) -> float:
    # Regional approximation. Low water generally lags Harwich more than
    # high water. Vary the delay continuously through the turn.
    var t := at-LAG
    return ZERO+anomaly(t+LAG_SWING*tanh(anomaly(t,true)/1.3),true)

# Across a single UTC day the change of astronomical frequencies is tiny.
# Restart the cosine recurrence from the full phase polynomial each day.
# A margin of two samples lets us interpolate the variable lag at the edges.
const COUNT := 86400/STEP
func block(day: int) -> PackedFloat64Array:
    if blocks.has(day): return blocks[day]
    var levels := PackedFloat64Array()
    levels.resize(COUNT+4)
    var d := day-EPOCH/86400.-2./COUNT
    for row in terms:
        var phase: float = row[2]+d*(row[3]+d*(row[4]+d*row[5]))
        var delta: float = (row[3]+d*(2.*row[4]+3.*d*row[5]))/COUNT
        var factor := 2.*cos(delta)
        var prev: float = row[6]*cos(phase-delta)
        var val: float = row[6]*cos(phase)
        for j in COUNT+4:
            levels[j] += val
            var following := factor*val-prev
            prev = val
            val = following
    if blocks.size()>=48: blocks.clear()
    blocks[day] = levels
    return levels

func shifted(at: float) -> float:
    var day := floori(at/86400.)
    var x := (at-day*86400.)/STEP+2.
    var k := floori(x)
    var b := block(day)
    return cubic_interpolate(b[k],b[k+1],b[k-1],b[k+2],x-k)

func point(i: int) -> float:
    if not points.has(i):
        if points.size()>=4096: points.clear()
        var t := i*STEP-LAG
        points[i] = ZERO+shifted(t+LAG_SWING*tanh(shifted(t)/1.3))
    return points[i]

func sample(at: float) -> float:
    var x := at/STEP
    var i := floori(x)
    return cubic_interpolate(point(i),point(i+1),point(i-1),point(i+2),x-i)

func slope(at: float) -> float:
    return (sample(at+30.)-sample(at-30.))/60.

# Search across midnight before assigning each extremum to ONE UK day.
func turns(first: int, end: int) -> Array:
    return extrema(self,days,first,end)

# The almanac strip and the weather-adjusted river have distinct caches.
static func extrema(curve,cache: Dictionary,first: int,end: int) -> Array:
    if cache.has(first): return cache[first]
    var result := []
    var a: float = curve.sample(first-2*STEP)
    var b: float = curve.sample(first-STEP)
    for i in range(first/STEP,end/STEP+2):
        var c: float = curve.sample(i*STEP)
        var high := a<b and b>=c
        if high or (a>b and b<=c):
            var left := (i-2)*STEP
            var right := i*STEP
            while right-left>1:
                var mid := (left+right)/2
                if (curve.slope(mid)>0.)==high: left = mid
                else: right = mid
            if right>=first and right<end:
                result.append({"utc":right,"high":high,"level":curve.sample(right)})
        a = b
        b = c
    if cache.size()>=64: cache.clear()
    cache[first] = result
    return result
