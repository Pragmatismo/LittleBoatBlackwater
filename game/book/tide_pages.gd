extends RefCounted
const A = preload("res://almanac/sky.gd")
const SEA := Color("c0d9cc")
const NIGHT := Color("203c46")
var second := -1
var first_day := -1
var strip := []
var outline := PackedVector2Array()
var selected := 0

func disc(r,p: Vector2,age: float):
    r.draw_circle(p,11,r.RULE)
    r.draw_circle(p,10,NIGHT)
    var k := cos(TAU*age)
    for j in range(-9,10):
        var w := sqrt(90.-j*j)
        r.draw_line(p+Vector2(w*k if age<.5 else -w,j),p+Vector2(w if age<.5 else -w*k,j),r.PAPER,1.2)

# The band encloses the high and low waters. Each day has equal width,
# even at a change of clocks. Never splice a gauge record into this strip.
func prepare(c):
    var start: int = c.date.midnight-7*A.DAY
    if start==first_day: return
    first_day = start
    strip.clear()
    var previous := 0.
    var highs := PackedVector2Array()
    var lows := PackedVector2Array()
    for i in range(-1,15):
        var day := start+i*A.DAY
        var a := A.from_wall(day)
        var b := A.from_wall(day+A.DAY)
        var events := []
        for e in c.tide.turns(a,b):
            var t := A.turn_time(e.utc)
            events.append([e.high,"%02d:%02d %s"%[t.hour,t.minute,t.zone],e.level,absf(e.level-previous)])
            previous = e.level
            if i<0: continue
            var p := Vector2(747.+34.*(i+float(e.utc-a)/(b-a)),302.-29.*e.level)
            if e.high: highs.append(p)
            else: lows.append(p)
        if i>=0:
            var noon := A.from_wall(day+43200)
            strip.append([A.civil(noon),A.moon(noon),events])
    lows.reverse()
    outline = highs+lows

func fortnight(r):
    var text: Array = r.book.tides
    r.label_at(84,132,text[0][0],40,r.INK,550)
    r.prose(87,171,541,text[0][1],23,249)
    for i in 3:
        var y: int = [282,420,564][i]
        r.label_at(87,y,text[i+1][0],26,r.TEAL)
        r.prose(87,y+27,541,text[i+1][1],21,[390,535,641][i])
    prepare(r.clock)
    r.label_at(720,129,"The swing of the tide",38,r.INK,556)
    r.small(720,159,"O S E A     /     A S T R O N O M I C A L   E S T I M A T E",14,r.TEAL,556)
    selected = clampi(int((r.pointer.x-747.)/34.),0,14) if Rect2(747,166,510,247).has_point(r.pointer) else 7
    r.draw_rect(Rect2(747+34*selected,167,34,247),Color("eddfbd"))
    r.draw_colored_polygon(outline,SEA)
    for j in [-2,0,2]:
        var y: int = 302-j*29
        r.line(747,y,1257,y,Color("91a999"),1.)
        r.small(710,y+5,"%+d"%j if j else "0",14,r.TEAL,35)
    for p in outline: r.draw_circle(p,2.2,r.TEAL)
    for i in strip.size():
        var x := 764+34*i
        disc(r,Vector2(x,185),strip[i][1])
        r.small(x-16,407,str(strip[i][0].day),16,r.RUST if i==7 else r.INK,32)
    var row: Array = strip[selected]
    r.small(721,438,A.date_label(row[0])+"    ·    "+A.PHASES[roundi(row[1]*8)%8],19,r.RUST,555)
    r.line(734,449,1258,449)
    for i in row[2].size():
        var e: Array = row[2][i]
        var y: int = 473+i*26
        r.small(747,y,"HIGH" if e[0] else "LOW",15,r.TEAL)
        r.small(820,y,e[1],16,r.INK)
        r.small(942,y,"%+.2f m"%e[2],16,r.INK,99)
        r.small(1053,y,("Rise" if e[0] else "Fall")+"  %.2f m"%e[3],16,r.TEAL,190)
    r.small(721,601,"Point at a day   ·   Heights above Ordnance Datum",16,r.TEAL,555)
    r.small(721,624,"Rise or fall since the previous turn   ·   Game only",15,r.INK,555)
    r.small(721,646,"T    /    Turn to the live page",16,r.RUST,555)

