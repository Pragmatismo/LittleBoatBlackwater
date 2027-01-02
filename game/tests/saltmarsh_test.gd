extends SceneTree

const Civil = preload("res://almanac/sky.gd")
var errors := 0

func check(ok: bool,why: String):
    if not ok:
        if errors<5: push_error(why)
        errors += 1

func _initialize():
    var water = load("res://waterway.gd").new(false,true)
    var strand = preload("res://view/strand.gd").new()
    var ground := ShaderMaterial.new()
    ground.shader = load("res://view/marsh.gdshader")
    var view := {"water":water,"ground":ground,"materials":[]}
    strand.install(view)
    var m = strand.marsh
    check(m.cells.size()==6000000,"4 m coverage")
    check(m.cell(Vector2(1788,2140))%8 in [0,7],"Hythe berth")
    for month in range(1,13):
        m.season(Civil.civil(Civil.stamp(2026,month,15)),ground)
        check(m.states.size()==6,"Calendar")
        if month==1:
            check(m.states[0].x==0 and m.states[1].w>.95,"January dieback and stems")
        if month==7:
            check(m.states[4].y>.95 and m.states[5].y<.45,"Lavender before aster")
        if month==9: check(m.states[5].y>.95,"Late aster")
    var counts := [0,0,0,0,0,0]
    var worst := 0
    var before := Time.get_ticks_usec()
    for z in 3:
        for x in 3:
            var tile := Vector2(4040+x*40,3240+z*40)
            var start := Time.get_ticks_usec()
            var stands: Dictionary = strand.salt_colonies(tile,water)
            worst = maxi(worst,Time.get_ticks_usec()-start)
            var repeat: Dictionary = strand.salt_colonies(tile,water)
            check(stands==repeat,"Stable roots")
            for k in stands:
                check(m.far[k].get_faces().size()<m.close[k].get_faces().size(),"Distant rig")
                counts[k] += stands[k].size()
                for pair in stands[k]:
                    var pose: Transform3D = pair[0]
                    var p := Vector2(pose.origin.x,pose.origin.z)
                    check(m.cell(p)%8==k+1 and not water.margin.blocks(p),"Habitat")
                    check(absf(pose.origin.y-water.bottom(p)+.018)<.001,"Ground contact")
    print("Northey 120 m square ",counts," slowest tile us ",worst," total incl checks ",Time.get_ticks_usec()-before)
    check(counts.min()>0,"Missing local species")
    var sample := Vector2(4100,3300)
    # Exercise real streamed batches through both viewing modes.
    var view3d := TestView.new()
    view3d.water = water
    view3d.ground = ground
    view3d.launch = {"air":Vector2.ONE}
    for tick in 12: strand.follow(view3d,sample)
    var tile = strand.patches[Vector2i(102,82)]
    check(tile.has_meta("colony_start"),"Missing tile")
    var first = tile.get_child(tile.get_meta("colony_start"))
    check(first.visibility_range_end==66.,"Ordinary range")
    view3d.aboard.binoculars = true
    strand.follow(view3d,sample)
    check(first.visibility_range_end==128.,"Telescope")
    view3d.aboard.binoculars = false
    strand.follow(view3d,sample)
    check(first.visibility_range_end==66.,"Return")
    view3d.free()
    print("Saltmarsh failures ",errors)
    quit(mini(1,errors))

class TestView extends Node3D:
    var water
    var ground
    var launch
    var clock := 0.
    var aboard := {"binoculars":false}
