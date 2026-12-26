extends SceneTree
var failures := 0

func verify(ok: bool, reason: String):
    if not ok:
        push_error(reason)
        failures += 1

func _initialize():
    check.call_deferred()

func check():
    var t = load("res://trial.tscn").instantiate()
    root.add_child(t)
    t.set_process(false)
    t.set_physics_process(false)
    for town in [false,true,false]:
        t.visit(town)
        var v = t.view
        var w = t.water
        var b = t.craft
        verify(b.moored and b.position==t.route[9],"Wrong berth")
        for lock in [true,false]:
            v.land_lock=lock
            w.minutes=390
            w.advance(0)
            v.refresh(.25,0)
            var before: Transform3D = v.camera.transform
            var hull: float = v.boat.position.y
            w.minutes=765
            w.advance(0)
            v.refresh(.25,0)
            var delta_y: float = v.boat.position.y-hull
            verify(delta_y>3.,"Tide not reaching boat")
            if lock:
                verify(before.is_equal_approx(v.camera.transform),"Camera moves in land mode")
            else:
                verify(absf(v.camera.position.y-before.origin.y-delta_y)<.001,"Missing heave")
                verify(not before.basis.is_equal_approx(v.camera.basis),"Missing roll")
        w.minutes=465
        w.advance(0)
        if town:
            var start: Vector2 = b.position
            for dest in t.route:
                var low := 100.
                for k in 201:
                    var p := start.lerp(dest,k/200.)
                    low=minf(low,w.depth(p)-b.DRAUGHT)
                    verify(not w.margin.blocks(p),"Obstruction on course")
                print(dest," under keel ",low)
                verify(low>0,"Dry section")
                start = dest
            t.mooring()
            b.lever=.7
            for i in 60*1050:
                var delta: Vector2 = t.route[t.gate]-b.position
                if t.gate==9 and delta.length()<8: break
                var steer := clampf(wrapf(delta.angle()-b.angle,-PI,PI)*4-b.yaw*5,-1,1)
                w.advance(1./60.)
                b.tick(1./60.,steer,0,w)
                if b.contact!="" or b.grounded: break
                if delta.length()<8 and t.gate<9: t.gate+=1
            print("Maldon gate ",t.gate," at ",b.position," ",b.contact)
            verify(t.gate==9 and b.position.distance_to(b.home)<10,"Return to east berth")
        await process_frame
    quit(failures)
