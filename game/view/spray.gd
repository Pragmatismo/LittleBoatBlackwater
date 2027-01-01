## The simulation tracks small groups of spray in world space. Each group
## expands into a fan of droplets on the GPU. All dimensions in metres.
extends RefCounted
const CAPACITY := 144
const QUADS := 38
const SIZE := Vector2i(32,80) # 10 cm texels in Aquarius coordinates
const LIFE := 1.45

class Plume:
    var point: Vector3
    var velocity: Vector3
    var coupling: float
    var size: float
    var age := 0.
    var seed_value: float

var flying: Array[Plume] = []
var rng := RandomNumberGenerator.new()
var cooldown := Vector2.ZERO
var batch := MultiMesh.new()
var paint := ShaderMaterial.new()
var layer: MultiMeshInstance3D
var film := Image.create(SIZE.x,SIZE.y,false,Image.FORMAT_L8)
var patches: ImageTexture
var dirty := false
var drying := 0.
var film_peak := 0.
var rain_coat := 0.
var glass := Vector2.ZERO
var flush := Vector2.ZERO
var finish: ShaderMaterial
var wake: RefCounted

func _init():
    rng.seed=2837

func install(view):
    wake=view.wake
    var mesh := SurfaceTool.new()
    mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
    for i in QUADS:
        for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
            mesh.set_uv(corner)
            mesh.add_vertex(Vector3(corner.x-.5,corner.y-.5,i))
    batch.transform_format=MultiMesh.TRANSFORM_3D
    batch.use_custom_data=true
    batch.mesh=mesh.commit()
    batch.instance_count=CAPACITY
    batch.visible_instance_count=0
    paint.shader=preload("res://view/spray.gdshader")
    paint.render_priority=91
    paint.set_shader_parameter("grain",view.grain)
    layer=MultiMeshInstance3D.new()
    layer.name="BowSpray"
    layer.multimesh=batch
    layer.material_override=paint
    layer.layers=view.Reflection.WATER_LAYER
    layer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    view.add_child(layer)
    if view.aboard.available:
        finish=view.boat.finish
        patches=ImageTexture.create_from_image(film)
        finish.set_shader_parameter("film",patches)
        finish.set_shader_parameter("grain_map",view.grain)

func clear():
    rng.seed=2837
    flying.clear()
    cooldown=Vector2.ZERO
    glass=Vector2.ZERO
    flush=Vector2.ZERO
    rain_coat=0.
    film.fill(Color.BLACK)
    film_peak=0.
    drying=0.
    dirty=true

# Deposit a soft, elongated splash. The texture travels with the boat.
func splash(at: Vector3,amount: float):
    var centre := Vector2(at.x,at.z)*10.+Vector2(SIZE)*.5
    var cell := Vector2i(centre)
    for y in range(maxi(0,cell.y-6),mini(SIZE.y,cell.y+7)):
        for x in range(maxi(0,cell.x-4),mini(SIZE.x,cell.x+5)):
            var d := (Vector2(x+.5,y+.5)-centre)*Vector2(.24,.16)
            var w := amount*(1.-smoothstep(.0,1.,d.length_squared()))
            if w<=0.: continue
            var level := minf(1.,film.get_pixel(x,y).r+w)
            film.set_pixel(x,y,Color(level,level,level))
            film_peak=maxf(film_peak,level)
    dirty=true

# Game evaporation and drainage rates. Wet patches persist after a shower.
func weather(dt: float,rain: float,sun: float,wind: float):
    var loss := .002+.009*sun+.00033*minf(24.,wind)
    rain_coat=clampf(rain_coat+dt*(rain*.145-loss),0.,1.)
    glass=(glass-Vector2.ONE*dt*(.022+loss)).max(Vector2.ZERO)
    flush=(flush-Vector2.ONE*dt*1.65).max(Vector2.ZERO)
    if film_peak<=0.: return
    drying+=dt*(loss+.004)*255.
    if drying<2.: return
    var drop := floori(drying)
    drying-=drop
    var data := film.get_data()
    var peak := 0
    for i in data.size():
        data[i]=maxi(0,data[i]-drop)
        peak=maxi(peak,data[i])
    film_peak=peak/255.
    film.set_data(SIZE.x,SIZE.y,false,Image.FORMAT_L8,data)
    dirty=true

func launch(b,level: float,side_index: int,ahead: float):
    var side := -1. if side_index==0 else 1.
    var entry: float=b.hull.entry[side_index]
    # A little bow feather at speed, a much higher fan as water rises
    # hard against the shoulder. No bursts when that side is falling away.
    var contact := smoothstep(-.18,-.015,b.hull.last_bow[side_index])
    var speed := smoothstep(.45,2.65,ahead)
    var power := contact*(smoothstep(.11,1.14,entry)*(.68+.32*speed)+.115*speed)
    power=minf(1.,power)
    if power<.045: return
    cooldown[side_index]=lerpf(.093,.058,power)
    var f: Vector2=b.bow()
    var outboard := Vector2(-f.y,f.x)*side
    var strip=b.hull.strips[2]
    var width: float=strip.y*sqrt(3.)
    # The loaded A1 cuts the V well below the hard chine. The fan leaves
    # its outer lip, not the narrower half-width of the immersed section.
    if b.a1:
        var fore: Vector3=b.A1.Data.SECTIONS[2][1]
        var aft: Vector3=b.A1.Data.SECTIONS[3][1]
        width=lerpf(fore.x,aft.x,inverse_lerp(fore.z,aft.z,-strip.x))
    var count := 2+roundi(power*7.)
    for i in count:
        if flying.size()>=CAPACITY: break
        var loft := (i+rng.randf())/count
        var start: Vector2=b.position+f*(strip.x+rng.randf_range(-.14,.13))+outboard*(width+.09)
        var plume := Plume.new()
        plume.point=Vector3(start.x,level+b.hull.surface[2][side_index]+.035,start.y)
        var fan := lerpf(1.8,.15,loft)+rng.randf_range(-.25,.25)
        var horizontal: Vector2=b.velocity-f*ahead*(.54-.42*loft)+outboard*fan*(.3+power)
        var lift := (.72+8.1*power)*(.41+.66*loft)
        if b.a1: lift*=1.+.17*smoothstep(.25,.90,entry)
        plume.velocity=Vector3(horizontal.x,lift,horizontal.y)
        plume.coupling=.14+.96*loft*loft
        plume.size=.27+.73*power
        plume.seed_value=rng.randf()
        flying.append(plume)
    if power>.32:
        splash(Vector3(side*width,0.,-strip.x),power*.21)
        if wake:
            wake.bow_foam(b.position+f*strip.x+outboard*(width+.19),outboard,b.current,power)

