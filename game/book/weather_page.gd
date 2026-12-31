## Fixed-site model preview. Scrubbing never moves the world or the boat.
extends RefCounted
const Wx = preload("res://weather/atmosphere.gd")
const OSEA = preload("res://blackwater.gd").BERTHS[1]
const NOW := 36
const COUNT := 145
const STEP := 300
const LEFT := 824
const WIDTH := 432
var signature := []
var rows := []
var first := 0

func refresh(wx,p: Vector2,utc: int):
    var tile := Vector2i((p/32.).round())
    var next := [wx.settings(),tile,utc/60]
    if signature==next: return
    signature=next
    rows.clear()
    first=utc-utc%60-NOW*STEP
    for i in COUNT:
        var t := first+i*STEP
        var here: Dictionary = wx.field(t,Vector2(tile)*32.)
        var west: Dictionary = wx.field(t,Wx.ORIGIN)
        var east: Dictionary = wx.field(t,OSEA)
        rows.append({"here":here,"west":west,"east":east})

static func clock_text(at: int) -> String:
    var d := Wx.A.civil(at)
    return "%02d:%02d %s"%[d.hour,d.minute,d.zone]

func note() -> String:
    var a: Dictionary = rows[NOW].here
    var change: float = a.pressure-rows[0].here.pressure
    var trend := "The glass is fairly steady."
    if absf(change)>.5:
        trend="Pressure has %s %.1f hPa in three hours."%["fallen" if change<0 else "risen",absf(change)]
    if a.electric>.55: return "A thunderhead is crossing this reach. Listen for the gap after each flash. Press L to follow the sound back to its source."
    if a.regime=="Manual wind": return "Clear air for a wind trial. The dials set the breeze. Turn to the next page to see what reaches the deck."
    if a.visibility<1000. and a.fog>.3:
        return "Air and dew point have drawn together over the cool water. In this fog even the next mark can vanish."
    if rows[NOW].east.visibility<1000. and rows[NOW].east.fog>.3:
        return "Visibility at Osea is under a kilometre. Watch the eastern reach for fog drifting in from the sea."
    if a.regime=="Deep low":
        return trend+" The strong wind here is measured in the model at ten metres. Compare it with the sheltered wind on deck."
    if a.regime=="Sea fog bank" or (rows[NOW+12].here.fog>.45 and a.fog<.45):
        return "Moist air is crossing the colder sea. Watch the gap between air temperature and dew point as the bank comes inland."
    if a.rain>.14:
        var end := NOW+1
        while end<COUNT and rows[end].here.rain>.14: end+=1
        if end<COUNT: return trend+" The model suggests a break in the rain here around "+clock_text(first+STEP*end)+"."
        return trend+" There is little sign of a break in the rain."
    if a.clearing>.4: return trend+" Cooler air has followed the front. Watch for separate showers in the gaps behind it."
    for i in range(NOW+1,COUNT):
        if rows[i].here.rain>.14:
            var clue := "Watch for the cloud base coming down." if a.regime=="Warm front" else "Watch the sky to windward."
            return trend+" "+clue+" Rain could reach this spot around "+clock_text(first+i*STEP)+"."
    if a.regime=="Passing veil": return trend+" High cloud is spreading, but the model shows no rain here behind it."
    return trend+" The model keeps this spot mostly dry for the next nine hours."

