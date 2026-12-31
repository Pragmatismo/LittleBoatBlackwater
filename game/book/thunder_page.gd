## Side elevation of the very same channel the strike renderer received.
extends RefCounted
const Lightning = preload("res://weather/lightning.gd")
const SEA := Color("2c485b")
const SILVER := Color("c4dbea")
const SAFFRON := Color("ffcf78")
var example := {}

func illustration() -> Dictionary:
    if example.is_empty():
        var rng := RandomNumberGenerator.new()
        rng.seed=490
        example=Lightning.build(Vector2(1820,0),0,rng,false,15.)
        example.arrivals=Lightning.arrivals(example,Vector3(0,2,0))
    return example

# Project sideways across the channel, excluding horizontal distance to
# the boat. Distances and delays in the table below use all three axes.
func project(p: Vector3,axis: Vector2,centre: Vector2,k: float) -> Vector2:
    return Vector2(997.+(Vector2(p.x,p.z)-centre).dot(axis)*k,357.-p.y*k)

func plate(r,event: Dictionary):
    r.draw_rect(Rect2(725,152,539,220),Color("182a40"))
    var path: PackedVector3Array=event.path
    var line: Vector3=path[-1]-path[0]
    var axis := Vector2(line.x,line.z).normalized()
    var centre := Vector2(path[0].x,path[0].z)
    var widest := 1.
    var tallest := 1.
    var lines: Array=event.branches.duplicate()
    lines.append(path)
    for limb in lines:
        for p in limb:
            widest=maxf(widest,absf((Vector2(p.x,p.z)-centre).dot(axis)))
            tallest=maxf(tallest,p.y)
    var k := minf(184./tallest,244./widest)
    for i in 39:
        var x := 726+i*14
        var y := 169.+11.*sin(i*.56)+5.*sin(i*1.28)
        r.draw_rect(Rect2(x,y,6.,350.-y),Color("243951"))
    for i in 3: r.line(726,355+i*5,1263,355+i*5,SEA,2.)
    for limb in lines:
        var points := PackedVector2Array()
        for p in limb: points.append(project(p,axis,centre,k))
        r.draw_polyline(points,SILVER,1.65 if limb==path else .68,true)
    for i in 4:
        var point := project(event.arrivals[i].point,axis,centre,k)
        r.draw_circle(point,4.,SAFFRON)
    r.small(740,340,"CLOUD" if event.cloud else "GROUND",14,SILVER)

func draw(r):
    r.label_at(85,134,r.book.thunder[0][0],37,r.INK,544)
    r.prose(92,177,526,r.book.thunder[0][1],23,376)
    r.line(91,398,620,398)
    r.label_at(85,437,r.book.thunder[1][0],28,r.TEAL,544)
    r.prose(92,477,526,r.book.thunder[1][1],22,633)
    var live: bool=r.trial!=null and not r.trial.view.storm.last.is_empty()
    var event: Dictionary=r.trial.view.storm.last if live else illustration()
    r.label_at(719,128,"The last flash" if live else "A flash over the river",32,r.INK,554)
    plate(r,event)
    r.small(720,396,"CHANNEL PROFILE    /    FOUR SECTIONS    /    "+("LIVE WATCH" if live else "EXAMPLE"),15,r.RUST,552)
    var elapsed: float=r.trial.view.storm.age if live else INF
    for i in 4:
        var a: Dictionary=event.arrivals[i]
        var y := 424+i*26
        r.small(731,y,"%d     %.2f km"%[i+1,a.metres*.001],17,r.INK)
        var length_s: float=maxf(6.,event.arrivals[-1].delay)
        var x: float=866.+218.*a.delay/length_s
        r.line(866,y-6,1085,y-6,r.RULE)
        r.line(866,y-6,x,y-6,r.TEAL if elapsed>=a.delay else r.RUST,2.)
        r.draw_circle(Vector2(x,y-6),4.,r.TEAL if elapsed>=a.delay else r.RUST)
        r.small(1099,y,"%.1f s   %s"%[a.delay,("arrived" if elapsed>=a.delay else "on its way") if live else ""],16,r.INK)
    r.small(719,532,"%.1f °C   /   %.0f m per second   /   listening time stays at 1×"%[event.temperature,event.speed],16,r.TEAL,552)
    r.prose(731,564,526,r.book.thunder[2][1],19,639)