# A coarse envelope for the deck, raked glass, roof and aft cockpit.
# Only a droplet crossing the outside surface can wet it.
func intercept(local: Vector3,previous: Vector3,amount: float,crosswind:=0.) -> bool:
    if local.z< -3.7 or local.z>3.5: return false
    var width := clampf(1.12+.64*minf(0.,local.z+2.27),.09,1.12)
    if absf(local.x)>width: return false
    var top := .38
    if local.z< -2.37: top=.91-.15*(local.z+2.37)
    elif local.z<.58: top=clampf(.905+.66*(local.z+2.37),.905,1.59)
    if local.y>top: return false
    # Rising fans start beside the narrow waterline, under the flare.
    if local.y>previous.y:
        if local.y<.9 or absf(local.x)>.98: return false
        if local.z< -2.37 and absf(previous.x)<width: return false
    var side := 0 if local.x<0. else 1
    if local.z>=-2.37 and local.z<.58 and local.y>.90 and local.y<1.51 and absf(local.x)<1.03:
        # The light fringe skimming across the lee pane leaves less
        # behind than a direct windward hit. Keep deck deposits separate.
        amount*=lerpf(1.,.025,smoothstep(0.,7.,crosswind*signf(local.x)))
        glass[side]=minf(1.,glass[side]+amount)
        flush[side]=minf(1.,flush[side]+amount)
    elif previous.y>=top-.15:
        splash(local,amount)
    return true

func dampen(dt: float,b,w):
    var air: Vector2=b.air
    var wx: Dictionary=w.sky_at(w.clock.utc,b.position)
    weather(dt,minf(1.,sqrt(wx.rain/6.)),b.pv.air.get("horizontal",0.)*.001,air.length())

func tick(dt: float,b,w):
    if dt<=0.: return
    dampen(dt,b,w)
    var air: Vector2=b.air
    cooldown-=Vector2.ONE*dt
    if not b.grounded and not b.moored and b.clearance>0.:
        var ahead: float=maxf(0.,b.bow().dot(b.velocity-b.current))
        for i in 2:
            if cooldown[i]<=0.: launch(b,w.level,i,ahead)
    if flying.is_empty(): return
    var basis := Basis.from_euler(Vector3(b.hull.pose.y,-b.angle-PI/2,b.hull.pose.z))
    var origin := Vector3(b.position.x,w.level+b.hull.height(),b.position.y)
    var flow := Vector3(air.x,0.,air.y)
    var crosswind: float=b.bow().cross(b.apparent) if b.a1 else 0.
    var alive := 0
    for plume in flying:
        var before := plume.point
        plume.age+=dt
        # A sheet leaves the chine together, then shreds into drops
        # which pick up the crosswind much faster than the heavy core.
        var drag := plume.coupling*lerpf(.31,1.,smoothstep(.04,.23,plume.age))
        plume.velocity+=(flow-plume.velocity)*(1.-exp(-dt*drag))
        plume.velocity.y-=9.81*dt
        plume.point+=plume.velocity*dt
        if plume.age>=LIFE or (plume.velocity.y<0. and plume.point.y<w.level-.06): continue
        var local := (plume.point-origin)*basis
        if plume.age>.05 and intercept(local,(before-origin)*basis,plume.size*.58,crosswind): continue
        flying[alive]=plume
        alive+=1
    flying.resize(alive)

func render(view):
    var inv: Transform3D=view.boat.global_transform.affine_inverse()
    if finish:
        if dirty:
            patches.update(film)
            dirty=false
        finish.set_shader_parameter("to_hull",inv)
        finish.set_shader_parameter("coat",rain_coat)
        finish.set_shader_parameter("patches",film_peak)
        finish.set_shader_parameter("rain",view.squalls.rain)
        finish.set_shader_parameter("clock",view.clock)
        finish.set_shader_parameter("day",view.squalls.illumination)
    batch.visible_instance_count=flying.size()
    if flying.is_empty(): return
    var p: Vector3=view.boat.position
    layer.custom_aabb=AABB(p-Vector3(40,5,40),Vector3(80,14,80))
    paint.set_shader_parameter("to_hull",inv)
    paint.set_shader_parameter("light",view.squalls.illumination)
    paint.set_shader_parameter("tide",view.water.level)
    for i in flying.size():
        var drop := flying[i]
        var v := drop.velocity
        var scale := drop.size
        var basis := Basis.IDENTITY.scaled(Vector3(scale,1.+drop.seed_value,1.))
        batch.set_instance_transform(i,Transform3D(basis,drop.point))
        batch.set_instance_custom_data(i,Color(v.x,v.y,v.z,drop.age))
