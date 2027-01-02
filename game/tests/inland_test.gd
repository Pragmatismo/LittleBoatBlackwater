extends SceneTree

const Civil = preload("res://almanac/sky.gd")
const Inland = preload("res://view/inland.gd")
var errors := 0

class Site extends Node3D:
    var water = load("res://waterway.gd").new(false,true)
    var materials: Array[ShaderMaterial] = []
    var ground := ShaderMaterial.new()

func check(ok: bool,why: String):
    if not ok:
        push_error(why)
        errors += 1

func _initialize():
    var v := Site.new()
    v.ground.shader = load("res://view/marsh.gdshader")
    var m := Inland.new()
    for i in 16: m.register(Vector3(1740+i*8,2.8,2150),9.)
    var saved := m.trees.duplicate(true)
    m.install(v)
    var count := 0
    for group in v.get_children(): count += group.multimesh.instance_count
    check(count==16 and saved.size()>=2,"Mapped tree batches")
    check(m.cells.size()==6000000,"Grid")
    check(m.cell(Vector2(1863,2409))==0 and m.cell(Vector2(2300,2479))==0,"Park lakes")
    check(m.cell(Vector2(-1,30))==0,"West edge")
    check(m.models.size()==8,"Plant types")
    for k in 8:
        var a := m.models[k].surface_get_arrays(0)
        var parts := {}
        for uv in a[Mesh.ARRAY_TEX_UV]: parts[roundi(uv.x)] = true
        check(parts.has(1),"Foliage")
        if k<4: check(parts.has(0) and a[Mesh.ARRAY_TEX_UV2]!=null,"Winter branches")
        if k in [2,3]: check(parts.has(2) and parts.has(3),"Hedge blossom and fruit")
    for month in range(1,13):
        m.season(Civil.civil(Civil.stamp(2028,month,15)),v.ground)
        for state in m.states:
            check(state==state.clampf(0.,1.),"Monthly state")
        match month:
            1: check(m.states[0].x==0 and m.states[7].w>.9,"Bare oak and standing reeds")
            3: check(m.states[2].y>.9 and m.states[2].x==0 and m.states[3].y==0,"Early blackthorn")
            5: check(m.states[3].y>.9 and m.states[0].x>.9,"Hawthorn and oak")
            7: check(m.states[6].y>.9,"Wild carrot")
            10: check(m.states[3].z>.9 and m.states[0].x<.75,"Haws and leaf fall")
    check(v.get_child_count()==saved.size(),"No reseeding on date changes")
    var samples := [Vector2(1794,2318),Vector2(2086,2478),Vector2(2154,2094),Vector2(2438,2218)]
    for p in samples:
        var group := Node3D.new()
        m.scatter(group,(p/40.).floor()*40.,v.water)
        var seen := []
        for item in group.get_children(): seen.append(m.models.find(item.multimesh.mesh)+1)
        check(seen.has(m.cell(p)),"Verge at "+str(p))
        group.free()
    v.free()
    print("Inland failures ",errors)
    quit(errors)
