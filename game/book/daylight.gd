## Local clock-hours down the page, one day per column. Cached per year.
extends RefCounted
const A = preload("res://almanac/sky.gd")
const GRAPH := Rect2(119,195,516,310)
const PALETTE := [Color("172941"),Color("394771"),Color("7978a0"),Color("d48760"),Color("f6d58a")]
var year := 0
var start := 0
var days := []
var longest := 0
var shortest := 0

func length_at(i: int) -> float:
    return days[i][4]-days[i][3]

func build(y: int):
    if year==y: return
    year = y
    start = A.stamp(y,1,1)
    days.clear()
    longest = 0
    shortest = 0
    for i in int((A.stamp(y+1,1,1)-start)/A.DAY):
        days.append(A.boundaries(start+i*A.DAY))
        if length_at(i)>length_at(longest): longest = i
        if length_at(i)<length_at(shortest): shortest = i

func summary(r,i: int,x: int,title: String):
    var date := Time.get_date_dict_from_unix_time(start+i*A.DAY)
    r.small(x,515,title,14,r.RUST,256)
    r.label_at(x,551,"%d %s"%[date.day,A.MONTHS[date.month-1]],29,r.INK,256)
    r.small(x,581,"%s    –    %s"%[A.hm(days[i][3]),A.hm(days[i][4])],20,r.TEAL,256)
    var duration := roundi(length_at(i))
    r.label_at(x,619,"%d h  %02d min"%[duration/60,duration%60],24,r.INK,256)

func draw(r):
    var date: Dictionary = r.clock.date
    build(date.year)
    var i := int((date.midnight-start)/A.DAY)
    var width := GRAPH.size.x/days.size()
    if GRAPH.has_point(r.pointer):
        i = clampi(floori((r.pointer.x-GRAPH.position.x)/width),0,days.size()-1)
    var chosen := Time.get_date_dict_from_unix_time(start+i*A.DAY)
    r.label_at(83,141,r.book.daylight.title,42)
    r.small(464,138,"MALDON   /   "+str(year),16,r.RUST,170)
    for j in days.size():
        var x := GRAPH.position.x+j*width
        var a := 0.
        for k in 9:
            var b: float = minf(days[j][k],1440.) if k<8 else 1440.
            r.draw_rect(Rect2(x,195+a*310./1440.,width+.04,(b-a)*310./1440.),PALETTE[mini(k,8-k)])
            a = b
        # In May and July astronomical twilight can end after local midnight.
        if j and days[j-1][7]>1440.:
            r.draw_rect(Rect2(x,195,width+.04,(days[j-1][7]-1440.)*310./1440.),PALETTE[1])
    for h in range(0,25,3):
        var y := 195.+h*310./24.
        r.small(80,y+5,"%02d"%h,15,r.TEAL,31)
        r.line(119,y,635,y,Color("fff5dc60"))
    for m in range(1,13):
        var x := 119.+(A.stamp(year,m,1)-start)/float(A.DAY)*width
        var w := A.last_day(year,m)*width
        r.small(x,181,A.MONTHS[m-1].left(3),14,r.INK,w)
        if m>1: r.line(x,195,x,505,Color("fff5dc48"))
    var marker := 119.+(i+.5)*width
    r.line(marker,191,marker,509,r.RUST,1.7)
    for k in [3,4]:
        var p := Vector2(marker,195.+days[i][k]*310./1440.)
        r.draw_circle(p,5.,r.PAPER)
        r.draw_circle(p,3.,r.RUST)
    r.small(85,542,"UK clock time    ·    The two steps mark the change of clocks.",16,r.TEAL,550)
    var x := 88.
    for k in 5:
        var w: int = [78,141,107,81,126][k]
        r.draw_rect(Rect2(x,565,14,14),PALETTE[k])
        r.small(x+19,578,["Night","Astronomical","Nautical","Civil","Daylight"][k],15,r.INK)
        x += w
    var zone := "BST" if A.offset(start+i*A.DAY+43200) else "GMT"
    r.small(84,623,"%d %s   ·   Rise %s   ·   Set %s   ·   %s"%[chosen.day,A.MONTHS[chosen.month-1],A.hm(days[i][3]),A.hm(days[i][4]),zone],18,r.RUST,552)
    r.label_at(735,141,r.book.daylight.heading,40)
    r.prose(735,186,525,r.book.daylight.passage,22,462)
    r.line(735,480,1261,480)
    r.line(998,498,998,630)
    summary(r,longest,735,"L O N G E S T   D A Y")
    summary(r,shortest,1004,"S H O R T E S T   D A Y")
