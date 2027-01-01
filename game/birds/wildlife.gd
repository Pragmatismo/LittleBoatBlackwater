extends Node3D
const Reach = preload("res://birds/reach.gd")
const Perches = preload("res://view/perches.gd")
const Hunter = preload("res://birds/raptor.gd")
const Pose = preload("res://birds/pose.gd")
var reach
var models := {}
var flights := {}
var hunters := []
var fishers := []
var hunt_time := -1
var rings := MultiMesh.new()
var sighting := {}
var last_seen := ""
var watched_diver
var surface_hint := ""
var watch_until := 0.

var rendered := 0
var screens := {}

# The coast is a set of merged visual meshes without physics colliders.
# Index coarse opaque volumes once, and only test cells crossed by a sightline.
func screen(origin: Vector3, size: Vector3, yaw: float):
    var transform := Transform3D(Basis(Vector3.UP,yaw),origin)
    var box := AABB(-size*.5,size)
    var bounds := transform*box
    var low: Vector2i = reach.cell(Vector2(bounds.position.x,bounds.position.z))
    var high: Vector2i = reach.cell(Vector2(bounds.end.x,bounds.end.z))
    var volume := [transform.affine_inverse(),box,bounds]
    for x in range(low.x,high.x+1):
        for z in range(low.y,high.y+1):
            var key := Vector2i(x,z)
            if not screens.has(key): screens[key] = []
            screens[key].append(volume)

func in_structure(p: Vector2) -> bool:
    var index: Vector2i = reach.cell(p)
    if not screens.has(index): return false
    for volume in screens[index]:
        var local: Vector3 = volume[0]*Vector3(p.x,0.,p.y)
        # Screen volumes are rotated about the vertical. Test the footprint.
        local.y = 0.
        if volume[1].has_point(local): return true
    return false

func water_material(view,shader: Shader) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = shader
    mat.set_shader_parameter("wake_field",view.wake.viewport.get_texture())
    mat.set_shader_parameter("wake_span",view.wake.SPAN)
    view.buoy_paints.append(mat)
    return mat

func install(view):
    reach = Reach.new(view.water)
    reach.line_of_sight = exposed
    reach.hunting_tick = hunting_tick
    for id in Hunter.SITES:
        var hunter = Hunter.new(id)
        hunter.data = reach.species[id]
        hunters.append(hunter)
    reach.occupied = in_structure
    var skin := water_material(view,preload("res://birds/feather.gdshader"))
    for id in reach.species:
        for form in reach.species[id].forms:
            var capacity := 1 if reach.species[id].guild=="raptor" else Reach.MAX_BIRDS
            if reach.species[id].guild=="bankside": capacity = Perches.BEATS.size()
            models[form] = Pose.new(self,id,skin,capacity,form)
    for id in ["knot","starling"]:
        flights[id] = preload("res://birds/flock_mesh.gd").new(id,view.water)
        add_child(flights[id])
    var ripples := MultiMeshInstance3D.new()
    rings.transform_format = MultiMesh.TRANSFORM_3D
    rings.use_custom_data = true
    rings.mesh = PlaneMesh.new()
    rings.instance_count = Reach.MAX_BIRDS+Perches.BEATS.size()
    rings.visible_instance_count = 0
    ripples.multimesh = rings
    ripples.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ripples.material_override = water_material(view,preload("res://birds/rings.gdshader"))
    add_child(ripples)

func exposed(eye: Vector3,at: Vector3) -> bool:
    var low: Vector2i = reach.cell(Vector2(minf(eye.x,at.x),minf(eye.z,at.z)))
    var high: Vector2i = reach.cell(Vector2(maxf(eye.x,at.x),maxf(eye.z,at.z)))
    for x in range(low.x,high.x+1):
        for z in range(low.y,high.y+1):
            var key := Vector2i(x,z)
            if not screens.has(key): continue
            for volume in screens[key]:
                if volume[2].intersects_segment(eye,at)==null: continue
                var inv: Transform3D = volume[0]
                if volume[1].intersects_segment(inv*eye,inv*at)!=null: return false
    var n := ceili(eye.distance_to(at))
    for i in range(1,n):
        var p := eye.lerp(at,float(i)/n)
        var q := Vector2(p.x,p.z)
        if reach.water.bottom(q)>p.y+.04: return false
        if p.y<reach.water.level+.48 and reach.water.margin.blocks(q): return false
    return true

func observe(b,at: Vector3) -> Dictionary:
    return {"individual":b.identity,"species":b.key,"name":b.data.name,
        "plumage":b.plumage,"dress":b.data.forms[b.plumage],"action":b.action,"caption":b.data.verbs[b.action],"page":int(b.data.page),
        "month":reach.water.clock.date.month,"utc":reach.water.clock.utc,"minute":reach.water.minutes,"position":at,
        "place":reach.water.margin.area(Vector2(at.x,at.z))}

func add_beat(site: String,stations: Array):
    fishers.append(preload("res://birds/kingfisher.gd").new(site,stations,reach.species.kingfisher))

func hunting_tick(dt: float):
    for bird in fishers:
        if bird.active: bird.tick(reach,dt)
    for hunter in hunters:
        if hunter.active: hunter.tick(reach,flights,dt)

