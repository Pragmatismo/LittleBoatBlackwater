## Advect fine cloud texture through the much slower weather field.
## All distances supplied to the shader are kilometres, X east, Z south.
extends RefCounted
const Wx = preload("res://weather/atmosphere.gd")
const SIDE := 21
const SPACING := 2100.
const CENTRE := Vector2(5400.,3800.)
const INTERVAL := 120
const TILES := [12.,24.,48.]
static var billows: ImageTexture3D
static var filaments: ImageTexture
static var voxels := PackedByteArray()
var no_deck := false
var base := 0.
var origin := Vector2.ZERO
var shift_low := Vector2.ZERO
var rise := 0.
var current_map: Image
var atlas: ImageTexture
var frames := {}
var paths := []
var day := -1
var signature := []
var last := -1
var paints := []

static func noise() -> FastNoiseLite:
    var n := FastNoiseLite.new()
    n.frequency=.064
    n.fractal_octaves=4
    n.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
    return n

# Physics can run first (or without a renderer). Generate one shared field.
static func ensure_volume():
    if not voxels.is_empty(): return
    for layer in noise().get_seamless_image_3d(96,96,96,false,.22,true):
        voxels.append_array(layer.get_data())

func install(view):
    if not billows:
        ensure_volume()
        var volume: Array[Image]=[]
        for z in 96:
            volume.append(Image.create_from_data(96,96,false,Image.FORMAT_L8,voxels.slice(z*9216,(z+1)*9216)))
        billows=ImageTexture3D.new()
        billows.create(Image.FORMAT_L8,96,96,96,false,volume)
        var n := noise()
        n.frequency=.022
        n.fractal_octaves=6
        var paint := n.get_seamless_image(512,512,false,.22,true)
        paint.generate_mipmaps()
        filaments=ImageTexture.create_from_image(paint)
    paints=[view.sky_paint,view.watch.paint]
    for mat in paints:
        mat.set_shader_parameter("vapour",billows)
        mat.set_shader_parameter("filaments",filaments)
        mat.set_shader_parameter("map_scale",1000./(SPACING*SIDE))

# Integrate the three winds, including changes of direction. Choose the
# nearest whole number of tiles per UTC day and spread the small residual
# over 24 hours. Restoring a clock or jumping across midnight has no seam.
func integrate(wx,midnight: int):
    day=midnight
    paths=[[],[],[]]
    for path in paths: path.append(Vector2.ZERO)
    for h in 24:
        var winds: Array=wx.field(day+h*3600+1800,CENTRE).layer_motion
        for i in 3:
            paths[i].append(paths[i].back()+winds[i]*3.6)
    for i in 3:
        var total: Vector2=paths[i].back()
        var correction: Vector2=(total/TILES[i]).round()*TILES[i]-total
        for h in 25: paths[i][h]+=correction*(h/24.)

func offsets(seconds: float,p: Vector2) -> Array:
    var hour := (seconds-day)/3600.
    var h := clampi(floori(hour),0,23)
    var result := []
    for i in 3:
        var drift: Vector2=paths[i][h].lerp(paths[i][h+1],hour-h)
        result.append((p*.001-drift).posmod(TILES[i]))
    return result

# The upper half of the texture stores three layers and convective lift.
# The lower half carries rain, fog, veil development and sqrt normalised extinction.
func sample_row(wx,t: int,y: int,data: PackedColorArray):
    for x in SIDE:
        var p := CENTRE+(Vector2(x,y)-Vector2.ONE*(SIDE-1)*.5)*SPACING
        var a: Dictionary=wx.field(t,p)
        var j := y*SIDE+x
        data[j]=Color(a.cover.x,a.cover.y,a.ice,a.squall)
        data[j+SIDE*SIDE]=Color(minf(1.,sqrt(a.rain*.125)),a.fog,a.veil,sqrt(3./(.014*a.visibility)))

