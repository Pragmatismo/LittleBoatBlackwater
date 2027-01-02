extends Node3D

const Sea = preload("res://view/water.gdshader")
const Marsh = preload("res://view/marsh.gdshader")
const SkyShader = preload("res://view/sky.gdshader")
const Reflection = preload("res://view/reflection.gd")
var lake_material: ShaderMaterial
var clouds := preload("res://view/clouds.gd").new()
var watch := preload("res://almanac/night/watch.gd").new()
var sun_light := DirectionalLight3D.new()
var air := Environment.new()
var sky_paint := ShaderMaterial.new()
var lit_at := -1
var strand := preload("res://view/strand.gd").new()
var wildlife
var reflection := Reflection.new()
var spray := preload("res://view/spray.gd").new()
var storm := preload("res://view/storm.gd").new()
var squalls := preload("res://view/squalls.gd").new()
const WindSea = preload("res://view/wind_sea.gd")
var wind_sea: WindSea
var wake := preload("res://view/wake.gd").new()
var sea := MeshInstance3D.new()
var materials: Array[ShaderMaterial] = []
var buoy_paints: Array[ShaderMaterial] = []
var floats := PackedVector2Array()
var surface := ShaderMaterial.new()
var ground := ShaderMaterial.new()
var signals := preload("res://view/wind_signals.gd").new()
var cruisers := preload("res://fleet/cruisers.gd").new()
var tide := Node3D.new()
var camera := Camera3D.new()
var aboard := preload("res://view/aboard.gd").new()
var boat: Node3D
var water
var launch
var zoom := 14.0
var orbit := 0.0
var pitch := 0.30
var heading := 0.0
var land_lock := true
var overhead := false
var clock := 0.0
var drift := Vector2.ZERO
var stream_band := -1
var stream_textures := {}
var rng := RandomNumberGenerator.new()

var arrival := .42
var grain: NoiseTexture2D
var sections := {}
var ramp: MeshInstance3D

func setup(channel, craft, route, proxy: PackedScene):
    water = channel
    launch = craft
    wind_sea = craft.sea
    heading = craft.angle
    if channel.maldon: arrival = -.24
    rng.seed = 991
    if not grain:
        grain = NoiseTexture2D.new()
        grain.noise = FastNoiseLite.new()
        grain.noise.frequency = .034
        grain.noise.fractal_octaves = 4
        grain.seamless = true
        grain.width = 512
        grain.height = 512
    lighting()
    watch.install(self)
    clouds.install(self)
    landscape()
    wake.install(self,surface)
    reflection.install(self,surface)
    add_child(tide)
    if water.regional:
        wildlife = preload("res://birds/wildlife.gd").new()
        add_child(wildlife)
        wildlife.install(self)
        preload("res://view/upper_front.gd").new().build(self)
        cruisers.install(self)
        for i in 10: floats.append(Vector2(-500,-500))
    elif water.maldon:
        preload("res://view/maldon_front.gd").new().build(self)
    else:
        wharf()
        for j in 5:
            var p: Vector2 = route[j]
            buoy(p+Vector2(0,-7.5),"257254")
            buoy(p+Vector2(0,7.5),"c54125")
        shore()
    surface.set_shader_parameter("floats",floats)
    surface.set_shader_parameter("wharf",Vector2(323,34) if water.maldon else Vector2(-260,5.5))
    strand.install(self)
    batch()
    boat = proxy.instantiate()
    if boat.has_method("bake"): boat.a1 = launch.a1!=null
    add_child(boat)
    aboard.available = boat.has_method("display") and boat.get("canopy")!=null
    if aboard.available: signals.bow(boat)
    add_child(camera)
    camera.near = .18
    camera.far = 2360 if water.regional else 1550
    camera.fov = 53
    squalls.install(self)
    clouds.install_shadow(self)
    storm.install(self)
    spray.install(self)
    refresh(0,0)

