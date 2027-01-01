## Track a single cormorant through the simulation, draw batches and glass.
extends SceneTree

const Bird = preload("res://birds/bird.gd")
var failures := 0

func check(ok: bool,why: String):
    if not ok:
        if failures<6: push_error(why)
        failures+=1

func _initialize():
    run.call_deferred()

func run():
    var trial=load("res://trial.tscn").instantiate()
    root.add_child(trial)
    trial.set_process(false)
    trial.set_physics_process(false)
    var view=trial.view
    var water=trial.water
    var wildlife=view.wildlife
    var reach=wildlife.reach
    var origin:=Vector2(7600,3600)
    trial.craft.position=origin
    view.boat.position=Vector3(origin.x,water.level,origin.y)
    view.aboard.change(view.aboard.WALK)
    view.aboard.topside=true
    view.aboard.binoculars=true
    view.aboard.power=10.
    view.camera.fov=9.25
    view.camera.position=view.boat.position+Vector3.UP*3.5
    water.minutes=1439.95
    water.advance(0.)
    reach.advance(.0,origin)
    reach.birds.clear()
    var bird:=Bird.new()
    var site:=origin+Vector2(0,-60)
    bird.home=reach.cell(site)
    bird.identity="test diver"
    bird.start(reach,"cormorant",site,Vector3.INF)
    bird.yaw=0.
    bird.last_yaw=0.
    bird.duration=.4
    reach.birds.append(bird)
    view.camera.look_at(bird.pos)
    wildlife.update(view,0.)
    check(wildlife.sighting.get("individual")==bird.identity,"Initial sighting")
    var body: MultiMesh = wildlife.models[bird.plumage].batches.body
    var dives:=0
    var hidden:=false
    for i in 900:
        water.advance(.1)
        wildlife.update(view,.1)
        check(reach.birds.has(bird),"Lost original individual at midnight")
        if bird.previous.y<water.level-.55 and bird.pos.y<water.level-.55:
            hidden=true
            check(body.visible_instance_count==0 and wildlife.sighting.is_empty() and wildlife.surface_hint.is_empty(),"Visible underwater")
        if hidden and bird.action=="swim":
            dives+=1
            print("Return ",dives," after ",i*.1," s at ",bird.flat(),"  ",wildlife.surface_hint)
            check(not wildlife.surface_hint.is_empty(),"Missed the surface cue")
            check(bird.ring_size>1. and wildlife.rings.visible_instance_count==1,"No return splash")
            check(bird.duration>=7.,"No breathing interval")
            view.camera.look_at(bird.pos)
            wildlife.update(view,0.)
            check(body.visible_instance_count==1,"Body did not re-enter render batch")
            check(wildlife.sighting.get("individual")==bird.identity and wildlife.sighting.get("action")=="swim","Same bird not visible after dive")
            hidden=false
            if dives==3: break
        if not hidden and bird.action=="swim": view.camera.look_at(bird.pos)
    check(dives==3,"Expected three complete dives")
    # Give the audio server a frame to start the streams created by the
    # trial before we remove their players in this single-frame test.
    await process_frame
    await process_frame
    trial.free()
    # As in the book test, let looping audio retire before engine shutdown.
    await create_timer(.2).timeout
    print("Diver failures ",failures)
    quit(failures)
