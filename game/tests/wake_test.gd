extends SceneTree
const Wake = preload("res://view/wake.gd")
const Drive = preload("res://drive.gd")

class Channel:
    var tide := Vector2.ZERO
    var h := 2.5
    func flow(_point):
        return tide
    func depth(_point):
        return h

var failures := 0

func check(ok: bool, reason: String):
    if not ok:
        failures += 1
        push_error(reason)

func _initialize():
    var w := Wake.new()
    var b := Drive.new()
    var water := Channel.new()
    w.tick(.25,b,water)
    check(w.history.is_empty(),"No trail at the berth")
    b.moored = false
    b.velocity = Vector2(2.4,0)
    b.position = Vector2.ZERO
    b.lever = 1
    b.motor = Drive.MAX_W
    w.tick(.125,b,water)
    check(w.history.size()==5,"Expected four pressure packets and wash")
    var port = w.history[0]
    var other = w.history[2]
    var axis: Vector2 = port.normal
    var start: Vector2 = port.center
    var width: float = start.distance_to(other.center)
    b.angle = PI/2
    b.position = Vector2(6,6)
    b.velocity = Vector2(0,2.4)
    w.tick(.125,b,water)
    check(port.normal==axis and is_equal_approx(start.x,port.center.x),"Old crests must not turn with the hull")
    check(port.center.distance_to(other.center)>width,"Waves should spread")
    check(absf(axis.dot(w.history[5].normal))<.001,"New crests follow new course")
    b.stop()
    water.tide = Vector2(.4,0)
    w.tick(1,b,water)
    check(port.center.x>start.x,"Old wake should drift with local current after stop")
    var now: Vector2 = port.center
    w.tick(0,b,water)
    check(port.center==now,"Paused history must not advance")
    w.tick(24,b,water)
    check(w.history.is_empty(),"Stopped wake must eventually vanish")
    b.lever = -.5
    b.motor = 1500
    w.tick(.125,b,water)
    check(w.history.size()==1 and w.history[0].wash and w.history[0].velocity().dot(b.bow())>0,"Astern thrust reverses the prop jet")
    water.h = 0
    b.grounded = true
    w.tick(.75,b,water)
    check(w.history.is_empty(),"No travel across exposed cells")
    b.grounded = false
    water.h = 2.5
    b.velocity = Vector2(0,2.4)
    for i in 1800:
        w.tick(1.0/60,b,water)
    var stamps := 0
    for packet in w.history:
        stamps += 1 if packet.wash or packet.age>=13.0 else 2
    check(stamps<Wake.MAX_STAMPS and stamps>1200,"Sustained full wake fits the fixed buffer")
    print("Peak load: ",w.history.size()," packets and ",stamps," stamps")
    w.clear()
    b.moored=true
    w.tick(.095,b,water)
    w.bow_foam(Vector2.ZERO,Vector2.RIGHT,water.tide,1.)
    w.tick(.031,b,water)
    check(w.history.size()==1 and w.history[0].center.x<.04,"Spray patch starts at impact")
    w.tick(1.5,b,water)
    check(w.history.is_empty(),"Bow froth clears quickly")
    w.clear()
    check(w.history.is_empty() and w.remainder==0,"Recovery and time skip reset history")
    print("Wake test failures: ",failures)
    quit(failures)
