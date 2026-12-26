extends SceneTree
const Water = preload("res://waterway.gd")
const Trial = preload("res://trial.gd")
var failures := 0

func check(ok: bool, reason: String):
    if not ok:
        failures += 1
        push_error(reason)

func _initialize():
    var w := Water.new()
    var m: Water.Margin = w.margin
    check(m.heights.size()==m.COLS*m.ROWS,"Wrong fine grid extent")
    for p in Trial.ROUTE:
        check(is_equal_approx(w.bottom(p),w.grid_bottom(p)),"Fairway changed at "+str(p))
    for x in [-400.,399.99997,400.]:
        for z in [-120.,119.99999,120.]:
            var p := Vector2(x,z)
            check(absf(w.bottom(p)-w.grid_bottom(p))<.0001,"Seam at "+str(p))
    var shelf := 0
    var creek := 0
    var rising := 0
    for i in range(-240,-170):
        for j in range(35,60):
            var p := Vector2(i,j)
            var h := w.bottom(p)
            check(is_finite(h),"Invalid bed")
            if h>w.grid_bottom(p)+.28: shelf+=1
            if h<w.grid_bottom(p)-.4 and w.depth(p)>.03: creek+=1
            if h>w.level and h<w.height_at(540): rising+=1
    print("First bank, square metres of raised marsh / flooded creeks / flooding by 09:00: ",shelf," / ",creek," / ",rising)
    check(shelf>100 and creek>10 and rising>100,"Missing banks or tidal cuts")
    quit(failures)
