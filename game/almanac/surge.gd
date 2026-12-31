## Regional weather contribution in metres. See lab/tide/README.md.
## x pressure, y delayed shelf transport, z wind along the estuary.
extends RefCounted
const SITE := Vector2(7600,3228)
const STEP := 900
var wind
var signature := []
var forcing := {}
var levels := {}
var days := {}
var weights := PackedVector3Array()

func _init():
    # Finite response kernels, normalised to the steady forcing. Keep the
    # newest two taps empty so even cubic interpolation uses only past air.
    var sums := Vector3.ZERO
    for i in 41:
        var h := i*.25
        var t := maxf(0.,h-.25)
        var w := Vector3(t*exp(-t/.36),pow(maxf(h-1.,0.),3)*exp(-h/1.35),t*exp(-t/.72))
        w *= 1.-smoothstep(8.,10.,h)
        weights.append(w)
        sums += w
    for i in weights.size(): weights[i] /= sums

func sync():
    var key: Array = wind.weather.settings()
    if wind.weather.mode==wind.Weather.MANUAL:
        key.append_array([wind.speed,wind.from_deg,wind.sea_edits])
    if signature==key: return
    signature=key.duplicate(true)
    forcing.clear()
    levels.clear()
    days.clear()

static func equilibrium(hpa: float,speed: float,from_true: float) -> Vector3:
    var angle := deg_to_rad(from_true)
    var stress := 1.225*.00155*speed*speed
    return Vector3((1013.25-hpa)*100.,stress*190000./24.*cos(angle),
        stress*14000./4.*sin(angle))/(1025.*9.81)

func air(i: int) -> Vector3:
    if forcing.has(i): return forcing[i]
    var at := i*STEP
    var value: Vector3
    if wind.weather.mode==wind.Weather.MANUAL:
        # Manual dials are at deck height. Integrate [at-STEP,at)
        # exactly, including short shifts and the last instant before an edit.
        var left := at-STEP
        value=Vector3.ZERO
        for edit in wind.sea_edits:
            var edge := mini(at,edit[0])
            if edge>left:
                value+=equilibrium(1013.25,edit[1]/.84,edit[2])*(edge-left)
                left=edge
            if left==at: break
        value+=equilibrium(1013.25,wind.speed/.84,wind.from_deg)*(at-left)
        value/=STEP
    else:
        var a: Dictionary=wind.weather.field(at,SITE)
        value=equilibrium(a.pressure,a.wind_speed,a.wind_from)
    if forcing.size()>=1024: forcing.clear()
    forcing[i]=value
    return value

func point(i: int) -> Vector3:
    if not levels.has(i):
        var v := Vector3.ZERO
        for j in range(2,40): v += weights[j]*air(i-j)
        if levels.size()>=768: levels.clear()
        levels[i]=v
    return levels[i]

func parts(at: float) -> Vector3:
    if not wind: return Vector3.ZERO
    sync()
    var x := at/STEP
    var i := floori(x)
    return point(i).cubic_interpolate(point(i+1),point(i-1),point(i+2),x-i)

func height(at: float) -> float:
    return parts(at).dot(Vector3.ONE)