func lighting():
    var env := WorldEnvironment.new()
    var e := air
    e.background_mode = Environment.BG_SKY
    e.sky = Sky.new()
    var sky_material := sky_paint
    sky_material.shader = SkyShader
    e.sky.sky_material = sky_material
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color("c6d6de")
    e.ambient_light_energy = .51
    # The air column reads depth for both the main and reflected view.
    e.fog_enabled = false
    env.environment = e
    add_child(env)
    var light := sun_light
    light.light_color = Color("ffedcb")
    light.light_energy = .66 if water.maldon else .83
    light.light_specular = .23
    light.shadow_enabled = true
    light.directional_shadow_max_distance = 145
    add_child(light)
    camera.current = true

func landscape():
    var img: Image
    surface.shader = Sea
    var m = water.margin
    var fine := Image.create_from_data(m.COLS,m.ROWS,false,Image.FORMAT_RF,m.heights.to_byte_array())
    if water.regional:
        var sill := Image.create_from_data(m.COLS,m.ROWS,false,Image.FORMAT_L8,m.stream.sill)
        surface.set_shader_parameter("sill_map",ImageTexture.create_from_image(sill))
        img = fine
        fine = Image.create_from_data(m.DETAIL_COLS,m.DETAIL_ROWS,false,Image.FORMAT_RF,m.detail.to_byte_array())
    else:
        img = Image.create_from_data(81,45,false,Image.FORMAT_RF,water.bed.to_byte_array())
    var low := ImageTexture.create_from_image(img)
    var high := ImageTexture.create_from_image(fine)
    ground.shader = Marsh
    for mat in [ground,surface]:
        mat.set_shader_parameter("grain",grain)
        mat.set_shader_parameter("height_grid",low)
        mat.set_shader_parameter("shore_grid",high)
        mat.set_shader_parameter("shore_start",m.HYTHE.position if water.regional else m.START)
        mat.set_shader_parameter("shore_step",1. if water.regional else m.STEP)
        mat.set_shader_parameter("regional",water.regional)
    sea.layers = Reflection.WATER_LAYER
    var plane := PlaneMesh.new()
    plane.size = Vector2(2,2)
    plane.subdivide_width = 359
    plane.subdivide_depth = 359
    sea.mesh = plane
    sea.material_override = surface
    sea.custom_aabb = AABB(Vector3(-1700,-1,-1700),Vector3(3400,2,3400))
    sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    tide.add_child(sea)
    if water.regional:
        # Two shared 160 m meshes. Use the same lattice as the CPU sampler.
        sea.custom_aabb = AABB(Vector3(-3000,-2,-3000),Vector3(18000,4,14000))
        surface.set_shader_parameter("extent",2500.)
        var patch := PlaneMesh.new()
        patch.size = Vector2(160,160)
        patch.subdivide_width = 39
        patch.subdivide_depth = 39
        patch.material = ground
        var waterfront := patch.duplicate() as PlaneMesh
        waterfront.subdivide_width = 159
        waterfront.subdivide_depth = 159
        waterfront.material = ground
        for z in range(82,8000,160):
            for x in range(82,12000,160):
                var tile := MeshInstance3D.new()
                tile.mesh = waterfront if m.HYTHE.has_point(Vector2(x,z)) else patch
                tile.position = Vector3(x,0,z)
                tile.custom_aabb = AABB(Vector3(-80,-10,-80),Vector3(160,76,160))
                tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
                tile.visibility_range_end = 2360
                add_child(tile)
        return
    # Two shared meshes. All tile borders coincide with lab grid lines.
    var flat := land_tile(5.)
    var bank := land_tile(m.STEP)
    for z in range(-420,460,40):
        for x in range(-600,1000,40):
            var tile := MeshInstance3D.new()
            tile.position = Vector3(x+20,0,z+20)
            tile.mesh = bank if abs(x+20)<400 and abs(z+20)<=m.SIZE.y*.5 else flat
            tile.custom_aabb = AABB(Vector3(-20,-10,-20),Vector3(40,52,40))
            tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            add_child(tile)