func fill(wx,t: int,rows: int) -> PackedColorArray:
    if not frames.has(t):
        var data := PackedColorArray()
        data.resize(SIDE*SIDE*2)
        frames[t]={"rows":0,"pixels":data}
    var frame: Dictionary=frames[t]
    for i in mini(rows,SIDE-frame.rows):
        sample_row(wx,t,frame.rows,frame.pixels)
        frame.rows+=1
    return frame.pixels

func update_map(wx,utc: int):
    var t := utc-utc%INTERVAL
    for k in frames.keys():
        if k<t or k>t+2*INTERVAL: frames.erase(k)
    var a := fill(wx,t,SIDE)
    var b := fill(wx,t+INTERVAL,SIDE)
    # Amortise the next frame over ordinary sailing.
    fill(wx,t+INTERVAL*2,1)
    var f := float(utc-t)/INTERVAL
    var img := Image.create(SIDE,2*SIDE,false,Image.FORMAT_RGBA8)
    no_deck=true
    var dry := true
    for j in a.size():
        var field := a[j].lerp(b[j],f)
        if j<SIDE*SIDE:
            if field.r>.058: no_deck=false
        elif field.r>.001 or field.g>.001: dry=false
        img.set_pixel(j%SIDE,j/SIDE,field)
    for mat in paints: mat.set_shader_parameter("no_deck",no_deck)
    paints[0].set_shader_parameter("dry_air",dry)
    current_map=img
    if not atlas:
        atlas=ImageTexture.create_from_image(img)
        for mat in paints: mat.set_shader_parameter("weather_map",atlas)
    else: atlas.update(img)

func update(water,p: Vector2):
    var wx=water.wind.weather
    var utc: int=water.clock.utc
    if signature!=wx.settings():
        signature=wx.settings()
        frames.clear()
        day=-1
        last=-1
    if not water.regional: p+=Wx.ORIGIN
    if utc!=last:
        last=utc
        var midnight := utc-utc%86400
        if day!=midnight: integrate(wx,midnight)
        update_map(wx,utc)
        var heights: Vector3=wx.field(utc,p).base*.001
        # Let a cloud deck sit above the mast even in near-saturated air.
        heights.x=maxf(.32,heights.x)
        base=heights.x
        for mat in paints: mat.set_shader_parameter("bases",heights)
    var shift := offsets(utc+water.clock.fraction,p)
    origin=(p-CENTRE)*.001
    shift_low=shift[0]
    rise=(utc%3600+water.clock.fraction)/3600.
    for mat in paints:
        mat.set_shader_parameter("rise",rise)
        mat.set_shader_parameter("station",origin)
        mat.set_shader_parameter("low_shift",shift[0])
        mat.set_shader_parameter("mid_shift",shift[1])
        mat.set_shader_parameter("high_shift",shift[2])

# A single CPU sight line for the glass, Sun or Moon. Mirror the low deck
# in clouds.gdshaderinc, including GL's half-texel offset and repeat edges.
static func volume_at(uv: Vector3) -> float:
    var p := uv.posmod(1.)*96.-Vector3.ONE*.5
    var cell := Vector3i(p.floor())
    var f := p-p.floor()
    var a := (cell+Vector3i.ONE*96)%96
    var b := (a+Vector3i.ONE)%96
    var y0 := a.y*96
    var y1 := b.y*96
    var z0 := a.z*9216
    var z1 := b.z*9216
    var bottom := lerpf(lerpf(voxels[z0+y0+a.x],voxels[z0+y0+b.x],f.x),
        lerpf(voxels[z0+y1+a.x],voxels[z0+y1+b.x],f.x),f.y)
    var top := lerpf(lerpf(voxels[z1+y0+a.x],voxels[z1+y0+b.x],f.x),
        lerpf(voxels[z1+y1+a.x],voxels[z1+y1+b.x],f.x),f.y)
    return lerpf(bottom,top,f.z)/255.

