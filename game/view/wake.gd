## A bounded history of free-moving wave packets and propeller turbulence.
## Positions are in metres, independent of the boat, camera and frame rate.
extends RefCounted

const STEP := 0.125
const LIFE := 23.0
const SPAN := 128.0
const PIXELS := 1024
const MAX_STAMPS := 1400
const STAMP := preload("res://view/stamp.gdshader")

class Packet:
    var center: Vector2
    var normal: Vector2
    var drift: Vector2
    var speed: float
    var amplitude: float
    var wash: bool
    var impact := false
    var age := 0.0
    var sample_in := 0.0

    func _init(p: Vector2, n: Vector2, flow: Vector2, travel: float, strength: float, churn: bool):
        center = p
        normal = n
        drift = flow
        speed = travel
        amplitude = strength
        wash = churn

    func velocity() -> Vector2:
        # Induced jet quickly slows, leaving the disturbed water to drift.
        return drift + normal * speed * (exp(-1.6*age) if wash else 1.0)

var history: Array[Packet] = []
var remainder := 0.0
var viewport: SubViewport
var batch := MultiMesh.new()
var buffer := PackedFloat32Array()
var last_active := false
var active_material: ShaderMaterial

func install(parent: Node, mat: ShaderMaterial):
    viewport = SubViewport.new()
    viewport.name = "WakeField"
    viewport.size = Vector2i(PIXELS,PIXELS)
    viewport.disable_3d = true
    viewport.transparent_bg = true
    viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
    parent.add_child(viewport)
    var layer := MultiMeshInstance2D.new()
    batch.transform_format = MultiMesh.TRANSFORM_2D
    batch.use_colors = true
    batch.mesh = QuadMesh.new()
    batch.instance_count = MAX_STAMPS
    batch.visible_instance_count = 0
    buffer.resize(12*MAX_STAMPS)
    layer.multimesh = batch
    layer.material = ShaderMaterial.new()
    layer.material.shader = STAMP
    viewport.add_child(layer)
    active_material = mat
    mat.set_shader_parameter("wake_field",viewport.get_texture())
    mat.set_shader_parameter("wake_span",SPAN)

func clear():
    history.clear()
    remainder = 0.0

func tick(dt: float, boat, water):
    remainder += dt
    while remainder >= STEP:
        remainder -= STEP
        evolve(water)
        if not boat.moored and not boat.grounded:
            emit(boat)

# Mark the water under a burst of spray. Only inject bubbles and surface
# roughness, since the incident crest already supplies the height.
func bow_foam(point: Vector2,outward: Vector2,current: Vector2,power: float):
    var patch := Packet.new(point,outward,current,.65,power,false)
    patch.impact=true
    patch.age=-remainder
    history.append(patch)

func emit(boat):
    var f: Vector2 = boat.bow()
    var relative: Vector2 = boat.velocity-boat.current
    var signed_speed := relative.dot(f)
    var ahead := f if signed_speed>=0.0 else -f
    var speed := relative.length()
    var strength := smoothstep(.09,2.45,speed)
    var p: Vector2 = boat.position
    var current: Vector2 = boat.current
    if strength>.002:
        var side := ahead.orthogonal()
        # Two shoulders and two smaller quarter waves. Store the emission
        # normal now so that steering later cannot rotate existing waves.
        for sign_value in [-1.0,1.0]:
            var n: Vector2 = side*sign_value
            var pressure := clampf(1.0+relative.dot(n)*.5,.6,1.4)
            var magnitude := strength*pressure
            var travel := clampf(speed*.317,.18,.95)
            history.append(Packet.new(p+ahead*2.15+n*.95,n,current,travel,magnitude,false))
            history.append(Packet.new(p-ahead*2.54+n*1.04,n,current,travel*.84,magnitude*.59,false))
    var thrust := clampf(boat.motor/boat.MAX_W,0.0,1.0)
    if thrust>.005 or strength>.002:
        var jet := -f if boat.lever>=0.0 else f
        history.append(Packet.new(p-f*3.38,jet,current,1.55*sqrt(thrust),.82*sqrt(thrust)+.18*strength,true))

func evolve(water):
    var count := 0
    for wave in history:
        var step := STEP+minf(0.,wave.age)
        wave.age += STEP
        if wave.impact and wave.age>=1.25: continue
        if wave.age>=LIFE or (wave.wash and wave.age>=17.0):
            continue
        wave.center += wave.velocity()*step
        wave.sample_in -= STEP
        if wave.sample_in<=0:
            var h: float = water.depth(wave.center)
            if h<.04:
                continue
            wave.drift = water.flow(wave.center)
            wave.sample_in = .5 if h>.6 else STEP
            if h<.30:
                wave.amplitude *= .89
                wave.speed *= .94
        history[count] = wave
        count += 1
    history.resize(count)

# One additive field shared by surface displacement, foam and reflections.
# Packed Transform2D and RGBA keep the upload to a single multimesh buffer.
func render(center: Vector2):
    if history.is_empty() and not last_active: return
    last_active = not history.is_empty()
    var origin := center.round()-Vector2.ONE*SPAN*.5
    active_material.set_shader_parameter("wake_origin",origin)
    var index := 0
    for wave in history:
        var age := wave.age+remainder
        var p := wave.center + wave.velocity()*remainder
        var n := wave.normal
        var amount := wave.amplitude
        if wave.impact:
            var bubbles := amount*(1.-smoothstep(.0,1.25,age))
            index = stamp(index,p-origin,n,.48+.47*age,.66+.31*age,0.,bubbles*.59,bubbles*.26)
        elif wave.wash:
            var churn := amount*exp(-age*.22)
            var width := .62+.135*age
            index = stamp(index,p-origin,n,width+.33,width,0,churn*.32,churn*.39)
        else:
            var amp := amount*(1.0-smoothstep(4.0,LIFE,age))
            var outer := amp/(1.0+.125*age)
            var length := .78+.058*age
            index = stamp(index,p-origin,n,.39+age*.033,length,.45*outer,.43*amp*exp(-.19*age),0)
            if age<13.0:
                index = stamp(index,p-origin-n*(.8+.045*age),n,.38+.031*age,length,.21*outer*(1.0-age/13.0),.05*outer,0)
    batch.buffer = buffer
    batch.visible_instance_count = index
    viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

func stamp(i: int, p: Vector2, n: Vector2, radius: float, length: float, r: float, g: float, b: float) -> int:
    if i>=MAX_STAMPS: return i
    var k := i*12
    const SCALE := PIXELS/SPAN
    buffer[k] = n.x*radius*2*SCALE
    buffer[k+1] = -n.y*length*2*SCALE
    buffer[k+3] = p.x*SCALE
    buffer[k+4] = n.y*radius*2*SCALE
    buffer[k+5] = n.x*length*2*SCALE
    buffer[k+7] = p.y*SCALE
    buffer[k+8] = r
    buffer[k+9] = g
    buffer[k+10] = b
    buffer[k+11] = 1.0
    return i+1
