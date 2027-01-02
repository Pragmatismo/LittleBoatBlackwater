## Offline sampling for habitats.py. UTC quarter-hours.
extends SceneTree

func _initialize():
    var tide = load("res://almanac/tide.gd").new()
    var sky = load("res://almanac/sky.gd")
    var samples := PackedFloat64Array()
    for t in range(sky.stamp(2026,1,1),sky.stamp(2027,1,1),900):
        samples.append(tide.sample(t))
    var out := FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
    out.store_buffer(samples.to_byte_array())
    out.close()
    quit()
