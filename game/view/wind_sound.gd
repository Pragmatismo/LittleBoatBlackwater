## A loop of filtered noise. Gusts come from the moving air, not the sample.
extends AudioStreamPlayer

const RATE := 16000
const FRAMES := RATE*8

func _ready():
    var noise := RandomNumberGenerator.new()
    noise.seed = 491
    var data := PackedByteArray()
    data.resize(FRAMES*2)
    var low := 0.
    var mid := 0.
    var high := 0.
    for i in FRAMES:
        var white := noise.randf_range(-1.,1.)
        low += .016*(white-low)
        mid += .068*(white-mid)
        high += .24*(white-high)
        var air := (mid-low)*3.2+(high-mid)*.39
        var fade := smoothstep(0.,96.,minf(i,FRAMES-1-i))
        data.encode_s16(i*2,roundi(32767.*clampf(air*fade,-1.,1.)))
    var loop := AudioStreamWAV.new()
    loop.mix_rate = RATE
    loop.format = AudioStreamWAV.FORMAT_16_BITS
    loop.data = data
    loop.loop_end = FRAMES
    loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
    stream=loop
    volume_db=-80.
    if DisplayServer.get_name()!="headless": play()

func listen(scene,dt: float):
    stream_paused=dt<=0.
    if stream_paused: return
    var crew = scene.aboard
    var speed: float = scene.launch.apparent.length()
    var inside: bool = crew.first_person() and not crew.topside and crew.climb_time==0. and crew.eye().z<.58
    var strength := minf(1.,speed/12.)
    var gain := (.035*strength+.26*pow(strength,1.45))*(.20 if inside else 1.)
    var ease := 1.-exp(-dt*4.)
    volume_db = linear_to_db(lerpf(db_to_linear(volume_db),maxf(.0001,gain),ease))
    pitch_scale = lerpf(pitch_scale,(.76+.56*strength)*(.74 if inside else 1.),ease)
