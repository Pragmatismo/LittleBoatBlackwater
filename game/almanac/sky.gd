## Geometric solar centre. All timestamps are UTC Unix seconds.
extends RefCounted
const HYTHE := Vector2(1788,2140)
const MALDON := Vector2(51.72966415,.68886123)
const MONTHS := ["January","February","March","April","May","June","July","August","September","October","November","December"]
const WEEK := ["Sunday","Monday","Tuesday","Wednesday","Thursday","Friday","Saturday"]
const PHASES := ["New moon","Waxing crescent","First quarter","Waxing gibbous","Full moon","Waning gibbous","Last quarter","Waning crescent"]
const DAY := 86400
const J2000 := 946728000
const ALTITUDES := [-18.,-12.,-6.,-.833]

# Linearisation of EPSG:27700 to WGS84 at the Hythe, using PROJ.
static func lat_lon(at: Vector2) -> Vector2:
    var km := (at-HYTHE)/1000.
    return MALDON+Vector2(-.000332,.01446295)*km.x+Vector2(-.00898121,-.00053308)*km.y

static func stamp(y: int,m: int,d: int) -> int:
    return Time.get_unix_time_from_datetime_dict({"year":y,"month":m,"day":d})

static func last_day(y: int,m: int) -> int:
    return Time.get_date_dict_from_unix_time((stamp(y+1,1,1) if m==12 else stamp(y,m+1,1))-DAY).day

static func transition(y: int,m: int) -> int:
    var end := stamp(y,m,31)
    return end-int(Time.get_date_dict_from_unix_time(end).weekday)*DAY+3600

# Modern UK rules, applied prospectively to developer scenarios.
static func offset(utc: int) -> int:
    var y: int = Time.get_date_dict_from_unix_time(utc).year
    return 3600 if utc>=transition(y,3) and utc<transition(y,10) else 0

static func from_wall(wall: int,second_occurrence:=false) -> int:
    if offset(wall-3600)==3600 and not (second_occurrence and offset(wall)==0):
        return wall-3600
    # A missing spring hour advances to the matching minute of 02:00 BST.
    return wall

static func civil(utc: int) -> Dictionary:
    var shift := offset(utc)
    var date := Time.get_datetime_dict_from_unix_time(utc+shift)
    date.zone = "BST" if shift else "GMT"
    date.midnight = stamp(date.year,date.month,date.day)
    return date

# Keep a late turn printed on the day it belongs to. Round in UTC before
# applying the civil offset so no clock-change gap is ever printed.
static func turn_time(utc: int) -> Dictionary:
    var exact := civil(utc)
    var rounded := civil(utc+30)
    return rounded if rounded.midnight==exact.midnight else exact

static func hm(minutes: float) -> String:
    var n := posmod(roundi(minutes),1440)
    return "%02d:%02d"%[n/60,n%60]

static func date_label(date: Dictionary) -> String:
    return "%d %s %d"%[date.day,MONTHS[date.month-1].left(3),date.year]

# Low-order solar longitude, obliquity and equation of time (USNO).
# Return [declination in radians, equation in minutes, longitude in radians].
static func elements(utc: float) -> PackedFloat64Array:
    var n := (utc-J2000)/DAY
    var g := deg_to_rad(fposmod(357.529+.98560028*n,360.))
    var l := deg_to_rad(fposmod(280.459+.98564736*n,360.))
    var lambda_sun := l+deg_to_rad(1.915*sin(g)+.020*sin(2.*g))
    var eps := deg_to_rad(23.439-.00000036*n)
    var ra := atan2(cos(eps)*sin(lambda_sun),cos(lambda_sun))
    return PackedFloat64Array([asin(sin(eps)*sin(lambda_sun)),4.*rad_to_deg(wrapf(l-ra,-PI,PI)),lambda_sun])

