## Two sky fields projected from the actual star rows, plus a live watch table.
extends RefCounted
const A = preload("res://almanac/sky.gd")
const Planets = preload("res://almanac/night/planets.gd")
const NAVY := Color("132e43")
const ICE := Color("c1e6fa")
const WARM := Color("ffd092")
const FIELD := Vector2(542,261)
var minute := -1
var charts := []
var orbits := Planets.new()
var rows := []
var day := -1
var crossings := {}

func crossing(name: String) -> String:
    if not crossings.has(name): return "—"
    var local := A.civil(crossings[name])
    return "%02d:%02d %s"%[local.hour,local.minute,local.zone]

func project():
    var catalogue: Array = JSON.parse_string(FileAccess.get_file_as_string("res://almanac/night/stars.json"))
    for side in 2:
        var centre := A.sphere(deg_to_rad(84. if side else 191.),deg_to_rad(0. if side else 71.))
        var right := centre.cross(Vector3.BACK).normalized()
        var north := right.cross(centre)
        var chart := {}
        for s in catalogue:
            var ray := A.sphere(deg_to_rad(s[1]),deg_to_rad(s[2]))
            if ray.dot(centre)<.7: continue
            var q := Vector2(right.dot(ray),-north.dot(ray))
            var pixel := Vector2(357+638*side,282)+(q*653. if side else Vector2(-q.y,q.x)*473.)
            if Rect2(Vector2(92+638*side,156),FIELD-Vector2(12,12)).has_point(pixel):
                chart[int(s[0])] = [pixel,s[3],s[4]]
        charts.append(chart)

func finder(r,side: int):
    if charts.is_empty(): project()
    var chart: Dictionary = charts[side]
    var x := 86+638*side
    var box := Rect2(Vector2(x,150),FIELD)
    r.draw_rect(box,NAVY)
    r.draw_rect(box.grow(-5),Color("58717b"),false,1.)
    var path := [27989,25336,25930,24436,27366,26727,27989] if side else [67301,65378,62956,59774,58001,53910,54061,59774]
    for j in range(1,path.size()):
        r.draw_line(chart[path[j-1]][0],chart[path[j]][0],Color("6f959d"),1.25,true)
    if side:
        r.draw_line(chart[25930][0],chart[26727][0],WARM,1.2,true)
    else:
        r.draw_dashed_line(chart[54061][0],chart[11767][0],WARM,1.3,6.)
    for id in chart:
        var s = chart[id]
        var bright: bool = id in path or id in [11767,26311]
        var size := clampf(4.85-s[1]*.72,2.6,5.) if bright else clampf(2.-s[1]*.28,.42,1.7)
        var ink: Color = (WARM if s[2]>1.1 else ICE) if bright else Color("93afbf")
        if bright: r.draw_circle(s[0],size*2.3,Color(ink,.14),true,-1.,true)
        r.draw_circle(s[0],size,ink,true,-1.,true)
    var labels := [[27989,"Betelgeuse",-105,4],[24436,"Rigel",12,4],[26727,"Belt",-49,6]] if side else [[11767,"Polaris",12,4],[53910,"Merak",-64,6],[54061,"Dubhe",12,12],[67301,"Plough",14,4]]
    for mark in labels:
        var p: Vector2 = chart[mark[0]][0]
        r.small(p.x+mark[2],p.y+mark[3],mark[1],16,r.PAPER)

func table(r):
    var clock = r.clock
    if minute!=clock.utc/60:
        minute = clock.utc/60
        var moon := A.lunar(clock.utc,clock.site)
        rows = [{"name":"Moon   ·   %d%% lit"%roundi(moon.lit*100.),"direction":moon.direction}]
        rows.append_array(orbits.positions(clock.utc,clock.site))
    var d: Dictionary = clock.date
    r.small(727,326,"ABOARD    /    %s    ·    %02d:%02d %s"%[A.date_label(d),d.hour,d.minute,d.zone],16,r.RUST,535)
    r.draw_rect(Rect2(730,341,533,30),r.TEAL)
    for i in 3: r.small([746,967,1105][i],362,["Object","Grid bearing","Elevation"][i],15,r.PAPER)
    for i in rows.size():
        var y := 392+i*27
        var dir: Vector3 = rows[i].direction
        var bearing := posmod(roundi(rad_to_deg(atan2(dir.x,-dir.z))),360)
        var ink: Color = r.INK if dir.y>0. else Color("897765")
        if i%2==1: r.draw_rect(Rect2(730,y-19,533,26),Color("e9e5cf"))
        r.label_at(746,y,rows[i].name,20,ink)
        r.small(989,y,"%03d°"%bearing,16,ink)
        r.small(1105,y,"%+.1f°"%rad_to_deg(asin(dir.y)) if dir.y>=0. else "Below horizon",16,ink)
    r.small(733,622,"The sky above the boat   ·   Daylight and haze may hide a planet.",15,r.TEAL,528)

func phases(r):
    if day!=r.clock.date.midnight:
        day = r.clock.date.midnight
        crossings = A.lunar_crossings(day,A.MALDON)
    r.small(88,302,"Maldon    ·    Moonrise %s      /      Moonset %s"%[crossing("rise"),crossing("set")],16,r.TEAL,535)
    for i in 7:
        var p := Vector2(135+i*74,219)
        r.draw_circle(p,31,r.RULE,true,-1.,true)
        r.draw_circle(p,29,NAVY,true,-1.,true)
        var k := cos(TAU*(i+1)/8.)
        for y in range(-27,28):
            var h := sqrt(28.*28.-y*y)
            var a := h*k if i<4 else -h
            var b := h if i<4 else -h*k
            r.draw_line(p+Vector2(a,y),p+Vector2(b,y),r.PAPER,1.2)
    r.small(88,277,"W A X I N G                 /                 F U L L                 /                 W A N I N G",14,r.RUST,535)

func draw(r,second: bool):
    for side in 2:
        var x := 87+638*side
        var text: Array = r.book.night[side+(2 if second else 0)]
        r.label_at(x,131,text[0],37,r.INK,540)
        if not second:
            finder(r,side)
            r.prose(x,445,537,text[1],21,635)
        elif side:
            r.prose(x,175,537,text[1],21,291)
            table(r)
        else:
            phases(r)
            r.prose(x,346,534,text[1],22,638)
