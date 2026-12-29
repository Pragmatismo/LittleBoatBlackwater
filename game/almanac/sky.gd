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

# Dominant periodic terms of the lunar orbit. This supports the printed
# phase and a coarse direction query. Stage 3 will check a full ephemeris.
static func lunar(utc: float,site:=MALDON) -> Dictionary:
    var n := (utc-J2000)/DAY
    var m := deg_to_rad(134.9634+13.064993*n)
    var d := deg_to_rad(297.8502+12.190749*n)
    var f := deg_to_rad(93.2721+13.22935*n)
    var g := deg_to_rad(357.529+.98560028*n)
    var lon := 218.31645+13.17639648*n+6.289*sin(m)+1.274*sin(2*d-m)+.658*sin(2*d)
    lon += .214*sin(2*m)-.186*sin(g)-.114*sin(2*f)+.059*sin(2*d-2*m)
    var phase := fposmod(deg_to_rad(lon)-elements(utc)[2],TAU)/TAU
    var latitude := deg_to_rad(5.128*sin(f)+.280*sin(m+f)+.277*sin(m-f)+.173*sin(2*d-f))
    var radius := 385001.-20905.*cos(m)-3699.*cos(2*d-m)-2956.*cos(2*d)-570.*cos(2*m)
    var longitude := deg_to_rad(lon)
    var ecliptic := Vector3(cos(latitude)*cos(longitude),cos(latitude)*sin(longitude),sin(latitude))
    var equatorial := ecliptic.rotated(Vector3.RIGHT,deg_to_rad(23.439-.00000036*n))
    var ha := deg_to_rad(fposmod(280.46061837+360.98564736629*n+site.y,360.))-atan2(equatorial.y,equatorial.x)
    var dec := asin(equatorial.z)
    var lat := deg_to_rad(site.x)
    var east := -cos(dec)*sin(ha)
    var north := sin(dec)*cos(lat)-cos(dec)*cos(ha)*sin(lat)
    var up := sin(dec)*sin(lat)+cos(dec)*cos(ha)*cos(lat)-6371./radius
    var grid := Vector3(east,up,-north).normalized().rotated(Vector3.UP,deg_to_rad(site.y+2.)*sin(lat))
    return {"phase":phase,"lit":.5-.5*cos(phase*TAU),"direction":grid,"altitude":rad_to_deg(asin(grid.y))}

static func moon(utc: float) -> float:
    return lunar(utc).phase