func land_tile(spacing: float) -> PlaneMesh:
    var tile := PlaneMesh.new()
    tile.size = Vector2(40,40)
    tile.subdivide_width = roundi(40/spacing)-1
    tile.subdivide_depth = tile.subdivide_width
    tile.material = ground
    return tile

# Batch static props per material and parent. Local +Y is up.
func prop(pos: Vector3, dims: Vector3, paint: String, angle:=Vector3.ZERO, floating:=false, pole:=false, is_buoy:=false):
    var key := paint+str(int(floating))+str(int(is_buoy))+str(int(pole))
    if not sections.has(key):
        sections[key]=[]
    sections[key].append(Transform3D(Basis.from_euler(angle).scaled_local(dims),pos))

func batch():
    for key in sections:
        var list: Array = sections[key]
        var inst := MultiMeshInstance3D.new()
        var multi := MultiMesh.new()
        multi.transform_format = MultiMesh.TRANSFORM_3D
        multi.mesh = BoxMesh.new()
        if key.ends_with("1"):
            var cyl := CylinderMesh.new()
            cyl.radial_segments = 9
            cyl.rings = 1
            cyl.height = 1
            multi.mesh = cyl
        if key.substr(0,6) in ["5c6938","63733e","7b884b","576431","526646","738047"]:
            var crown := SphereMesh.new()
            crown.radial_segments = 7
            crown.rings = 4
            crown.height = 1.0
            multi.mesh = crown
        var mat := ShaderMaterial.new()
        mat.shader = preload("res://view/props.gdshader")
        if key[7]=="1":
            mat.shader = preload("res://view/buoy.gdshader")
            mat.set_shader_parameter("wake_field",wake.viewport.get_texture())
            mat.set_shader_parameter("wake_span",wake.SPAN)
            buoy_paints.append(mat)
        mat.set_shader_parameter("paint",Color(key.substr(0,6)))
        materials.append(mat)
        multi.mesh.material = mat
        multi.instance_count = list.size()
        for i in list.size():
            multi.set_instance_transform(i,list[i])
        inst.multimesh = multi
        var parent: Node3D = tide if key[6]=="1" else self
        parent.add_child(inst)
    sections.clear()

func buoy(p: Vector2, paint: String):
    floats.append(p)
    var spot := Vector3(p.x,0,p.y)
    prop(spot+Vector3.UP*.22,Vector3(.84,.64,.84),paint,Vector3.ZERO,true,true,true)
    prop(spot+Vector3.UP*.57,Vector3(.69,.14,.69),"faf1da",Vector3.ZERO,true,true,true)
    prop(spot+Vector3.UP*1.17,Vector3(.16,1.2,.16),paint,Vector3.ZERO,true,true,true)
    prop(spot+Vector3.UP*1.79,Vector3(.44,.34,.44),paint,Vector3.ZERO,true,true,true)
    prop(spot+Vector3.UP*2.04,Vector3(.19,.16,.19),"ffe491",Vector3.ZERO,true,true,true)

func wharf():
    signals.jetty(self,Vector3(-250,3.63,4.16),Vector3(-255,3.63,4.16))
    for j in 84:
        prop(Vector3(-270.9+j*.26,.41,5.5),Vector3(.246,.21,3.0),["977355","a77f59","aa8765"][j%3],Vector3.ZERO,true)
    prop(Vector3(-260,.19,5.5),Vector3(22,.38,2.91),"413f36",Vector3.ZERO,true)
    for x in [-270,-266,-255,-250]:
        prop(Vector3(x,.3,4.16),Vector3(.28,6.6,.28),"59473a",Vector3.ZERO,false,true)
        prop(Vector3(x,3.47,4.16),Vector3(.31,.32,.31),"fff0cd",Vector3.ZERO,false,true)
        prop(Vector3(x,.26,4.04),Vector3(.37,.88,.4),"242e32",Vector3.ZERO,true,true)
    prop(Vector3(-256,1.02,5),Vector3(.62,1.17,.55),"e2e1d4",Vector3.ZERO,true)
    prop(Vector3(-256,1.48,5),Vector3(.65,.19,.58),"267988",Vector3.ZERO,true)
    for i in 19:
        var p := Vector3(-260,2.85,10+2.5*i)
        prop(p,Vector3(2.18,.27,2.52),"967759")
        for side in [-1,1]:
            prop(p+Vector3(.94*side,-1.9,0),Vector3(.2,5.8,.2),"69513e")
            prop(p+Vector3(.94*side,.86,0),Vector3(.1,.14,2.55),"a18762")
    ramp = MeshInstance3D.new()
    ramp.mesh = BoxMesh.new()
    ramp.material_override = StandardMaterial3D.new()
    ramp.material_override.albedo_color = Color("b69a76")
    add_child(ramp)