func live(r):
    var c = r.clock
    second = c.utc
    var now: float = c.utc+c.fraction
    var replay: bool = c.replay_start!=0
    var location := "Blackwater"
    var local := "No separate creek delay"
    if r.trial:
        var water = r.trial.water
        var p: Vector2 = r.trial.craft.position
        location = water.margin.area(p) if water.regional else ("Maldon" if water.maldon else "Fleet")
        var clearance: float = r.trial.craft.clearance
        var point: String = r.trial.craft.point_name()
        local = ("%.2f m under %s"%[clearance,point] if clearance>0 else point.capitalize()+" on the bed")
        local += "   ·   "+water.Region.Stream.describe(water.flow(p))
    r.label_at(83,131,location,36,r.INK,554)
    var d: Dictionary = c.date
    r.small(83,166,"%s    ·    %02d:%02d %s"%[A.date_label(d),d.hour,d.minute,d.zone],19,r.RUST,554)
    var rate: float = c.slope(now)*3600.
    var trend := "near the turn" if absf(rate)<.03 else ("rising" if rate>0. else "falling")
    r.draw_rect(Rect2(87,191,545,244),NIGHT)
    r.small(87,220,c.source(),17,r.PAPER,545)
    curves(r,140,318,now,21.,c)
    r.label_at(83,480,"%+.2f m AOD   ·   %s"%[c.sample(now),trend],32,r.INK,554)
    r.small(83,513,"Change in height   %+.2f m per hour"%rate,18,r.TEAL,554)
    var next: Dictionary = c.next_turn()
    if next:
        var when := A.turn_time(next.utc)
        var turn := "High" if next.high else "Low"
        r.small(83,540,"%s   ·   %d %s   %02d:%02d %s   ·   %+.2f m AOD"%[turn,when.day,A.MONTHS[when.month-1].left(3),when.hour,when.minute,when.zone,next.level],17,r.RUST,554)
    r.prose(95,571,525,"The replay uses measured water at Harwich, weather and all. The opposite figure is a separate Osea estimate. Their difference cannot tell us the surge." if replay else "Dashes follow the astronomical tide. Green follows the river. Zero is a survey level called Ordnance Datum. Below it you may still have plenty of water under the keel.",22,628)
    r.small(83,648,"Aboard Aquarius only    ·    Never for navigation",15,r.RUST,554)
    var distance := roundi(A.lunar(c.utc).distance_km/1000.)*1000
    var readings := ["Osea  %+.2f m AOD   ·   Earth to Moon  ≈ %d km"%[c.tide.sample(now),distance],
        "Already in the gauge   ·   No separate value" if replay else "Weather   %+.1f cm   ·   A for the breakdown"%(100.*c.surge.height(now)),local]
    for i in 3:
        var y := 128+i*187
        var item: Array = r.book.tides[4+i]
        r.label_at(734,y,item[0],31,r.INK)
        r.prose(734,y+36,524,item[1],22,y+104)
        r.small(734,y+135,readings[i],18,r.RUST,526)
        if i<2: r.line(734,y+150,1260,y+150)

func sources(r):
    for side in 2:
        var x := 88+638*side
        r.label_at(x,133,["How we know","Field notes & starlight"][side],37,r.INK,541)
        for i in 3:
            var y := 178+i*163
            var entry: Array = r.book.methods[side*3+i]
            r.label_at(x,y,entry[0],26,r.TEAL)
            r.prose(x,y+28,540,entry[1],21,y+131)
            if i<2: r.line(x,y+143,x+537,y+143)

