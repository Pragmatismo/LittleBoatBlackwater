## One watch, with the tide referenced to Osea and weather at the boat.
extends RefCounted
const A = preload("res://almanac/sky.gd")
const NIGHT := Color("203c46")
const SEA := Color("a9e3d4")
var stamp := []
var light := PackedFloat64Array()
var moon := {}

func heading(c,now: float) -> String:
    var verb := "rising" if c.slope(now)>0. else "falling"
    var start := "The river is "+verb+". "
    if absf(c.slope(now))<.00001: start="The water level is changing very little. "
    var next: Dictionary=c.next_turn()
    if not next: return start+"That is as far as our recording goes."
    var d := A.turn_time(next.utc)
    var tomorrow := " tomorrow" if d.midnight!=c.date.midnight else ""
    return start+"%s water comes%s at %02d:%02d %s, about %.2f m %s Ordnance Datum."%[
        "High" if next.high else "Low",tomorrow,d.hour,d.minute,d.zone,absf(next.level),"above" if next.level>=0 else "below"]

func explain(c,parts: Vector3) -> String:
    if c.replay_start:
        return "The gauge at Harwich has already felt its own weather. The wind you feel aboard belongs to our story. We leave the recording alone."
    var total := parts.dot(Vector3.ONE)
    var wind := parts.y+parts.z
    var lead := "The river is keeping close to the tide table. "
    if absf(total)>=.025:
        lead="The water stands about %d cm %s the tide table. "%[roundi(absf(total)*100.),"above" if total>0. else "below"]
    if absf(wind)>.02 and wind*parts.x<0. and absf(parts.x)>.02:
        return lead+("Low pressure lifts the sea, but the wind has been drawing water away." if wind<0. else "The wind has been bringing water in against the weight of higher pressure.")
    if absf(parts.y)>.025 and parts.y*parts.z<0. and absf(parts.z)>.025:
        return lead+"The wind along the river and the slower response out at sea are pulling in opposite directions."
    if parts.y>.08 and parts.y>absf(parts.z):
        return lead+"A northerly pushes water down the North Sea. The river can still be feeling it long after the flags have dropped."
    if absf(wind)>maxf(.02,absf(parts.x)):
        return lead+"Watch the flags. Even when they hang limp again, the sea can take hours to settle."
    if absf(parts.x)>.02:
        return lead+("Low pressure has given the sea room to rise." if parts.x>0. else "Higher pressure has pressed the surface down a little.")
    return lead+"Pick a mark on a pile and see how long it takes the water to move past it."

func draw(r):
    var c=r.clock
    var now: float=c.utc+c.fraction
    var d: Dictionary=c.date
    var key := [d.midnight,c.utc/60,c.site.snapped(Vector2(.002,.002))]
    if key!=stamp:
        stamp=key
        light=A.boundaries(d.midnight)
        moon=A.lunar(c.utc,c.site)
    r.label_at(87,138,"Today’s Almanac",43,r.INK,545)
    r.small(87,173,"%s   ·   %s   ·   %02d:%02d %s"%[A.WEEK[d.weekday],A.date_label(d),d.hour,d.minute,d.zone],18,r.RUST,545)
    r.draw_rect(Rect2(87,195,545,88),NIGHT)
    for i in 3:
        var x:=98+173*i
        r.small(x,222,["SUNRISE","SUNSET","MOON LIT"][i],14,SEA,170)
        r.label_at(x,262,A.hm(light[3+i]) if i<2 else "%d%%"%roundi(100.*moon.lit),28,r.PAPER,170)
    r.tide_pages.disc(r,Vector2(592,252),moon.phase)
    r.label_at(90,328,"From the deck",29,r.TEAL)
    if r.trial:
        var w=r.trial.water
        var b=r.trial.craft
        var p: Vector2=b.position
        var site: Vector2=p if w.regional else w.Wind.Weather.ORIGIN+p
        r.weather_page.refresh(w.wind.weather,site,c.utc)
        r.prose(90,362,534,r.weather_page.note(),22,436)
        r.small(87,472,"On deck   ·   %s     /     Panels %.0f W     /     Battery %.0f%%"%[w.Wind.reading(b.air,A.lat_lon(site)),b.solar,100.*b.wh/b.capacity],17,r.RUST,545)
    r.line(90,492,624,492)
    r.label_at(90,535,"Down by the piles",29,r.TEAL)
    r.prose(90,574,531,heading(c,now),23,640)
    r.label_at(720,137,"The Harwich recording" if c.replay_start else "What the tide table missed",35,r.INK,555)
    r.small(720,171,c.source()+"    /    metres AOD",17,r.TEAL,555)
    r.draw_rect(Rect2(725,189,542,219),NIGHT)
    r.tide_pages.curves(r,779,292,now,22.,c)
    r.small(720,435,"Harwich recording only" if c.replay_start else "Green   River       ·       Dashes   Astronomy       ·       Gold   Now",16,r.TEAL,555)
    var parts := Vector3.ZERO
    if not c.replay_start:
        parts=c.surge.parts(now)
        for i in 4:
            var x:=726+i*135
            r.small(x,475,["PRESSURE","OUT AT SEA","RIVER WIND","TOGETHER"][i],14,r.RUST,132)
            r.label_at(x,506,"%+.1f cm"%(100.*(parts[i] if i<3 else parts.dot(Vector3.ONE))),22,r.INK,132)
    else:
        r.label_at(724,495,"Weather already included",25,r.TEAL,540)
    r.prose(736,547,523,explain(c,parts),21,612)
    r.small(719,648,"One regional game model   ·   Never for navigation",15,r.RUST,555)