func draw(r):
    for i in 4:
        var item: Array = r.book.weather[i]
        var y := 132+i*136
        r.label_at(85,y,item[0],36 if i==0 else 26,r.INK if i==0 else r.TEAL,544)
        r.prose(89,y+30,537,item[1],21,y+107)
    if not r.trial: return
    var w = r.trial.water
    var p: Vector2 = r.trial.craft.position
    if not w.regional: p+=Wx.ORIGIN
    var wx = w.wind.weather
    refresh(wx,p,r.clock.utc)
    var a: Dictionary = rows[NOW].here
    r.label_at(720,130,a.regime+"   ·   "+a.sky,32,r.INK,556)
    r.small(722,162,"%s    /    %.1f hPa    /    %.1f °C    /    dew %.1f °C    /    RH %d%%"%[
        clock_text(r.clock.utc),a.pressure,a.temperature,a.dew_point,roundi(a.humidity)],17,r.TEAL,552)
    r.prose(739,198,523,note(),22,265)
    r.line(730,282,1260,282)
    r.small(720,307,"MODEL PREVIEW    /    "+Wx.NAMES[wx.mode].to_upper()+"    /    FIXED POSITIONS",15,r.RUST,556)
    var index := NOW
    if Rect2(LEFT,314,WIDTH,224).has_point(r.pointer):
        index=clampi(roundi((r.pointer.x-LEFT)/3.),0,COUNT-1)
    plot(r,index)
    var b: Dictionary = rows[index].here
    var wind := "manual wind"
    if b.wind_speed!=null: wind="10 m wind from %03d°T at %.1f kn"%[posmod(roundi(b.wind_from),360),b.wind_speed*Wx.KNOTS]
    r.small(721,566,"%s   ·   %s   ·   %.1f hPa   ·   %.1f km visibility"%[
        clock_text(first+STEP*index),b.sky,b.pressure,b.visibility*.001],17,r.INK,555)
    r.small(721,593,"Here   ·   "+wind+"   ·   %.1f mm/h rain"%b.rain,17,r.TEAL,555)
    r.small(721,620,"Rain in mm/h      Hythe   %.1f      Osea   %.1f"%[rows[index].west.rain,rows[index].east.rain],16,r.TEAL,555)
    r.small(721,646,"Rust marks now. Move across for readings. L   Thunder",15,r.RUST,555)

func plot(r,index: int):
    var names := ["Pressure","Wind 10 m","High cloud","Middle","Low / fog","Rain here","Hythe","Osea"]
    for i in names.size():
        r.small(717,338+22*i,names[i],15,r.TEAL,101)
        r.draw_rect(Rect2(LEFT,322+22*i,WIDTH,19),Color("e8dfca"))
    var lo := 1100.
    var hi := 900.
    for row in rows:
        lo=minf(lo,row.here.pressure)
        hi=maxf(hi,row.here.pressure)
    var trace := PackedVector2Array()
    var speeds := PackedVector2Array()
    for j in COUNT:
        var x := LEFT+3*j
        var row: Dictionary = rows[j]
        var sky: Vector3 = row.here.cover
        trace.append(Vector2(x,339.-15.*(row.here.pressure-lo)/maxf(3.,hi-lo)))
        if row.here.wind_speed!=null:
            speeds.append(Vector2(x,361.-15.*row.here.wind_speed*Wx.KNOTS/50.))
        if j==COUNT-1: continue
        var amounts := [sky.z,sky.y,sky.x,row.here.rain,row.west.rain,row.east.rain]
        for k in amounts.size():
            var ink := Color("546374") if k<3 else Color("0b5579")
            ink.a=amounts[k] if k<3 else minf(1.,sqrt(amounts[k]/3.))
            r.draw_rect(Rect2(x,366+k*22,3,19),ink)
    r.draw_polyline(trace,r.TEAL,2.,true)
    if speeds.size()>1: r.draw_polyline(speeds,Color("9c6523"),2.,true)
    else: r.small(LEFT,359,"Manual deck wind only",14,r.TEAL,WIDTH)
    for i in 13:
        var x := LEFT+i*36
        r.line(x,323,x,500,r.RULE)
        if i%3==0: r.small(x-25,523,["−3 h","Now","+3 h","+6 h","+9 h"][i/3],15,r.INK,50)
    r.line(LEFT+3*NOW,318,LEFT+3*NOW,502,r.RUST,2.5)
    if index!=NOW: r.line(LEFT+3*index,318,LEFT+3*index,502,r.INK,1.5)
