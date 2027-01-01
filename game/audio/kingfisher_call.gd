## One soft flight whistle. A synthetic approximation of a descending call,
## not a recording. Use the outdoor bus so it is muffled inside the cabin.
extends RefCounted

static func make() -> AudioStreamWAV:
    const RATE := 32000
    const FRAMES := 3968
    var pcm := PackedByteArray()
    pcm.resize(FRAMES*2)
    var phase := 0.
    for i in FRAMES:
        var u := i/float(FRAMES)
        var envelope := smoothstep(0.,.072,u)*(1.-smoothstep(.52,1.,u))
        var hz := 6290.-1300.*smoothstep(.02,1.,u)+49.*sin(19.*u)
        phase += TAU*hz/RATE
        var sample := .79*sin(phase)+.048*sin(2.*phase)
        pcm.encode_s16(i*2,roundi(sample*envelope*32767.))
    var clip := AudioStreamWAV.new()
    clip.mix_rate = RATE
    clip.format = AudioStreamWAV.FORMAT_16_BITS
    clip.data = pcm
    return clip
