extends SceneTree
func _initialize():
    run.call_deferred()
func run():
    var root3 = Node3D.new()
    root.add_child(root3)
    var light := DirectionalLight3D.new()
    root3.add_child(light)
    light.light_energy=.78
    light.look_at(Vector3(-.3,-.8,-.6))
    var env = WorldEnvironment.new()
    env.environment = Environment.new()
    env.environment.background_mode = Environment.BG_COLOR
    env.environment.background_color = Color("b4ccca")
    env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.environment.ambient_light_color = Color("d5e6ee")
    env.environment.ambient_light_energy = .49
    root3.add_child(env)
    var cam = Camera3D.new()
    root3.add_child(cam)
    cam.projection=Camera3D.PROJECTION_ORTHOGONAL
    # See book README for render command.
    var skins = ShaderMaterial.new()
    skins.shader=load("res://birds/feather.gdshader")
    # Action, orthographic height, eye, look-at height, wing cycle time.
    var studies := {
        "shelduck":["wade",.49,Vector3(1.,.69,4.),.028,.32],
        "tern":["flypatrol",.65,Vector3(2.5,2.65,3.4),.112,.274],
        "cormorant":["spread",1.07,Vector3(4.,.94,2.25),.108,.32],
        "egret":["stalk",.64,Vector3(.95,1.09,4.),-.046,.32]
    }
    for s in studies:
        var setup: Array = studies[s]
        var rig = load("res://birds/pose.gd").new(root3,s,skins,1)
        var b = load("res://birds/bird.gd").new()
        b.key = s
        b.duration = 6.
        b.action = setup[0]
        cam.size = setup[1]
        cam.position = setup[2]
        cam.look_at(Vector3(0,setup[3],0))
        rig.pose(b,Vector3.ZERO,0.,setup[4],.51,true)
        rig.flush()
        await RenderingServer.frame_post_draw
        var img = root.get_texture().get_image()
        var status = img.save_webp("res://book/june/"+s+".webp",false,.97)
        if status!=OK:
            push_error("Could not write "+s)
            quit(1)
            return
        rig.flush()
    quit()