func update(view,elapsed: float):
    var clock = view.water.clock
    var reset: bool = clock.utc<hunt_time or clock.utc-hunt_time>maxf(2.,elapsed+1.)
    hunt_time = clock.utc
    for batch in flights.values():
        if reset: batch.flight.last_alarm = -INF
        batch.update(view.water,view.launch.position)
    reach.season.sample(reach.species,clock.date,clock.sun.altitude)
    reach.centre = view.launch.position
    for hunter in hunters:
        if reset: hunter.reset()
        hunter.visit(reach)
    for bird in fishers:
        if reset: bird.reset()
        bird.visit(reach)
    reach.advance(elapsed,view.launch.position)
    var cam: Camera3D = view.camera
    var looking: bool = view.aboard.binoculars
    var glass_range := minf(view.aboard.power*32.,3./maxf(view.squalls.extinction,.0001))
    var threshold := tan(deg_to_rad(cam.fov*.5))
    var factor: float = reach.fraction/Reach.STEP
    var closest := INF
    var ring_count := 0
    rendered = 0
    sighting = {}
    surface_hint = ""
    if not looking or reach.clock>watch_until or not reach.birds.has(watched_diver):
        watched_diver = null
    var visible_birds: Array = reach.birds.duplicate()
    for hunter in hunters:
        if hunter.active: visible_birds.append(hunter)
    for bird in fishers:
        if bird.active: visible_birds.append(bird)
    for b in visible_birds:
        if b.dormant and b.age>=b.duration: continue
        var p: Vector3 = b.previous.lerp(b.pos,factor)
        var ray := p-cam.position
        var dist := ray.length()
        var raptor: bool = b.data.guild=="raptor"
        if dist>(900. if raptor else 300.) or dist<.1: continue
        var progress: float = (b.ring_time+reach.fraction)/(1.9*sqrt(b.ring_size))
        if progress<1.:
            var radius: float = (.19+progress*1.18)*b.ring_size
            rings.set_instance_transform(ring_count,Transform3D(Basis.IDENTITY.scaled(Vector3(radius,1,radius)),b.ring))
            rings.set_instance_custom_data(ring_count,Color((1.-progress)*.8*sqrt(b.ring_size),0,0))
            ring_count += 1
        if b==watched_diver:
            if b.action=="dive": watch_until=reach.clock+3.
            elif b.action=="swim" and b.since_surface<2.8 and -ray.dot(cam.basis.z)>.84*dist:
                # Only signal a visible return near the last field of view.
                # Never give a bearing for a bird still underwater.
                if dist<=glass_range and exposed(cam.position,p+Vector3.UP*.18):
                    var bearing := posmod(roundi(rad_to_deg(atan2(ray.x,-ray.z))),360)
                    surface_hint="%s surfaced   ·   %03d°"%[b.data.name,bearing]
        if p.y<view.water.level-.49: continue
        var z := -ray.dot(cam.basis.z)
        if z<0.: continue
        var dx := ray.dot(cam.basis.x)
        var dy := ray.dot(cam.basis.y)
        if absf(dx)>z*threshold*2.6+1.: continue
        # Keep birds just outside the frame for the planar reflection.
        if absf(dy)>z*threshold+2.*absf(p.y-view.water.level)+1.: continue
        var t := clampf((b.age-Reach.STEP+reach.fraction)/b.duration,0.,1.)
        models[b.plumage].pose(b,p,lerp_angle(b.last_yaw,b.yaw,factor),reach.clock+reach.fraction,t,looking or dist<58.)
        rendered += 1
        var limit := minf(view.aboard.power*75.,3./maxf(view.squalls.extinction,.0001)) if raptor else glass_range
        if not looking or dist>limit or p.y<view.water.level-.095: continue
        var miss := Vector2(dx,dy).length()
        # At full magnification the head can be well outside the body target.
        var target := p+Vector3.UP*(.012 if b.key=="kingfisher" else .085)
        if b.key=="swan" or b.data.has("vigilance"):
            var head: Vector3 = models[b.plumage].head_world
            var offset := head-cam.position
            var to_head := Vector2(offset.dot(cam.basis.x),offset.dot(cam.basis.y)).length()
            if head.y>=view.water.level and to_head<miss:
                miss = to_head
                target = head
        var score := miss/dist
        var radius := .066 if b.key=="kingfisher" else .25
        if score>=closest or miss>radius+z*threshold*.067: continue
        var local: Vector3 = view.boat.to_local(target)
        var eye: Vector3 = view.aboard.eye()
        if AABB(Vector3(-1.,1.52,-1.62),Vector3(2.,.09,2.1)).intersects_segment(eye,local)!=null: continue
        if not exposed(cam.position,target): continue
        closest = score
        sighting = observe(b,p)
        last_seen = b.key
        if b.data.guild=="diver" and b.action in ["swim","dive"]:
            watched_diver=b
            watch_until=reach.clock+1.2
    for flock in flights.values():
        if looking and not flock.centres.is_empty():
            var range_m := minf(view.aboard.power*94.,3./maxf(view.squalls.extinction,.0001))
            closest = minf(closest,flock.identify(self,view,range_m,threshold,closest))
    rings.visible_instance_count = ring_count
    for rig in models.values(): rig.flush()
