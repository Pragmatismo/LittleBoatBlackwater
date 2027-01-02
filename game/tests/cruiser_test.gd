extends SceneTree
var errors := 0

func check(ok: bool, note: String):
    if not ok:
        push_error(note)
        errors+=1

func _initialize():
    run.call_deferred()

const Marconi=preload("res://fleet/marconi.gd")
const Hard=preload("res://fleet/hard.gd")

# A headless renderer does not return MultiMesh transforms. Inspect the
# actual transforms as they are submitted to the batches instead.
class SurveyFleet extends "res://fleet/cruisers.gd":
    var submitted:={}
    func group(key:String,pose:Transform3D):
        super.group(key,pose)
        if not submitted.has(key): submitted[key]=[]
        submitted[key].append(pose)

func check_club(scene):
    var site=scene.get_node("Marconi")
    var fleet=scene.cruisers
    var mapped:=0
    for row in scene.water.margin.places.buildings:
        var p:=Vector2(row[0],row[1])
        if not Marconi.ANCHORS.has(p): continue
        mapped+=1
        var node=site.get_node(Marconi.ANCHORS[p])
        check(Vector2(node.position.x,node.position.z)==p,"Building centre")
        check(absf(cos(node.rotation.y-row[5]))>.99999,"Building axis")
    check(mapped==4,"All four mapped footprints")
    check(Hard.contains(Vector2(9187,3100)) and Hard.contains(Vector2(9195,3128)),"Hard and crest")
    check(not Hard.contains(Vector2(9173,3150)),"Clubhouse clear of slip")
    var count:=0
    for key in fleet.submitted:
        var poses:Array=fleet.submitted[key]
        check(site.get_node(key).multimesh.instance_count==poses.size(),"Yard batch "+key)
        for pose in poses:
            if key=="EmptyTrolley": continue
            var p:=Vector2(pose.origin.x,pose.origin.z)
            check(not Hard.contains(p),"Boat clear of slip "+key)
            if key.begins_with("T1"):
                var gap:=INF
                for v in fleet.meshes[key].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
                    var q:Vector3=pose*v
                    gap=minf(gap,q.y-scene.water.bottom(Vector2(q.x,q.z)))
                check(absf(gap)<.003,"Tender ground contact "+str(p))
                count+=1
    check(count>10 and fleet.submitted.has("T1Open"),"Tender rack and open boats")
    for node in scene.get_children():
        if node is MeshInstance3D and node.material_override==fleet.finish:
            check(not Hard.contains(Vector2(node.position.x,node.position.z)),"Full hull clear of slip")
    print("Marconi footprints ",mapped,", tenders ",count,", moorings ",fleet.afloat.size())

func run():
    var trial=load("res://trial.tscn").instantiate()
    trial.view.cruisers=SurveyFleet.new()
    root.add_child(trial)
    trial.set_process(false)
    trial.set_physics_process(false)
    var scene=trial.view
    check_club(scene)
    var fleet=scene.cruisers
    var row=fleet.afloat[0]
    var p: Vector2=row.p
    var boat: MeshInstance3D=row.boat
    var yard: MeshInstance3D=scene.get_node("C1Yard")
    var initial:=yard.transform
    var sea=scene.wind_sea
    sea.count=0
    sea.last=100.
    fleet.update(1.,sea,p)
    check(is_equal_approx(boat.position.y,1.),"Waterline on still water")
    check(row.floor < -3., "Deep-water berth")
    var old_basis:=boat.basis
    sea.previous=p
    sea.count=1
    sea.packed[0]=Vector4(.42,.55,.21,.67)
    sea.last+=1./60.
    fleet.update(1.,sea,p)
    check(boat.position.y<1.003 and absf(boat.basis.z.y)<.001,"No immediate jump to wave slope")
    var step:=boat.transform
    fleet.update(1.,sea,p)
    check(step==boat.transform,"Paused updates preserve inertia")
    for i in 120:
        sea.last+=1./60.
        fleet.update(1.,sea,p)
    check(boat.position.y>1. and boat.basis.x.y>0 and boat.basis.z.y>0,"Heave, pitch and roll")
    check(boat.basis.is_conformal() and boat.basis.determinant()>0.999,"Rigid hull")
    check(row.flag.position.is_equal_approx(boat.transform*fleet.C1.MAST),"Burgee follows spar")
    var settled:=absf(boat.basis.z.y)
    var peak:=0.
    for i in 180:
        sea.last+=1./60.
        sea.packed[0]=Vector4(.42,.55,.21,.67+TAU*i/18.)
        fleet.update(1.,sea,p)
        if i>120: peak=maxf(peak,absf(boat.basis.z.y))
    print("Roll in rapid chop vs held slope ",peak," / ",settled)
    check(settled>.03 and peak<.1*settled,"Filter short waves")
    sea.last+=600.
    sea.count=0
    fleet.update(-1.1,sea,p)
    check(boat.basis.is_equal_approx(old_basis) and row.rate==Vector3.ZERO,"Reset on time jump")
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
    for cat in [false,true]:
        var dinghy: MeshInstance3D=scene.get_node("K1Yard" if cat else "D1Yard")
        var span:=1.19 if cat else .79
        var rest:=-1.53 if cat else 2.41
        var floor_y: float=(fleet.Dinghy.CAT_AXLE if cat else fleet.Dinghy.AXLE)-fleet.Dinghy.WHEEL
        for point in [Vector3(0,floor_y,span),Vector3(0,floor_y,-span),Vector3(rest,floor_y,0)]:
            var contact: Vector3=dinghy.transform*point
            var gap: float=contact.y-trial.water.bottom(Vector2(contact.x,contact.z))
            check(absf(gap)<.025,"Dinghy launching gear contact")
        var bounds:=dinghy.mesh.get_aabb()
        check(bounds.size.y>6. and bounds.size.x>4.,"Rig and hull")
        var rigged=fleet.Dinghy.new().build(cat,true)
        check(rigged.get_aabb().size.z>(2. if cat else 1.3),"Sailing beam")
    print("Cruiser failures ",errors)
    trial.free()
    await create_timer(.2).timeout
    quit(errors)