func shed(p: Vector2,paint: String, width: float):
    var at := Vector3(p.x,maxf(3.0,water.bottom(p)),p.y)
    var span := width*.5
    prop(at+Vector3(0,1.8,0),Vector3(width,3.6,7),paint)
    for side in [-1,1]:
        prop(at+Vector3(span*side*.5,4.25,0),Vector3(span*1.21,.21,7.9),"384546",Vector3(0,0,-side*.43))
        prop(at+Vector3(span*side*.53,1.98,-3.52),Vector3(span*.58,1.2,.14),"b9d4cf")
        prop(at+Vector3(span*side*.53,1.98,-3.625),Vector3(.07,1.2,.09),"fff3ca")
        for end in [-1,1]:
            prop(at+Vector3(side*(span-.25),-2.3,end*3),Vector3(.37,5.0,.38),"584a39")
    for i in 12:
        prop(at+Vector3(0,3.55+.135*i,0),Vector3(width*(1.-.081*i),.15,7),paint)
    for i in 4:
        var post := at+Vector3(span-.4,1.9,i*1.4-2.1)
        prop(post,Vector3(.97,1.24,.9),"d6e1da")
    prop(at+Vector3(0,-.14,0),Vector3(width+.5,.27,7.6),"5e4b41")
    prop(at+Vector3(0,1.35,-3.58),Vector3(1.32,2.7,.15),"ecdeb7")

func shore():
    for j in 6:
        shed(Vector2(-301+14*j,61+rng.randf_range(-3,3)),["854c3b","ebe1c1","435d59"][j%3],6.5)
    for j in 15:
        shed(Vector2(-440+j*25,110+rng.randf_range(0,30)),["8a6650","536261","c29c75"][j%3],8)
    for j in 5:
        shed(Vector2(-176+19*j,53+6*sin(j)),["814536","415d62","a39773"][j%3],9)
    for j in 4:
        shed(Vector2(-158+15*j,-74-3*cos(j)),["a08357","b66b49","757357"][j%3],8)
    # The trial's spring high is 2.43 m. Keep the tree line above the wrack.
    for i in 420:
        var p := Vector2(rng.randf_range(-255,240),rng.randf_range(65,187))
        if i%2: p.y = -p.y-10
        if water.bottom(p)<2.47: continue
        var base := Vector3(p.x,water.bottom(p)-.2,p.y)
        var height := rng.randf_range(4,13)
        prop(base+Vector3(0,height*.30,0),Vector3(.5,height*.6,.5),"534739")
        for j in 3:
            prop(base+Vector3(j-1,height*(.65+.1*j),rng.randf_range(-2,2)),Vector3(height*.47,height*.58,height*.52),["5c6938","63733e","7b884b"][j],Vector3(.24,.8,.15),false,true)
    # A broken double row of old timbers out on the flats.
    rng.seed = 1526
    for row in 2:
        for i in 57:
            if rng.randf()<.27 or (i>19 and i<25): continue
            var p := Vector2(-243+i*1.71+rng.randf_range(-.3,.3),31+row*3+sin(i*.12)*3+rng.randf_range(-.35,.35))
            var h := rng.randf_range(.21,1.56)
            var w := rng.randf_range(.11,.25)
            prop(Vector3(p.x,water.bottom(p)+h*.5-.23,p.y),Vector3(w,h+.46,w),"413b31",Vector3(.09,0,rng.randf_range(-.32,.32)),false,true)
    for i in 740:
        var p := Vector2(rng.randf_range(-470,550),rng.randf_range(-208,205))
        var h: float = water.bottom(p)
        if h>2.47:
            var size := rng.randf_range(2,6)
            prop(Vector3(p.x,h+1,p.y),Vector3(.38,3.9,.38),"514637")
            prop(Vector3(p.x,h+size*.53+1.2,p.y),Vector3(size*.73,size,size*.78),["576431","526646","738047"][i%5%3],Vector3(.2,.1,.11),false,true)

