## One common flash for both cameras, the air column, sea and thunder.
extends RefCounted
const Lightning = preload("res://weather/lightning.gd")
var lamp := DirectionalLight3D.new()
var bolt := MeshInstance3D.new()
var paint := ShaderMaterial.new()
var last := {}
var signature := []
var event := {}
var slot := 0
var age := 100.
var strength := 0.
var direction := Vector3.UP
var source := Vector3.ZERO
var glint := Vector3.UP
var flashes := 2
var baseline := 0.

func install(v):
    lamp.light_color=Color("c5d6ff")
    lamp.light_specular=.65
    lamp.visible=false
    lamp.shadow_enabled=true
    lamp.directional_shadow_max_distance=80.
    lamp.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
    v.add_child(lamp)
    paint.shader=preload("res://view/lightning.gdshader")
    paint.render_priority=91
    paint.set_shader_parameter("reach",v.camera.far*.89)
    bolt.material_override=paint
    bolt.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    bolt.extra_cull_margin=Lightning.RANGE_M
    bolt.visible=false
    v.add_child(bolt)

func ribbon(mesh: ImmediateMesh,points: PackedVector3Array,branch: bool):
    for i in points.size()-1:
        for j in [0,1,2,2,1,3]:
            var k: int=i+j/2
            var p := points[k]
            var tangent := points[maxi(0,k-1)].direction_to(points[mini(points.size()-1,k+1)])
            var fade := float(k)/(points.size()-1) if branch else p.y/1650.
            mesh.surface_set_normal(tangent)
            mesh.surface_set_uv(Vector2(-1. if j%2==0 else 1.,fade))
            mesh.surface_set_uv2(Vector2(2.1 if branch else 5.,.32 if branch else 1.))
            mesh.surface_add_vertex(p)

func ignite(v,strike: Dictionary):
    var ear := Vector3(v.launch.position.x,v.water.level+1.8,v.launch.position.y)
    var sounds := Lightning.arrivals(strike,ear)
    if sounds[0].metres>Lightning.RANGE_M: return
    last=strike
    last.arrivals=sounds
    age=0.
    source=strike.path[42] if strike.cloud else strike.path[21]
    direction=ear.direction_to(source)
    # A long slanted channel can emerge well to one side of the bright
    # patch in the clouds. Keep the low trail under that lower limb.
    glint=direction if strike.cloud else ear.direction_to(strike.path[3])
    if absf(direction.y)<.9999: lamp.look_at(-direction)
    else: lamp.look_at(-direction,Vector3.FORWARD)
    bolt.mesh=null
    if not strike.cloud and flashes==2:
        var mesh := ImmediateMesh.new()
        mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
        ribbon(mesh,strike.path,false)
        for limb in strike.branches: ribbon(mesh,limb,true)
        mesh.surface_end()
        bolt.mesh=mesh
        paint.set_shader_parameter("mist",sounds[0].metres)

func reset(v):
    signature.clear()
    event={}
    last={}
    age=100.
    if strength>0.: illuminate(v,0.)

func update(v,dt: float):
    var wx=v.water.wind.weather
    var utc: float=v.water.clock.utc+v.water.clock.fraction
    if signature!=wx.settings():
        reset(v)
        signature=wx.settings()
        slot=floori((utc-wx.start)/Lightning.SLOT)
        event=Lightning.candidate(wx,slot,v.water.regional)
        if not event.is_empty() and event.utc<utc: event={}
    if dt<=0.: return
    age+=dt
    if utc>=wx.start+(slot+1)*Lightning.SLOT:
        slot=floori((utc-wx.start)/Lightning.SLOT)
        event=Lightning.candidate(wx,slot,v.water.regional)
    if not event.is_empty() and utc>=event.utc:
        # Thin the spectacle at 12×/24×. Never bunch missed flashes.
        if age>=7. and utc-event.utc<6.: ignite(v,event)
        event={}
    if last.is_empty() or (age>1.35 and strength==0.): return
    var dist: float=last.arrivals[0].metres
    var envelope := exp(-age*6.4)+.32*exp(-age*2.7)
    if flashes==1: envelope=.18*smoothstep(0.,.29,age)*(1.-smoothstep(.32,1.28,age))
    if flashes==0 or age>1.35: envelope=0.
    illuminate(v,envelope*last.energy/(1.+pow(dist/2700.,1.45)))

func illuminate(v,power: float):
    strength=power
    lamp.visible=power>.001
    lamp.light_energy=power*1.32
    bolt.visible=flashes==2 and power>.004 and not last.is_empty() and not last.cloud and bolt.mesh!=null
    paint.set_shader_parameter("pulse",minf(1.,power*1.35))
    v.air.ambient_light_energy=baseline+.34*power
    for mat in [v.sky_paint,v.surface,v.squalls.haze]:
        mat.set_shader_parameter("flash",power)
        mat.set_shader_parameter("strike_dir",glint if mat==v.surface else direction)
    v.sky_paint.set_shader_parameter("discharge",(source-v.camera.position)*.001)
    v.squalls.streaks.set_shader_parameter("light",minf(1.35,v.squalls.illumination+power))
