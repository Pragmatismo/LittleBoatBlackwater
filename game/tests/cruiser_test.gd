extends SceneTree
var errors := 0

func check(ok: bool, note: String):
    if not ok:
        push_error(note)
        errors+=1

func _initialize():
    run.call_deferred()

func run():
    var trial=load("res://trial.tscn").instantiate()
    root.add_child(trial)
    trial.set_process(false)
    trial.set_physics_process(false)
    var scene=trial.view
    var fleet=scene.cruisers
    var row=fleet.afloat[0]
    var p: Vector2=row.p
    var boat: MeshInstance3D=row.boat
    var yard: MeshInstance3D=scene.get_node("C1Yard")
    var initial:=yard.transform
    var sea=scene.wind_sea
    sea.count=0
    fleet.update(1.,sea,p)
    check(is_equal_approx(boat.position.y,1.),"Waterline on still water")
    check(row.floor < -3., "Deep-water berth")
    var old_basis:=boat.basis
    sea.previous=p
    sea.count=1
    sea.packed[0]=Vector4(.42,.55,.21,.67)
    fleet.update(1.,sea,p)
    check(boat.position.y>1. and boat.basis.x.y>0 and boat.basis.z.y>0,"Heave, pitch and roll")
    check(boat.basis.is_conformal() and boat.basis.determinant()>0.999,"Rigid hull")
    check(row.flag.position.is_equal_approx(boat.transform*fleet.C1.MAST),"Burgee follows spar")
    fleet.update(-1.1,sea,p)
    check(boat.position.y<-.85 and yard.transform==initial,"Tide independent of yard")
    sea.count=0
    fleet.update(row.floor-.5,sea,p)
    check(is_equal_approx(boat.position.y,row.floor) and boat.basis.is_equal_approx(old_basis),"Grounding limit")
    var vertices=yard.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
    var feet=[false,false]
    for q in vertices:
        if q.y < -1.029:
            feet[int(q.z>0)]=true
            check(absf(q.z)>.8 and absf(q.y+1.03)<.001,"Only keel soles touch down")
            var world: Vector3=initial*q
            var gap: float=world.y-trial.water.bottom(Vector2(world.x,world.z))
            check(gap>.06 and gap<.234,"Pads reach the ground")
    check(feet==[true,true],"Both soles")
    check(yard.mesh.get_surface_count()==1,"One surface per yacht")
    print("Cruiser failures ",errors)
    trial.free()
    await create_timer(.2).timeout
    quit(errors)