static func sun(utc: float,site:=MALDON) -> Dictionary:
    var e := elements(utc)
    var h := deg_to_rad(fposmod(utc,DAY)/240.-180.+site.y+e[1]*.25)
    var lat := deg_to_rad(site.x)
    var east := -cos(e[0])*sin(h)
    var north := sin(e[0])*cos(lat)-cos(e[0])*cos(h)*sin(lat)
    var up := sin(e[0])*sin(lat)+cos(e[0])*cos(h)*cos(lat)
    var bearing := fposmod(atan2(east,north),TAU)
    var convergence := deg_to_rad(site.y+2.)*sin(lat)
    var dir := Vector3(east,up,-north).rotated(Vector3.UP,convergence)
    return {"altitude":rad_to_deg(asin(up)),"azimuth":rad_to_deg(bearing),"direction":dir,"power":maxf(0.,up)}

# Rising boundaries in order, followed by their evening counterparts.
# Zero and 1440 meet at midnight when the Sun never reaches a threshold.
static func boundaries(midnight: int) -> PackedFloat64Array:
    var result := PackedFloat64Array()
    result.resize(8)
    var lat := deg_to_rad(MALDON.x)
    for i in 8:
        var side := -1 if i<4 else 1
        var altitude: float = ALTITUDES[mini(i,7-i)]
        var minute := (0. if side<0 else 1440.) if altitude==-18. else 720.
        for step in 3:
            var e := elements(midnight+minute*60.)
            var cosine := (sin(deg_to_rad(altitude))-sin(lat)*sin(e[0]))/(cos(lat)*cos(e[0]))
            if cosine<=-1.:
                minute = -60. if side<0 else 1440.
                break
            minute = 720.-4.*MALDON.y-e[1]+side*4.*rad_to_deg(acos(cosine))
        result[i] = clampf(minute+offset(midnight+roundi(minute*60.))/60.,0.,1500. if i==7 else 1440.)
    return result

# Mean equator of date -> local grid. The three rows are east, up, south.
static func horizon(utc: float,site: Vector2) -> Basis:
    var t := deg_to_rad(fposmod(280.46061837+360.98564736629*((utc-J2000)/DAY)+site.y,360.))
    var lat := deg_to_rad(site.x)
    var meridian := Vector3(cos(t),sin(t),0.)
    var pole := Vector3.BACK
    var east := Vector3(-sin(t),cos(t),0.)
    var up := meridian*cos(lat)+pole*sin(lat)
    var south := meridian*sin(lat)-pole*cos(lat)
    return Basis(east,up,south).transposed().rotated(Vector3.UP,deg_to_rad(site.y+2.)*sin(lat))

static func precession(utc: float) -> Basis:
    var t := (utc-J2000)/(36525.*DAY)
    var scale := deg_to_rad(t/3600.)
    var zeta := scale*(2306.2181+t*(.30188+.017998*t))
    var z := scale*(2306.2181+t*(1.09468+.018203*t))
    var theta := scale*(2004.3109-t*(.42665+.041833*t))
    return Basis(Vector3.BACK,z)*Basis(Vector3.DOWN,theta)*Basis(Vector3.BACK,zeta)

static func sphere(lon: float,lat: float) -> Vector3:
    return Vector3(cos(lon)*cos(lat),sin(lon)*cos(lat),sin(lat))

