extends SceneTree
var failures := 0
var trial
var crew
var draws := 0

func check(ok:bool,reason:String):
    if not ok:
        failures+=1
        push_error(reason)

func key(code: Key):
    var e:=InputEventKey.new()
    e.keycode=code
    e.pressed=true
    trial._unhandled_input(e)

func aim(at:Vector3):
    var v:Vector3=crew.eye().direction_to(at)
    crew.yaw=atan2(-v.x,-v.z)
    crew.pitch=asin(v.y)

func _initialize():
    run.call_deferred()

func run():
    trial=load("res://trial.tscn").instantiate()
    root.add_child(trial)
    trial.set_process(false)
    trial.set_physics_process(false)
    var guide=trial.binder
    guide.draw.connect(func():draws+=1)
    crew=trial.view.aboard
    for id in ["original","solo","second_pack","party_plus_500","strip_500","party_bags_forward","starboard","low_500","high_500","aft_500","party"]:
        trial.select_boat(id)
        crew.change(crew.WALK)
        crew.feet=Vector2(0,-.93)
        crew.opened.Electronics=false
        key(KEY_CTRL)
        for i in 24: trial._physics_process(1./60.)
        var target:=Vector3(.045,guide.floor_height(id!="original")+.065,-2.029)
        aim(target)
        check(not guide.in_view(crew),"Closed doors")
        aim(crew.TARGETS.Electronics[0])
        key(KEY_E)
        trial._process(.5)
        check(crew.opened.Electronics,"Access bay")
        aim(target)
        check(guide.in_view(crew),"Sight line "+id)
        key(KEY_E)
        check(guide.visible and not trial.hud.visible and guide.current==id,"Read "+id)
        var start:Vector2=crew.feet
        var clock:float=trial.water.clock.fraction
        trial._physics_process(1./60.)
        check(start==crew.feet and trial.water.clock.fraction!=clock,"Underway reading")
        key(KEY_HOME)
        for i in guide.INDEX.size():
            check(guide.spread==i,"Turn pages")
            await process_frame
            await process_frame
            if i in [5,6,8]:
                for j in 4:
                    key(KEY_C)
                    await process_frame
            key(KEY_RIGHT)
        key(KEY_X)
        key(KEY_Q)
        check(not guide.visible and trial.hud.visible and crew.mode==crew.HELM,"Return to helm")
        check(guide.records.runs[id].power.size()==6,"Power sweep")
    var data:Dictionary=guide.records.runs
    check(data.solo.diameter==17.35 and data.solo.advance==13.07,"Reference turn")
    check(data.strip_500.reverse[0]<data.solo.reverse[0] and data.solo.reverse[0]<data.party_plus_500.reverse[0],"Braking order")
    check(data.low_500.cm==data.high_500.cm and data.low_500.roll!=data.high_500.roll,"Equal tracks, different rolls")
    check(data.second_pack.power[5][2]>1.99*data.solo.power[5][2],"Twin pack endurance")
    check(draws>=110,"Draw all sheets")
    for message in guide.errors.slice(0,5): check(false,message)
    print("Binder draws ",draws," / overflows ",guide.errors.size()," / failures ",failures)
    trial.free()
    await create_timer(.2).timeout
    quit(failures)
