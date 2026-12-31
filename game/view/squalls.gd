## Local precipitation and atmospheric perspective. The weather atlas
## supplies the distant reaches, the deck wind carries nearby rain.
extends RefCounted
const Clouds = preload("res://view/clouds.gd")
const DROPS := 11000
var haze := ShaderMaterial.new()
var beads := ShaderMaterial.new()
var windows: MeshInstance3D
var streaks := ShaderMaterial.new()
var curtain := MeshInstance3D.new()
var drops := MultiMeshInstance3D.new()
var travel := Vector3.ZERO
var drift := Vector2.ZERO
var wind := Vector2.ZERO
var rain := 0.
var illumination := 0.
var extinction := 0.
var last := -1

func install(view):
    haze.shader=preload("res://view/visibility.gdshader")
    haze.render_priority=90
    haze.set_shader_parameter("grain",view.grain)
    haze.set_shader_parameter("map_scale",1000./(Clouds.SIDE*Clouds.SPACING))
    haze.set_shader_parameter("filaments",Clouds.filaments)
    curtain.mesh=QuadMesh.new()
    curtain.mesh.size=Vector2(2,2)
    curtain.material_override=haze
    curtain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    curtain.extra_cull_margin=4096.
    curtain.name="AirColumn"
    view.add_child(curtain)
    streaks.shader=preload("res://view/rain.gdshader")
    # Draw nearby rain after distant haze so drops survive over open sky.
    streaks.render_priority=91
    var batch := MultiMesh.new()
    batch.transform_format=MultiMesh.TRANSFORM_3D
    batch.mesh=QuadMesh.new()
    batch.instance_count=DROPS
    var transforms := PackedFloat32Array()
    transforms.resize(DROPS*12)
    for i in DROPS:
        transforms[i*12]=1.
        transforms[i*12+5]=1.
        transforms[i*12+10]=1.
    batch.buffer=transforms
    batch.visible_instance_count=0
    drops.multimesh=batch
    drops.material_override=streaks
    drops.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    drops.layers=view.Reflection.WATER_LAYER
    drops.custom_aabb=AABB(Vector3(-17,-9,-17),Vector3(34,18,34))
    drops.name="DrivingRain"
    view.add_child(drops)
    windows=view.boat.get_node_or_null("CabinTop/Windows")
    if windows:
        beads.shader=preload("res://view/window_rain.gdshader")
        beads.render_priority=93

func conditions(view,wx: Dictionary,day: float,silver: float):
    rain=clampf(sqrt(wx.rain/6.),0.,1.)
    extinction=3./wx.visibility
    var baseline := .00088 if view.water.regional else (.00114 if view.water.maldon else .00178)
    haze.set_shader_parameter("baseline",baseline)
    haze.set_shader_parameter("extinction",extinction)
    haze.set_shader_parameter("far_plane",view.camera.far)
    haze.set_shader_parameter("weather_map",view.clouds.atlas)
    haze.set_shader_parameter("sun_dir",view.water.clock.sun.direction)
    haze.set_shader_parameter("direct",wx.direct)
    haze.set_shader_parameter("clearing",wx.clearing)
    haze.set_shader_parameter("dry_air",view.sky_paint.get_shader_parameter("dry_air"))
    haze.set_shader_parameter("moonlight",silver)
    haze.set_shader_parameter("local_fog",wx.fog)
    view.surface.set_shader_parameter("rain",rain)
    streaks.set_shader_parameter("rain",rain)
    illumination=day+.16*silver
    streaks.set_shader_parameter("light",illumination)
    if windows:
        beads.set_shader_parameter("rain",rain)
        beads.set_shader_parameter("light",day+.16*silver)
    drops.multimesh.visible_instance_count=roundi(DROPS*rain) if rain>.025 else 0
    drops.visible=drops.multimesh.visible_instance_count>0

func update(view,dt: float):
    var p: Vector2=view.launch.position
    var air: Vector2=view.launch.air
    var utc: int=view.water.clock.utc
    var jump: bool = last<0 or utc<last or utc-last>5 or view.camera.position.distance_to(curtain.position)>100.
    wind=air if jump else wind.lerp(air,1.-exp(-dt*2.2))
    last=utc
    # Integrate instead of multiplying changing wind by an absolute clock.
    # Fast-forward the systems, keep individual streaks at eye speed.
    var fall := Vector3(wind.x*.78,-7.6,wind.y*.78)
    travel=(travel+fall*dt).posmodv(Vector3(32.,16.,32.))
    drift=(drift+wind*dt).posmod(10000.)
    drops.position=view.camera.position
    if drops.visible:
        streaks.set_shader_parameter("fall",fall)
        streaks.set_shader_parameter("travel",travel)
        streaks.set_shader_parameter("tide",view.water.level)
        streaks.set_shader_parameter("to_hull",view.boat.global_transform.affine_inverse())
    if windows:
        beads.set_shader_parameter("salt",view.spray.glass)
        beads.set_shader_parameter("wash",view.spray.flush)
        var wet: bool=(drops.visible or view.spray.glass.length_squared()>.0001) and not view.aboard.binoculars and view.camera.position.distance_to(view.boat.position)<9.
        if wet:
            var relative: Vector2=wind*.78-view.launch.velocity
            var slant := Vector3(relative.x,fall.y,relative.y)
            beads.set_shader_parameter("apparent",view.boat.global_basis.inverse()*slant)
            beads.set_shader_parameter("clock",view.clock)
        if wet!=(windows.material_overlay==beads):
            windows.material_overlay=beads if wet else null
    curtain.position=drops.position
    haze.set_shader_parameter("anchor",p)
    haze.set_shader_parameter("station",view.clouds.origin)
    haze.set_shader_parameter("low_shift",view.clouds.shift_low)
    haze.set_shader_parameter("drift",drift)
    view.surface.set_shader_parameter("breeze",wind)
    view.surface.set_shader_parameter("wind_drift",drift)
    view.surface.set_shader_parameter("crest_lag",view.wind_sea.crest_lag)
    view.surface.set_shader_parameter("significant",view.wind_sea.state.hs)
