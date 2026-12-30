## Monthly coastal reference values. Sources, periods and gaps in lab/weather.
extends RefCounted
const A = preload("res://almanac/sky.gd")
# Shoeburyness, Landwick 1991–2020. Daily max/min °C, bright sunshine hours,
# rain mm, days >=1 mm, 10 m wind kn. Last column Leigh 1971–2000 SST °C.
const MONTHS := [
    [7.83,2.68,70.51,43.03,9.53,10.23,5.1],
    [8.26,2.41,88.89,36.05,8.33,10.04,5.6],
    [10.57,3.70,136.80,32.69,7.83,9.67,7.3],
    [13.50,5.37,200.43,36.14,7.53,8.97,9.6],
    [16.59,8.34,241.22,41.55,7.53,8.84,13.6],
    [19.78,11.23,243.27,44.10,7.83,8.32,16.5],
    [22.33,13.57,257.04,41.09,7.27,8.23,18.9],
    [22.37,13.78,212.19,48.61,7.13,8.43,19.2],
    [19.40,11.54,162.40,42.97,7.47,8.71,16.6],
    [15.31,8.91,129.95,57.78,10.17,9.38,13.2],
    [11.10,5.49,84.70,53.96,10.63,9.33,8.7],
    [8.37,3.17,56.91,48.81,10.73,9.85,6.3]
]

# Interpolate between actual month centres, including February in leap years.
static func normals(utc: int) -> Dictionary:
    var d := Time.get_date_dict_from_unix_time(utc)
    var n := A.last_day(d.year,d.month)
    var mid := A.stamp(d.year,d.month,1)+43200*n
    var step := 1 if utc>=mid else -1
    var adj := Time.get_date_dict_from_unix_time(mid+step*28*A.DAY)
    var days := A.last_day(adj.year,adj.month)
    var f := absf(utc-mid)/(43200.*(n+days))
    var a: Array = MONTHS[d.month-1]
    var b: Array = MONTHS[adj.month-1]
    var wet := lerpf(a[4]/n,b[4]/days,f)
    return {"hi":lerpf(a[0],b[0],f),"lo":lerpf(a[1],b[1],f),
        "sun":lerpf(a[2]/n,b[2]/days,f),"wet":wet,"mm":lerpf(a[3]/a[4],b[3]/b[4],f),
        "wind":lerpf(a[5],b[5],f)*1852./3600.,"sea":lerpf(a[6],b[6],f)}
