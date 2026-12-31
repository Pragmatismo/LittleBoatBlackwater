## Filtered air noise. The mixer supplies gust strength and direction.
extends RefCounted

const RATE := 16000
const FRAMES := RATE*8

static func air_stream() -> AudioStreamWAV:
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
    return loop
