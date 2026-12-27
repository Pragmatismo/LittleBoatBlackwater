## Verify both orientations of a mapped house, and the full regional batches.
extends SceneTree

const Buildings = preload("res://view/buildings.gd")
const Water = preload("res://waterway.gd")
var failures := 0

class TestSite extends Node3D:
    var water := Water.new(false,true)
    var materials: Array[ShaderMaterial] = []
    var valid_props := true

    func prop(p: Vector3, size: Vector3, _paint: String, rotation: Vector3):
        valid_props = valid_props and p.is_finite() and size.is_finite() and rotation.is_finite() and size[size.min_axis_index()]>0.

func check(ok: bool, reason: String):
    if not ok:
        failures += 1
        push_error(reason)

func _initialize():
    var view := TestSite.new()
    var towns := Buildings.new(view)
    var angle := .41
    for size in [Vector2(14,7),Vector2(7,14)]:
        towns.mapped([1512,2068,size.x,size.y,6.,angle,0])
        towns.finish()
        var group := view.get_child(-1) as MeshInstance3D
        var corners: PackedVector3Array = group.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
        var bounds := Vector2.ZERO
        for p in corners:
            var local := Vector2(p.x-1512,p.z-2068).rotated(angle)
            bounds = bounds.max(local.abs())
        check((bounds-size*.5-Vector2.ONE*.31).length()<.01,"Footprint or eaves misaligned")
        group.free()
    var records: Array = view.water.margin.places.buildings
    for b in records: towns.mapped(b)
    towns.finish()
    var cells := 0
    var faces := 0
    var labels := []
    for node in view.get_children():
        if node is Label3D: labels.append(node.text)
        if not node is MeshInstance3D: continue
        cells += 1
        var mesh: ArrayMesh = node.mesh
        check(mesh.get_aabb().is_finite(),"Invalid bounds at "+node.name)
        check(node.material_override in view.materials,"Missing reflection clip at "+node.name)
        faces += mesh.surface_get_array_index_len(0)/3
    check(cells>1 and cells<records.size()/4,"Expected spatially batched shells")
    check(faces>=records.size()*12,"Incomplete roof or wall geometry")
    check("THE OLD SHIP" in labels,"Missing Heybridge landmark")
    print(records.size()," mapped buildings, ",cells," batches, ",faces," triangles")
    check(view.valid_props,"Invalid architectural detail transform")
    view.free()
    quit(failures)