# Two aligned traces with separate units. Each instant uses the same chart
# position, even if Aquarius is moving as the player reads.
func streams(r):
    var c = r.clock
    second=c.utc
    for i in 4:
        var item: Array = r.book.streams[i]
        var y: int = [133,269,405,543][i]
        r.label_at(85,y,item[0],36 if i==0 else 26,r.INK if i==0 else r.TEAL,544)
        r.prose(89,y+30,537,item[1],21,y+103)
    r.label_at(720,131,"Two journeys",39,r.INK,560)
    if not r.trial or not r.trial.water.regional:
        r.prose(753,225,488,"Open this page on the upper Blackwater to compare the height of the tide with the speed of the stream beneath Aquarius.")
        return
    var w = r.trial.water
    var p: Vector2 = r.trial.craft.position
    var bed: float = w.bottom(p)
    r.small(723,163,w.margin.area(p)+"   ·   At this spot for twelve hours",17,r.TEAL,551)
    var hover := Rect2(766,170,490,352).has_point(r.pointer)
    var cursor := clampi(roundi((r.pointer.x-770.)/4.),0,120) if hover else 30
    var when := second+(cursor-30)*360
    var date := A.civil(when)
    var stamp := "%d %s   %02d:%02d %s"%[date.day,A.MONTHS[date.month-1].left(3),date.hour,date.minute,date.zone]
    var reading := "Outside replay"
    r.draw_rect(Rect2(725,180,545,342),NIGHT)
    r.small(746,205,"HEIGHT    /    m AOD",14,SEA)
    r.small(746,357,"STREAM    /    knots",14,r.GOLD)
    for i in 5:
        var x:=770+120*i
        r.line(x,218,x,484,Color("527175"))
        r.small(x-25,509,["−3 h","Now","+3 h","+6 h","+9 h"][i],14,r.PAPER,50)
    for mark in [-2,0,2]:
        var y: int=272-mark*18
        r.line(770,y,1250,y,Color("527175"))
        r.small(732,y+5,str(mark),14,SEA,32)
    for mark in 4:
        var y:=483-mark*37
        r.line(770,y,1250,y,Color("527175"))
        r.small(732,y+5,str(mark),14,r.GOLD,32)
    var prev_h := Vector2.INF
    var prev_v := Vector2.INF
    for i in 121:
        var t := second+(i-30)*360
        if c.replay_start and (t<c.start or t>c.start+c.SPAN): continue
        var level: float=c.sample(t)
        var v: Vector2=w.regional_flow(p,level,c.slope(t))
        var x:=770.+4.*i
        var h:=Vector2(x,272.-level*18.)
        var speed:=Vector2(x,483.-v.length()*1.943844*37.)
        if prev_h!=Vector2.INF: r.draw_line(prev_h,h,SEA,2.4,true)
        prev_h=h
        if level>bed:
            if prev_v!=Vector2.INF: r.draw_line(prev_v,speed,r.GOLD,2.4,true)
            prev_v=speed
        else: prev_v=Vector2.INF
        if i==cursor:
            r.line(x,216,x,484,r.PAPER)
            r.draw_circle(h,4.5,r.PAPER)
            if level>bed: r.draw_circle(speed,4.5,r.PAPER)
            reading="%+.2f m AOD   ·   "%level+(w.Region.Stream.describe(v) if level>bed else "Exposed")
    r.small(722,551,stamp+"   /   "+reading,18,r.RUST,556)
    r.prose(742,582,518,"Trace a crest down to the gold line. Has the stream turned yet? A gap in gold marks exposed ground. Point along the curves to read the figures.",21,620)
    r.small(722,649,"Model only    ·    M then J on the chart shows the set",15,r.TEAL,556)

# Three elapsed hours astern and nine ahead, including UK clock changes.
# Never compare the Harwich recording against another station.
func curves(r,x: int,y: int,now: float,scale: float,c):
    for j in [-2,0,2]:
        var row: float = y-scale*j
        r.line(x,row,x+468,row,Color("567576"))
        r.small(x-48,row+5,str(j),14,SEA,38)
    var river := PackedVector2Array()
    var sky := PackedVector2Array()
    for i in 145:
        var at := now+(i-36)*300.
        if c.replay_start and (at<c.start or at>c.start+c.SPAN): continue
        var u := x+i*3.25
        river.append(Vector2(u,y-scale*c.sample(at)))
        if not c.replay_start: sky.append(Vector2(u,y-scale*c.tide.sample(at)))
    if river.size()>1: r.draw_polyline(river,Color("91e3ca"),3.,true)
    for i in range(0,sky.size()-2,4): r.draw_line(sky[i],sky[i+2],r.PAPER,1.45,true)
    for i in 5:
        r.small(x+i*117-32,y+97,["−3 h","Now","+3 h","+6 h","+9 h"][i],15,r.GOLD if i==1 else SEA,64)
    r.line(x+117,y-77,x+117,y+76,r.GOLD)
    r.draw_circle(Vector2(x+117,y-scale*c.sample(now)),5,r.GOLD)