func daylight():
    if lit_at==water.clock.utc: return
    lit_at = water.clock.utc
    var direction: Vector3 = water.clock.sun.direction
    var day := smoothstep(-.15,.24,direction.y)
    var direct := smoothstep(-.009,.23,direction.y)
    var wx: Dictionary = water.sky_at(lit_at,launch.position)
    var clear := smoothstep(.025,.95,wx.direct)
    # The light casts short-range geometric shadows. Low cloud attenuation
    # belongs to the world-space projection, never a switch over the boat.
    var light: Dictionary=water.sunlight(lit_at,launch.position)
    var veil:=lerpf(wx.direct,light.veil,smoothstep(0.,.06,direction.y))
    direct*=veil
    watch.update_sky(self,clear)
    sky_paint.set_shader_parameter("transmission",wx.direct)
    sky_paint.set_shader_parameter("clearing",wx.clearing)
    surface.set_shader_parameter("sunlight",1. if direction.y>0. else 0.)
    surface.set_shader_parameter("transmitted_light",veil)
    var silver := watch.strength
    sun_light.look_at(-direction)
    sun_light.light_color = Color("ff9453").lerp(Color("ffedcb"),smoothstep(.03,.55,direction.y))
    sun_light.light_energy = (.66 if water.maldon else .83)*direct
    sun_light.visible = direct>0.
    if direct<=0. and silver>.001:
        sun_light.look_at(-watch.moon.direction)
        sun_light.visible = true
        sun_light.light_color = Color("b0d0ff")
        sun_light.light_energy = .22*silver
    air.ambient_light_color = Color("7799d1").lerp(Color("c6d6de"),day)
    air.ambient_light_energy = lerpf(.095+.02*clear+.14*silver,.33+.18*sqrt(wx.solar),day)
    storm.baseline=air.ambient_light_energy
    squalls.conditions(self,wx,day,silver)
    for mat in [sky_paint,ground,surface]:
        mat.set_shader_parameter("sun_dir",direction)
    if lake_material: lake_material.set_shader_parameter("daylight",day)

# The GPU samples the same pair of packed response layers as the hull.
# Retain the common one when the tide crosses a band.
func tidal_surface():
    var model = water.margin.stream
    var stage := clampf((water.level+2.6)*2.5,0.,13.)
    var band := mini(floori(stage),12)
    if band!=stream_band:
        stream_band=band
        for i in stream_textures.keys():
            if i<band or i>band+1: stream_textures.erase(i)
        for i in [band,band+1]:
            if not stream_textures.has(i):
                var img := Image.create_from_data(model.COLS,model.ROWS,false,Image.FORMAT_RGBA8,model.response[i].to_byte_array())
                stream_textures[i]=ImageTexture.create_from_image(img)
            surface.set_shader_parameter("stream_lo" if i==band else "stream_hi",stream_textures[i])
    var phase: float = (posmod(water.clock.utc,12)+water.clock.fraction)/12.
    surface.set_shader_parameter("stream_mix",Vector4(stage-band,(water.level-model.ZERO)/512.,water.rate/(model.OMEGA*192.),phase))
    surface.set_shader_parameter("stream_level",water.level)

