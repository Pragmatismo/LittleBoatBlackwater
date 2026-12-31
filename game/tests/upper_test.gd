extends SceneTree

const Water = preload("res://waterway.gd")
const Craft = preload("res://drive.gd")
var w := Water.new(false,true)
var failures := 0

func verify(ok: bool, reason: String):
    if not ok:
        failures+=1
        push_error(reason)

func leg(name: String,back:=false) -> Array:
    var points: Array = w.margin.places.routes[name].duplicate()
    if back: points.reverse()
    return points

func pilot(name: String, points: Array):
    var b := Craft.new()
    w.minutes=615.
    w.advance(0)
    if "--a1" in OS.get_cmdline_user_args(): b.fit("solo",w)
    b.berth(w)
    b.moored=false
    b.lever=.40
    var low := 50.
    var metres := 0.
    for pt in points:
        var target := Vector2(pt[0],pt[1])
        var budget := 60*int(90+b.position.distance_to(target)*2)
        while b.position.distance_to(target)>9:
            var error := wrapf((target-b.position).angle()-b.angle,-PI,PI)
            var helm := clampf(error*4-b.yaw*5,-1,1)
            var before := b.position
            w.advance(1./60.)
            b.tick(1./60.,helm,0,w)
            low=minf(low,b.clearance)
            metres+=before.distance_to(b.position)
            budget-=1
            if b.contact!="" or b.grounded or b.wh<=0 or budget<=0:
                verify(false,"%s failed at %s heading for %s %s"%[name,b.position,target,b.contact])
                return
    print("%s  %.2f km, min clearance %.2f m, %.0f Wh left"%[name,metres/1000,low,b.wh])

func _initialize():
    var main := leg("River Blackwater")
    var west := main.slice(4,50)
    var east := main.slice(49,65)
    east.reverse()
    var north := leg("Goldhanger Creek")
    north.pop_back()
    pilot("Maldon and Osea circuit",west+north+east)
    if "--circuit" in OS.get_cmdline_user_args():
        quit(failures)
        return
    pilot("Maldon to marina",main.slice(4,57)+leg("Lawling Creek",true)+leg("Marina approach",true)+[[6335,6340]])
    pilot("Maldon to Steeple Bay",main.slice(4,57)+leg("Lawling Creek",true).slice(0,7)+leg("Mayland Creek",true))
    w.minutes=765.
    w.advance(0)
    for name in ["Basin approach","River Chelmer","Southey Creek","Mundon Creek","Marconi"]:
        var line := leg(name)
        for i in range(1,line.size()):
            var a := Vector2(line[i-1][0],line[i-1][1])
            var b := Vector2(line[i][0],line[i][1])
            for j in 25:
                var p := a.lerp(b,j/25.)
                if w.depth(p)<Craft.DRAUGHT or not w.limits.has_point(p):
                    verify(false,"%s disconnected at %s"%[name,p])
                    break
    for p in [Vector2(6262,2164),Vector2(3075,3260)]:
        verify(w.depth(p)>Craft.DRAUGHT,"Crossing blocked at high tide")
        w.minutes=390.
        w.advance(0)
        verify(w.depth(p)<Craft.DRAUGHT,"Causeway missing")
        w.minutes=765.
        w.advance(0)
    for i in 3:
        w.margin.berth=i
        var b := Craft.new()
        if "--a1" in OS.get_cmdline_user_args(): b.fit("solo",w)
        b.berth(w)
        b.moored=false
        b.lever=.45
        for frame in 600:
            b.tick(1./60.,0,0,w)
            if b.contact!="": break
        verify(b.contact=="" and b.position.distance_to(b.home)>10,"Cannot cast off at berth %d"%i)
    print("Upper Blackwater failures ",failures)
    quit(failures)
