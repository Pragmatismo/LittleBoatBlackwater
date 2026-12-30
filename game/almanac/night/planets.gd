## Truncated VSOP87 series from Astronomy Engine. See NOTICES.md.
extends RefCounted
const A = preload("res://almanac/sky.gd")
const NAMES := ["Mercury","Venus","Earth","Mars","Jupiter","Saturn","Uranus","Neptune"]
const H := [-.6,-4.47,0.,-1.52,-9.4,-8.91,-7.19,-6.87]
const COLOURS := ["fff1d7","fff6dc","","ffa07b","ffefcf","ffe6ab","acebe4","96baff"]
var series: Array = JSON.parse_string(FileAccess.get_file_as_string("res://almanac/night/orbits.json"))

func value(orders: Array,t: float) -> float:
    var total := 0.
    for i in range(orders.size()-1,-1,-1):
        total *= t
        for term in orders[i]:
            total += term[0]*cos(term[1]+term[2]*t)
    return total

func orbit(index: int,t: float) -> Vector3:
    var p: Array = series[index]
    return A.sphere(value(p[0],t),value(p[1],t))*value(p[2],t)

# Visual magnitudes are illustrative. In particular we omit Saturn's ring tilt.
func magnitude(i: int,body: Vector3,ray: Vector3) -> float:
    var angle := rad_to_deg(body.angle_to(ray))
    var correction := angle*.005
    if i==0: correction = .0498*angle-.000488*angle*angle+.00000302*pow(angle,3.)
    if i==1: correction = .0103*angle+.00000038*pow(angle,3.)
    if i==3: correction = .016*angle
    return H[i]+5.*log(body.length()*ray.length())/log(10.)+correction

func positions(utc: float,site: Vector2) -> Array:
    var result := []
    var t := (utc+69.-A.J2000)/(365250.*A.DAY)
    var earth := orbit(2,t)
    var rotate := A.horizon(utc,site)*A.precession(utc)*Basis(Vector3.RIGHT,deg_to_rad(23.439291))
    for i in NAMES.size():
        if i==2: continue
        var distance := orbit(i,t).distance_to(earth)
        var body := orbit(i,t-distance*.00577552/365250.)
        var ray := body-earth
        var dir := (rotate*ray-Vector3.UP*.00004259).normalized()
        result.append({"name":NAMES[i],"direction":dir,"mag":magnitude(i,body,ray),"colour":Color(COLOURS[i])})
    return result