func refresh(delta: float,elapsed: float):
    clouds.update(water,launch.position)
    clouds.project_sun(water,launch.position)
    daylight()
    clock += delta
    if lake_material: lake_material.set_shader_parameter("clock",clock)
    strand.foliage.set_shader_parameter("clock",clock)
    strand.foliage.set_shader_parameter("breeze",launch.air)
    if water.regional: tidal_surface()
    else: drift += launch.current*elapsed
    var p: Vector2 = launch.position
    if water.regional:
        strand.follow(self,p)
        surface.set_shader_parameter("wharf",launch.home+water.Region.OFFSETS[water.margin.berth])
    tide.position.y = water.level
    if ramp:
        var rise: float = 2.38-water.level
        ramp.position = Vector3(-260,2.88-rise*.5,7.5)
        ramp.scale = Vector3(2.0,.17,sqrt(9.0+rise*rise))
        ramp.rotation.x = -atan2(rise,3.0)
    ground.set_shader_parameter("level",water.level)
    ground.set_shader_parameter("ebb",clampf(-water.rate*3000.,0.,1.))
    surface.set_shader_parameter("clock",clock)
    surface.set_shader_parameter("drift",drift)
    surface.set_shader_parameter("boat",p)
    surface.set_shader_parameter("course",launch.angle)
    # Only initialise a new berth or a clock jump here. Normal response
    # advances inside Drive.tick, including every fast-forward substep.
    if wind_sea.last!=water.clock.utc+water.clock.fraction or wind_sea.previous.distance_squared_to(p)>900.:
        launch.sample_hull(water,0.)
    wind_sea.bind(surface)
    if water.regional and delta==0.: cruisers.update(water.level,wind_sea,p)
    wake.render(p)
    for mat in materials:
        mat.set_shader_parameter("waterline",water.level)
    for mat in buoy_paints:
        wind_sea.bind(mat)
        mat.set_shader_parameter("clock",clock)
        mat.set_shader_parameter("wake_origin",p.round()-Vector2.ONE*wake.SPAN*.5)
    var height: float = water.level+maxf(0.,-launch.clearance) if launch.a1 else max(water.level,water.bottom(p)+launch.DRAUGHT)
    var pos := Vector3(p.x,height,p.y)
    var motion=launch.hull
    boat.position = pos+Vector3.UP*motion.height()
    boat.rotation = Vector3(motion.pose.y,-launch.angle-PI/2,motion.pose.z)
    heading = lerp_angle(heading,launch.angle,1-exp(-delta*4))
    # A fixed eye AND a fixed aim let the hull travel vertically through frame.
    # In boat mode use the same heave and a fraction of the roll, in camera space.
    var focus := boat.position
    if land_lock: focus.y = .77
    if overhead:
        camera.position = focus+Vector3.UP*zoom*4
        camera.rotation = Vector3(-PI/2,0,0)
    else:
        arrival = move_toward(arrival, (-.24 if water.maldon else .42) if launch.moored else 0., delta*.22)
        var azimuth := heading+orbit+arrival
        var forward := Vector3(cos(azimuth),0,sin(azimuth))
        # Keep enough room in the fixed frame for both tide extremes.
        var distance := maxf(10.,zoom) if land_lock else zoom
        camera.position = focus-forward*cos(pitch)*distance+Vector3.UP*(1.2+sin(pitch)*distance)
        var aim := focus+forward*.23*distance+Vector3.UP*(-.14 if land_lock else .8)
        if land_lock:
            camera.position.y = maxf(camera.position.y,3.65)
        camera.look_at(aim)
        if not land_lock:
            camera.rotate_object_local(Vector3.BACK,boat.rotation.z*.47*cos(orbit+arrival))
    aboard.update(boat,camera,launch,delta)
    signals.update(self,delta)
    reflection.follow(camera,water.level)
    squalls.update(self,delta)
    storm.update(self,delta)
    spray.render(self)
    if wildlife: wildlife.update(self,elapsed)
