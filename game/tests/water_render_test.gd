## Requires a real display driver. Exercises the GPU wake and reflection passes.
extends SceneTree

var failures := 0

func check(ok: bool, reason: String):
    if not ok:
        push_error(reason)
        failures += 1

func _initialize():
    run.call_deferred()

func strongest(img: Image) -> Vector3:
    # Scan at half resolution. Ignore alpha, which varies by backend.
    var result := Vector3.ZERO
    for y in range(0,img.get_height(),2):
        for x in range(0,img.get_width(),2):
            var c := img.get_pixel(x,y)
            result = result.max(Vector3(c.r,c.g,c.b))
    return result

func run():
    if DisplayServer.get_name()=="headless":
        push_error("Run with a display for GPU checks.")
        quit(1)
        return
    var scene = load("res://trial.tscn").instantiate()
    root.add_child(scene)
    scene.set_physics_process(false)
    scene.set_process(false)
    var wake = scene.view.wake
    scene.mooring()
    scene.craft.lever = 1
    for i in 600:
        scene._physics_process(1./60.)
    scene.view.refresh(0,0)
    for i in 3: await RenderingServer.frame_post_draw
    var image: Image = wake.viewport.get_texture().get_image()
    var high := strongest(image)
    check(high.x>.12 and high.y>.12 and high.z>.12,"Missing waves, foam or churn")
    var reflection: Image = scene.view.reflection.get_texture().get_image()
    check(not reflection.is_empty() and strongest(reflection).length()>.3,"Reflection texture empty")
    # Spin the stationary camera and craft, with no time elapsed.
    scene.craft.angle += 1.2
    scene.view.orbit -= .9
    scene.view.refresh(0,0)
    for i in 2: await RenderingServer.frame_post_draw
    var after: Image = wake.viewport.get_texture().get_image()
    check(image.get_data()==after.get_data(),"Existing GPU wake changed with heading")
    wake.clear()
    scene.view.refresh(0,0)
    for i in 2: await RenderingServer.frame_post_draw
    check(strongest(wake.viewport.get_texture().get_image())==Vector3.ZERO,"Stale wake after recovery")
    print("Wake maxima: ",high,". Render check failures: ",failures)
    quit(failures)
