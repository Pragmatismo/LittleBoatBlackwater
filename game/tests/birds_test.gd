## Run with godot --headless --path game --script tests/birds_test.gd
extends SceneTree
const Reach = preload("res://birds/reach.gd")
var failures := 0

func check(ok: bool, message: String):
    if not ok:
        failures += 1
        if failures<10: push_error(message)

func _initialize():
    var w = load("res://waterway.gd").new(false,true)
    var origin: Vector2 = w.Region.BERTHS[0]
    var r = Reach.new(w)
    r.add_post(Vector3(1726.174,3.14,2040.478))
    r.advance(0.,origin)
    var first := {}
    var seen := {}
    for b in r.birds:
        check(not first.has(b.identity),"Repeated identity")
        first[b.identity] = b.pos
        check(b.post!=Vector3.INF or r.suitable(b.flat(),b.data),"Initial habitat")
    var submerged := false
    var recovered := false
    var splash := false
    for i in 1600:
        r.advance(.1,origin)
        for b in r.birds:
            check(b.pos.is_finite() and b.data.verbs.has(b.action),"Invalid action or position")
            seen[b.key+"/"+b.action] = true
            if b.action=="dive" and b.pos.y<w.level-.5: submerged = true
            if submerged and b.action=="swim" and b.key=="cormorant" and b.ring_time<.2: recovered = true
            if b.key=="tern" and b.action=="fly" and b.ring_time<.2: splash = true
    check(submerged and recovered and splash,"Submerged diver, resurfacing and tern splash")
    for id in ["shelduck","egret","cormorant","tern"]:
        for action in r.species[id].verbs:
            if action=="fly" and id!="tern": continue
            check(seen.has(id+"/"+action),"Missing behaviour "+id+"/"+action)
    for id in ["egret","shelduck","cormorant"]:
        for b in r.birds:
            if b.key==id and b.action not in ["dive","fly"]:
                r.centre = b.flat()+Vector2.ONE
                b.think(r,.1)
                check(b.action=="fly","Flush "+id)
                seen[id+"/fly"] = true
                break
        check(seen.has(id+"/fly"),"No flight for "+id)
    print("Observed species/actions ",seen.size())
    for stop in w.Region.BERTHS:
        r.advance(0.,stop)
        check(r.active.size()==25 and r.birds.size()<=Reach.MAX_BIRDS,"Bounded population")
        var found := {}
        for b in r.birds: found[b.key] = true
        for id in ["egret","shelduck","tern","cormorant"]:
            check(found.has(id),id+" at "+str(stop))
        check(not found.has("brent") and not found.has("pintail"),"June visitors")
        var begin := Time.get_ticks_usec()
        for j in 400: r.advance(.1,stop)
        print(stop,"  ",r.birds.size()," birds, mean logic tick ",(Time.get_ticks_usec()-begin)/400.," us")
    r.advance(0.,origin)
    for b in r.birds: check(first.get(b.identity)==b.pos,"Repeatable population")
    for b in r.birds:
        if b.key=="egret":
            w.level += .19
            b.think(r,.1)
            check(b.action=="fly","Flooded feeding patch")
            break
    w.advance(3*3600.)
    r.advance(0.,origin)
    for b in r.birds:
        check(b.post!=Vector3.INF or r.suitable(b.flat(),b.data),"Stale habitat after wait")
    for i in 900:
        # Sweep tide continuously without triggering an instant rebuild.
        w.level -= .0012
        r.advance(.1,origin)
        check(r.birds.size()<=Reach.MAX_BIRDS,"Capacity on ebb")
    var ids := {}
    for b in r.birds:
        check(not ids.has(b.identity),"New arrival duplicated an active bird")
        ids[b.identity] = true
    for level in r.active.values(): check(absf(level-w.level)<.17,"Revisited habitat")
    for i in 20:
        r.advance(.1,origin+Vector2(i*100.,0.))
        check(r.active.size()==25 and r.birds.size()<=Reach.MAX_BIRDS,"Streaming population")
    print("Bird failures ",failures)
    quit(failures)
