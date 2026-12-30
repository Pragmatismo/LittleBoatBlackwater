## Check coordinates, survey provenance and access on the real playable grid.
extends SceneTree

const Water = preload("res://waterway.gd")
const Craft = preload("res://drive.gd")
const A = preload("res://almanac/sky.gd")
var failures := 0

func check(ok: bool, why: String):
    if not ok:
        push_error(why)
        failures += 1

func _initialize():
    run.call_deferred()

func run():
    var trial = load("res://trial.tscn").instantiate()
    root.add_child(trial)
    trial.set_process(false)
    trial.set_physics_process(false)
    var w: Water = trial.water
    var region: Water.Region = w.margin
    var db: Dictionary = region.banks
    var ways := {}
    for path in db.paths:
        if path[1].ends_with("FP 39"): ways[path[0]]=path[4]
    check(ways["w1258172707"][0]==ways["w43123280"][-1],"Opposite-bank path disconnected")
    check(ways["w43123280"][0]==ways["w43123089"][-1],"Lock path disconnected")
    var seats := {}
    for seat in db.benches: seats[seat[0]]=region.point(seat[1])
    check(seats.size()==db.benches.size(),"Duplicate benches")
    check(seats["n540300292"].distance_to(Vector2(2997.5,2717.1))<.2,"Bench on the bend")
    check(seats.has("n540292274") and seats.has("n540292279"),"Lock benches")
    check(db.arms.size()==2 and db.lock.size()==3,"Missing sea lock furniture")
    check(region.blocks(region.lock_outer) and region.blocks(Vector2(3237,2149.8)),"Gate or arm open")
    check(region.area(Vector2(3239,2156)).contains("Sea Lock"),"Lock area")
    for i in range(4,18):
        var p := region.lock_outer+region.lock_axis*i
        check(not region.blocks(p) and w.depth(p)>Craft.DRAUGHT,"Blocked lock approach at "+str(p))
    var launch := Craft.new()
    launch.moored=false
    launch.position=region.lock_outer+region.lock_axis*3.66
    launch.angle=(-region.lock_axis).angle()
    launch.velocity=-region.lock_axis*1.5
    launch.tick(1./60.,0,0,w)
    check(launch.contact=="Heybridge Sea Lock","Lock contact not detected")
    for x in [1442,1566,3202,3682]:
        for z in [1442,1778,2562,2722]:
            if x in [1442,3682] or z in [1442,2722]:
                var cell := int((z-2)/4)*region.COLS+int((x-2)/4)
                var index: int = (z-1442)*region.DETAIL_COLS+x-1442
                check(absf(region.detail[index]-region.heights[cell])<.001,"Detail edge mismatch")
    # Raw P_8485 means, before rounding to 5 cm.
    for row in [[8998,2802,-7.973906],[7602,3602,-5.814063]]:
        var p := Vector2(row[0],row[1])
        check(region.sounded(p) and absf(w.bottom(p)-row[2])<=.0251,"Sonar control "+str(p))
    for p in [Vector2(1788,2140),Vector2(3239,2156),Vector2(6335,6340),Vector2(-2,0)]:
        check(not region.sounded(p),"Mislabelled survey "+str(p))
    for date in [A.stamp(2026,6,14),A.stamp(2026,6,24)]:
        var hi := -10.
        var lo := 10.
        for turn in w.clock.turns(A.civil(date).midnight):
            hi=maxf(hi,turn.level)
            lo=minf(lo,turn.level)
        for p in [Vector2(6262,2164),Vector2(3075,3260)]:
            var h := w.bottom(p)
            print("June ",A.civil(date).day," crossing ",p," low/high water above road %.2f / %.2f m"%[lo-h,hi-h])
            check(lo<h and hi>h,"Crossing must dry and flood at "+str(p))
        for key in ["Basin approach","Marina approach","Lawling Creek","Mayland Creek","Mundon Creek"]:
            var line: Array = region.places.routes[key]
            var peak := -20.
            for i in range(1,line.size()):
                var a := region.point(line[i-1])
                var b := region.point(line[i])
                var n := ceili(a.distance_to(b)/2.)
                for j in range(n+1):
                    peak=maxf(peak,w.bottom(a.lerp(b,float(j)/n)))
            print(key," least high water clearance %.2f m"%(hi-peak-Craft.DRAUGHT))
            check(hi-peak>Craft.DRAUGHT,"Channel cut off at high water in "+str(key))
    for key in [KEY_M,KEY_G]:
        var e := InputEventKey.new()
        e.keycode=key
        e.pressed=true
        trial._unhandled_input(e)
    var hud = trial.hud
    check(hud.large_chart and hud.show_survey and hud.coverage.get_width()==3000,"Chart overlay")
    hud.map_zoom=8.
    hud.map_start=Vector2(2320,1880)
    hud.queue_redraw()
    await process_frame
    await process_frame
    hud.toggle_survey()
    check(not hud.show_survey,"Overlay should turn off")
    trial.queue_free()
    await process_frame
    print("Coast failures ",failures)
    quit(failures)