func at(km: Vector2) -> Color:
    if not current_map: return Color(0.,0.,0.,0.)
    var q := ((km+origin)*(1000./SPACING)+Vector2.ONE*(SIDE-1)*.5).clampf(.025,SIDE-1.025)
    var i := Vector2i(q)
    var f := q-q.floor()
    var a := current_map.get_pixel(i.x,i.y).lerp(current_map.get_pixel(i.x+1,i.y),f.x)
    var b := current_map.get_pixel(i.x,i.y+1).lerp(current_map.get_pixel(i.x+1,i.y+1),f.x)
    return a.lerp(b,f.y)

func through(ray: Vector3) -> float:
    if no_deck or voxels.is_empty() or ray.y<=0.: return 1.
    var start := maxf(.105,base-.15)/maxf(.012,ray.y)
    var stop := minf(23.,(base+4.8)/maxf(.012,ray.y))
    var t := .145*pow(1.12,floorf(log(start/.145)/log(1.12)))
    var light := 1.
    while t<stop and light>.012:
        var point := ray*t*1.06
        var stride := t*.12
        t*=1.12
        var xy := Vector2(point.x,point.z)
        var field := at(xy)
        if field.r<=.06: continue
        var h := point.y-base
        var top := 1.8+field.r*.48+field.a*3.2
        var shape := smoothstep(-.19,.2,h)*(1.-smoothstep(.26*top,top,h))
        var offset := (shift_low+xy)/12.
        var uv := Vector3(offset.x,offset.y,point.y*.115-rise)
        var puff := volume_at(uv)+.24*(volume_at(uv*3.+Vector3(.36,.73,.24))-.5)
        puff+=.11*(volume_at(uv*11.+Vector3(.14,.25,.66))-.5)
        var mass := maxf(0.,puff+field.r*.455-.729-(1.-shape)*.53)*smoothstep(.06,.18,field.r)
        if mass>.001: light*=exp(-mass*minf(.42,stride)*49.)
    return light

# One map for all opaque surfaces, both cameras and water highlights.
# Snap to the world lattice. The boat can travel without dragging shadows.
const PIXELS := 384
const PITCH := 14.
var patch: SubViewport
var projection: ShaderMaterial
var projected := []
var receivers := []

func install_shadow(view):
    patch=SubViewport.new()
    projection=ShaderMaterial.new()
    patch.name="Sunlight"
    patch.size=Vector2i(PIXELS,PIXELS)
    patch.disable_3d=true
    patch.render_target_update_mode=SubViewport.UPDATE_DISABLED
    view.add_child(patch)
    var screen := ColorRect.new()
    screen.size=Vector2(patch.size)
    projection.shader=preload("res://view/sun_patch.gdshader")
    projection.set_shader_parameter("span_km",PIXELS*PITCH*.001)
    projection.set_shader_parameter("vapour",billows)
    projection.set_shader_parameter("filaments",filaments)
    projection.set_shader_parameter("map_scale",1000./(SPACING*SIDE))
    screen.material=projection
    patch.add_child(screen)
    paints.append(projection)
    receivers=[view.squalls.haze,view.surface]
    for m in receivers:
        m.set_shader_parameter("sun_patch",patch.get_texture())
        m.set_shader_parameter("patch_span",PIXELS*PITCH)

func project_sun(w,p: Vector2):
    var c=w.clock
    var centre: Vector2=(p/PITCH).round()*PITCH
    var rising: bool=c.sun.direction.y>0.
    var tick: int=floori(c.fraction*8.) if rising else 0
    var key := [c.utc,tick,centre,signature]
    if projected==key: return
    projected=key
    projection.set_shader_parameter("sun_dir",c.sun.direction)
    projection.set_shader_parameter("centre_offset",(centre-p)*.001)
    for m in receivers: m.set_shader_parameter("patch_centre",centre)
    if rising: patch.render_target_update_mode=SubViewport.UPDATE_ONCE
