## UK civil calendar. Abundance is relative within a species, never across species.
extends RefCounted
const SkyTime = preload("res://almanac/sky.gd")
const BANDS := [0.,.11,.67,1.]
var weights := {}
var breeding := {}
var epoch := -1
var revision := 0

static func month_weight(data: Dictionary, i: int) -> float:
    var peak := 0.
    for band in data.months: peak = maxf(peak,BANDS[int(band)])
    var weight: float = BANDS[int(data.months[i])]/peak
    if not data.counts.is_empty() and data.counts[i]!=null:
        var high := 1.
        for n in data.counts:
            if n!=null: high = maxf(high,n)
        weight *= .65+.35*sqrt(data.counts[i]/high)
    return weight

func sample(species: Dictionary,at: Dictionary, altitude: float):
    # Four twilight steps. Reassess existing territories without clearing the scene.
    var light := roundi(4.*smoothstep(-6.,4.,altitude))
    var stamp: int = at.midnight+light
    if stamp==epoch: return
    # New cells use the civil date immediately. Avoid sending a new wave
    # of arrivals into occupied cells at midnight. Revisit them at twilight.
    if epoch<0 or light>0 or epoch%86400!=light: revision += 1
    epoch = stamp
    var i: int = at.month-1
    var phase: float = (at.day-.5)/SkyTime.last_day(at.year,at.month)-.5
    var j := posmod(i+int(signf(phase)),12)
    for id in species:
        var data: Dictionary = species[id]
        var a := month_weight(data,i)
        var b := month_weight(data,j)
        # Fade in/out inside the occupied months, preserving absent months.
        weights[id] = 0. if a==0. else lerpf(a,b,absf(phase)*(2. if b==0. else 1.))
        weights[id] *= lerpf(data.night,1.,light*.25)
        if not data.dress.is_empty():
            breeding[id] = lerpf(data.dress[i],data.dress[j],absf(phase))

func form(id: String, identity: String) -> String:
    if not breeding.has(id): return id
    if id in ["pintail","mallard"] and hash([identity,"sex"])%2==0: return id+"_hen"
    if hash([identity,"moult"])%10000 < breeding[id]*10000.: return id
    return id+("_eclipse" if id in ["pintail","mallard"] else "_winter")

func chance(id: String, data: Dictionary, origin: Vector2) -> float:
    var habitat := 1.
    if id in ["swan","greylag"]:
        # Sheltered upper river and inner Lawling Creek. Adult encounters only.
        var distance := minf(origin.distance_to(Vector2(2110,2200)),origin.distance_to(Vector2(6350,6300)))
        var shelter := 1.-smoothstep(530.,1450.,distance)
        habitat = lerpf(.025,1.4,shelter) if id=="swan" else lerpf(.44,1.35,shelter)
    if id=="mallard":
        var d := minf(origin.distance_to(Vector2(2050,2160)),origin.distance_to(Vector2(6340,6340)))
        habitat = lerpf(1.48,.19,smoothstep(460.,1590.,d))
    if id=="brent":
        # Northey and the western saltings. Broad preference, no feeding polygons.
        habitat = 1.6-.95*smoothstep(650.,2100.,origin.distance_to(Vector2(3900,2650)))
    return minf(1.,weights[id]*data.density*habitat)
