## godot --headless --path game --script tests/vigilance_test.gd
extends SceneTree
const Reach = preload("res://birds/reach.gd")
const Bird = preload("res://birds/bird.gd")
var errors := 0

class Patch:
    var level := 1.6
    var d := -.18
    var margin = self
    func bottom(_p): return level-d
    func blocks(_p): return false
    func flow(_p): return Vector2.ZERO

func check(ok: bool,why: String):
    if ok: return
    errors += 1
    if errors<10: push_error(why)

func add_bird(r,key,x):
    var b = Bird.new()
    b.identity = key+str(x)
    b.start(r,key,Vector2(x,0),Vector3.INF)
    r.birds.append(b)
    return b

func ticks(r,n):
    for tick in n:
        for b in r.birds: b.think(r,.1)

func party(key: String):
    var r = Reach.new(Patch.new())
    r.centre = Vector2(0,-80)
    for i in 5: add_bird(r,key,i*1.8)
    var watchers := {}
    var mixed := 0
    for tick in 550:
        ticks(r,1)
        var heads := 0
        var feeding := 0
        for b in r.birds:
            if b.action=="watch":
                heads+=1
                watchers[b.identity]=true
            if b.action=="graze": feeding+=1
        if heads>0 and feeding>=2: mixed+=1
    print(key," · ",watchers.size()," watchers · ",mixed," ticks with heads up and feeding together")
    check(mixed>25 and watchers.size()>2,"No change of watch "+key)

    r.birds.clear()
    var first = add_bird(r,key,0.)
    var next = add_bird(r,key,3.)
    var far = add_bird(r,key,18.)
    var stranger = add_bird(r,"greylag" if key=="brent" else "brent",1.)
    for b in r.birds:
        b.change("graze",6.)
        b.next_scan = 7.
    first.change("watch",4.)
    r.centre = Vector2(0,-28)
    r.line_of_sight = func(_a,_b): return false
    ticks(r,4)
    check(not first.alerted and next.warning_delay<0.,"Alarm through obstruction")
    r.line_of_sight = Callable()
    ticks(r,1)
    check(first.alerted and next.action=="graze" and next.warning_delay>0.,"Delayed notice")
    ticks(r,11)
    check(next.action=="watch" and next.alerted and first.action=="watch","Local alarm")
    check(far.action=="graze" and stranger.action=="graze","Alarm crossed group")
    r.centre = Vector2(0,-80)
    ticks(r,50)
    check(not next.alerted and next.action in ["walk","graze"],"Did not settle")
    first.change("watch",3.)
    r.centre = first.flat()
    ticks(r,1)
    check(first.action=="fly","Close approach takes priority over watch")

func _initialize():
    run.call_deferred()

func run():
    for key in ["greylag","brent"]: party(key)
    var patch = Patch.new()
    var r = Reach.new(patch)
    r.centre = Vector2(70,0)
    for depth in [.45,.96,1.8]:
        patch.d = depth
        r.birds.clear()
        var swan = add_bird(r,"swan",0.)
        var actions := {}
        for i in 800:
            ticks(r,1)
            actions[swan.action] = true
        check(actions.has("swim") and actions.has("upend")== (depth==.96) and actions.has("dabble")== (depth==.45),"Swan depth "+str(depth))
    check(r.species.greylag.counts[9]==349 and r.species.swan.counts[0]==31 and r.species.swan.counts[5]==null,"Local count medians")
    var trial = load("res://trial.tscn").instantiate()
    root.add_child(trial)
    trial.set_process(false)
    trial.set_physics_process(false)
    var view = trial.view
    var wild = view.wildlife
    var origin: Vector2 = trial.craft.position
    view.aboard.change(view.aboard.WALK)
    view.aboard.topside = true
    view.aboard.binoculars = true
    view.aboard.power = 10.
    view.camera.fov = 9.25
    view.camera.position = Vector3(origin.x,trial.water.level+3.5,origin.y)
    view.squalls.extinction = .0003
    var seen := {}
    for tick in 140:
        wild.reach.advance(.1,origin)
        for b in wild.reach.birds:
            if b.key not in ["greylag","swan"] or seen.has(b.key): continue
            if b.action not in ["watch","swim"] or b.flat().distance_to(origin)>100.: continue
            if b.key=="greylag" and b.action!="watch": continue
            view.camera.look_at(b.pos)
            wild.update(view,0.)
            if wild.sighting.get("individual")==b.identity:
                check(wild.sighting.action==b.action,"Stale caption")
                seen[b.key]=wild.sighting.caption
                var rig = wild.models[b.plumage]
                rig.pose(b,b.pos,b.yaw,wild.reach.clock,b.age/b.duration,true)
                var point: Vector3 = rig.head_world
                rig.flush()
                view.camera.look_at(point)
                wild.update(view,0.)
                check(wild.sighting.get("individual")==b.identity,"Look at raised head")
    print("June at Hythe ",seen)
    check(seen.size()==2,"Both subjects through the glass")
    await process_frame
    await process_frame
    trial.free()
    await create_timer(.2).timeout
    print("Vigilance failures ",errors)
    quit(errors)
