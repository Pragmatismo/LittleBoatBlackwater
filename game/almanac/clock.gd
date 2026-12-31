extends RefCounted
const SkyTime = preload("res://almanac/sky.gd")
const Gauge = preload("res://almanac/harwich.gd")
const SPAN := 14*86400
var start := Time.get_unix_time_from_datetime_string(Gauge.START)
var utc: int
var fraction := 0.
var surge := preload("res://almanac/surge.gd").new()
var tide := preload("res://almanac/tide.gd").new()
var replay_start: int # zero selects the astronomical model
var date := {}
var sun := {}
var site := SkyTime.MALDON
var zone := 0
var sampled_utc := -1
var ended := false
signal day_changed(midnight: int)

func _init():
    set_date(SkyTime.from_wall(SkyTime.stamp(2026,6,14)+615*60))

func set_date(at: int):
    restore(at,0,0.)

func replay_gauge():
    restore(start,start,0.)

func restore(at: int,anchor: int,partial: float):
    utc = at
    fraction = partial
    replay_start = start if anchor==start else 0
    sampled_utc = -1
    advance(0.)

func advance(seconds: float):
    fraction += seconds
    var whole := floori(fraction+.00000001)
    utc += whole
    fraction -= whole
    ended = replay_start!=0 and utc>=replay_start+SPAN
    if ended:
        utc = replay_start+SPAN
        fraction = 0.
    if utc!=sampled_utc:
        var previous: int = date.get("midnight",-1)
        date = SkyTime.civil(utc)
        zone = 3600 if date.zone=="BST" else 0
        sun = SkyTime.sun(utc,site)
        sampled_utc = utc
        if previous!=date.midnight: day_changed.emit(date.midnight)

func local_minutes() -> float:
    return (posmod(utc+zone,86400)+fraction)/60.

func sample(at: float) -> float:
    if not replay_start: return tide.sample(at)+surge.height(at)
    return gauge(at)

func gauge(at: float) -> float:
    var x := clampf((at-start)/Gauge.STEP,0.,Gauge.LEVELS.size()-1.)
    var i := mini(floori(x),Gauge.LEVELS.size()-2)
    return lerpf(Gauge.LEVELS[i],Gauge.LEVELS[i+1],x-i)

func slope(at: float) -> float:
    if not replay_start: return tide.slope(at)+(surge.height(at+30.)-surge.height(at-30.))/60.
    var lo := maxf(replay_start,at-450.)
    var hi := minf(replay_start+SPAN,at+450.)
    return (sample(hi)-sample(lo))/maxf(1.,hi-lo)

func state_at(at: int,location: Vector2) -> Dictionary:
    var inside := not replay_start or (at>=start and at<=start+SPAN)
    return {"sun":SkyTime.sun(at,location),"moon":SkyTime.lunar(at,location),"utc":at,"site":location,
        "osea_prediction":tide.sample(at),"datum":"m AOD","residual":null,
        "weather_adjustment":null if replay_start or not surge.wind else surge.height(at),
        "weather_parts":null if replay_start or not surge.wind else surge.parts(at),"local_adjustment":null,
        "harwich_observation":gauge(at) if at>=start and at<=start+SPAN else null,
        "level":sample(at) if inside else null,"wind":null,"cloud":null,
        "source":source() if inside else "Outside replay"}

func source() -> String:
    return "Harwich E71439   ·   gauge replay" if replay_start else ("Osea   ·   tide + weather" if surge.wind else "Osea   ·   astronomical estimate")

func next_turn() -> Dictionary:
    for day in [date.midnight,date.midnight+86400]:
        for e in turns(day):
            if e.utc>utc: return e
    return {}

func turns(midnight: int) -> Array:
    var result := []
    var first := SkyTime.from_wall(midnight)
    var end := SkyTime.from_wall(midnight+86400)
    if not replay_start:
        if not surge.wind: return tide.turns(first,end)
        surge.sync()
        return tide.extrema(self,surge.days,first,end)
    var series := Gauge.LEVELS
    # Keep the strongest extremum within three hours. Ignore small reversals
    # in 15-minute means. A flat crest uses the first matching sample.
    var candidates := []
    for i in range(1,series.size()-1):
        var high: bool = series[i]>series[i-1] and series[i]>=series[i+1]
        var low: bool = series[i]<series[i-1] and series[i]<=series[i+1]
        if not high and not low: continue
        var peak := true
        for j in range(maxi(0,i-12),mini(series.size(),i+13)):
            if (high and series[j]>series[i]) or (low and series[j]<series[i]):
                peak = false
                break
        if not peak: continue
        var when := replay_start+i*Gauge.STEP
        if candidates and when-candidates[-1].utc<3*3600: continue
        candidates.append({"utc":when,"high":high,"level":series[i]})
        if when>=first and when<end: result.append(candidates[-1])
    return result