# Truncated lunar series in the ecliptic of date. Use a nominal TT-UTC
# offset for orbital motion only. Earth rotation always uses game UTC.
static func lunar(utc: float,site:=MALDON) -> Dictionary:
    var n := (utc+69.-J2000)/DAY
    var t := n/36525.
    var l := deg_to_rad(218.3164477+13.17639648*n-.001579*t*t)
    var m := deg_to_rad(134.9633964+13.06499295*n+.008741*t*t)
    var d := deg_to_rad(297.8501921+12.19074912*n-.001882*t*t)
    var f := deg_to_rad(93.272095+13.22935024*n-.003654*t*t)
    var g := deg_to_rad(357.5291092+.98560028*n)
    var dl := 6.288774*sin(m)+1.274027*sin(2*d-m)+.658314*sin(2*d)+.213618*sin(2*m)
    dl += -.185116*sin(g)-.114332*sin(2*f)+.058793*sin(2*d-2*m)+.057066*sin(2*d-g-m)
    dl += .053322*sin(2*d+m)+.045758*sin(2*d-g)-.040923*sin(g-m)-.03472*sin(d)
    dl += -.030383*sin(g+m)+.015327*sin(2*d-2*f)-.012528*sin(2*f+m)+.01098*sin(m-2*f)
    dl += .010675*sin(4*d-m)+.010034*sin(3*m)+.008548*sin(4*d-2*m)-.007888*sin(2*d+g-m)
    dl += -.006766*sin(2*d+g)-.005163*sin(d-m)+.004987*sin(d+g)+.004036*sin(2*d-g+m)
    dl += .003994*sin(2*d+2*m)+.003958*sin(deg_to_rad(119.75+131.849*t))+.001962*sin(l-f)
    var lat := 5.128122*sin(f)+.280602*sin(m+f)+.277693*sin(m-f)+.173237*sin(2*d-f)
    lat += .055413*sin(2*d-m+f)+.046271*sin(2*d-m-f)+.032573*sin(2*d+f)+.017198*sin(2*m+f)
    lat += .009266*sin(2*d+m-f)+.008822*sin(2*m-f)+.008216*sin(2*d-g-f)-.006432*sin(2*d-2*m-f)
    lat += .0042*sin(2*d+m+f)+.003359*sin(2*d+g-f)+.002463*sin(2*d-g-m+f)-.002235*sin(l)
    var km := 385000.56-20905.36*cos(m)-3699.11*cos(2*d-m)-2955.97*cos(2*d)-569.93*cos(2*m)
    km += 48.89*cos(g)-3.15*cos(2*f)+246.16*cos(2*d-2*m)-152.14*cos(2*d-g-m)
    km += -170.73*cos(2*d+m)-204.59*cos(2*d-g)-129.62*cos(g-m)+108.74*cos(d)+104.75*cos(g+m)
    var lon := fposmod(l+deg_to_rad(dl),TAU)
    var ecliptic := horizon(utc,site)*Basis(Vector3.RIGHT,deg_to_rad(23.439291-.0130042*t))
    var position := ecliptic*sphere(lon,deg_to_rad(lat))*km-Vector3.UP*6371.
    var dir := position.normalized()
    var sunlight: Vector3 = (sun(utc,site).direction*149597870.-position).normalized()
    var phase := fposmod(lon-elements(utc)[2],TAU)/TAU
    # Mean synchronous rotation leaves the maria rocking slightly (optical libration).
    var pole := ecliptic*sphere(l-f+PI/2.,deg_to_rad(88.4576))
    var prime := (ecliptic*sphere(l+PI,0.)).slide(pole).normalized()
    return {"phase":phase,"distance_km":km,"lit":.5-.5*dir.dot(sunlight),"direction":dir,
        "altitude":rad_to_deg(asin(dir.y)),"radius":asin(1737.4/position.length()),
        "sunlight":sunlight,"texture_frame":Basis(prime,pole.cross(prime),pole).transposed()}

static func moon(utc: float) -> float:
    return lunar(utc).phase

# Geometric centre crossings in a UK civil day, including 23/25-hour days.
# A missing crossing stays absent. Never borrow one from the next day.
static func lunar_crossings(midnight: int,site: Vector2) -> Dictionary:
    var events := {}
    var start := from_wall(midnight)
    var end := from_wall(midnight+DAY)
    var above: bool = lunar(start,site).altitude>=0.
    for step in range(start+900,end+1,900):
        var next: bool = lunar(step,site).altitude>=0.
        if above!=next:
            var lo := step-900
            var hi := step
            while hi-lo>1:
                var middle := (lo+hi)/2
                if (lunar(middle,site).altitude>=0.)==next: hi = middle
                else: lo = middle
            if hi<end: events["rise" if next else "set"] = hi
        above = next
    return events
