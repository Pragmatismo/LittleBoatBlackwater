## godot --headless --path game --script tests/flock_test.gd
extends SceneTree
const S = preload("res://almanac/sky.gd")
const Flight = preload("res://birds/flock.gd")
var errors := 0

func _initialize():
    run.call_deferred()

func check(ok: bool,why: String):
    if ok: return
    errors += 1
    if errors<12: push_error(why)

func run():
    var trial = load("res://trial.tscn").instantiate()
    root.add_child(trial)
    trial.set_process(false)
    trial.set_physics_process(false)
    var w = trial.water
    var view = trial.view
    var wildlife = view.wildlife
    var knot = wildlife.flights.knot
    var star = wildlife.flights.starling
    var k = knot.flight
    var s = star.flight
    var stamp := S.stamp(2026,12,11)
    check(k.shelf>0. and k.shelf<.5,"Northey shelf")
    k.tide(k.shelf+.05,.0002,.9,1.)
    check(k.sections==0,"Small tide")
    k.tide(k.shelf+.05,.0002,2.4,1.)
    check(k.stage=="bank","Flood lift")
    k.tide(k.shelf+.05,-.0002,2.4,1.)
    check(k.stage=="roost","No second display on ebb")
    k.tide(k.shelf-.009,-.0002,2.4,1.)
    k.arrange(w)
    for i in k.sections:
        check(k.frames[i].origin.y<20. and k.frames[i].origin.x>3600.,"Direct return on ebb")
    k.tide(k.shelf-.04,-.0002,2.4,1.)
    check(k.stage=="probe","Back to feeding")
    check(Flight.evening_peak(5000.,.98)<Flight.evening_peak(5000.,0.),"Earlier under cloud")
    var before := -1
    var high := -1
    var dusk := -1
    var steps := {}
    var star_steps := {}
    for minute in 1440:
        w.clock.set_date(stamp+minute*60)
        w.advance(0.)
        k.update(w,k.centre)
        s.update(w,s.centre)
        if k.sections>0: steps[k.stage]=true
        if s.sections>0: star_steps[s.stage]=true
        if k.stage=="bank":
            check(w.rate>0.,"Wrong tidal direction")
            if minute in range(540,780):
                if before<0: before=minute
                high=minute
        if s.stage=="murmurate":
            check(absf(w.clock.utc-s.sunset)<1600 and minute>720,"Morning murmuration")
            if dusk<0: dusk=minute
    for action in ["probe","bank","roost","fly"]: check(steps.has(action),action)
    for action in ["fly","murmurate","roost"]: check(star_steps.has(action),action)
    print("11 December, GMT. Knot ",S.hm(before)," to ",S.hm(high)," · starling starts ",S.hm(dusk))
    check(before>0 and dusk>high,"Independent watch windows")
    view.aboard.change(view.aboard.WALK)
    view.aboard.topside=true
    view.aboard.binoculars=true
    view.aboard.power=10.
    view.camera.fov=9.25
    for item in [[knot,(before+high)/2,Vector2(3350,2450),"bank"],[star,dusk+7,Vector2(2300,2380),"murmurate"]]:
        var batch = item[0]
        var flight = batch.flight
        var origin: Vector2 = item[2]
        trial.craft.position=origin
        trial.set_scenario_time(stamp+item[1]*60)
        check(w.level-w.bottom(origin)>.55,"Sightline from navigable water")
        view.boat.position=Vector3(origin.x,w.level,origin.y)
        view.camera.position=view.boat.position+Vector3.UP*3.5
        batch.update(w,origin)
        check(batch.centres.size()>20 and batch.centres.size()<=Flight.LIMIT,"Number of sections")
        if batch.centres.is_empty(): continue
        var point: Vector3 = batch.centres[0]
        view.camera.look_at(point)
        view.squalls.extinction=.0003
        wildlife.update(view,0.)
        print(flight.key," · ",batch.centres.size()*Flight.SECTION," · ",flight.watch(w)," · ",wildlife.sighting)
        check(wildlife.sighting.get("species")==flight.key and wildlife.sighting.get("action")==item[3],"Telescope "+flight.key)
        check(wildlife.sighting.get("individual","bad")=="","Flock tagged as one individual")
        var reader=trial.companion
        reader.open_book()
        reader.go(int(wildlife.reach.species[flight.key].page)/2,true)
        await process_frame
        await process_frame
        check(reader.studies.size()==2 and reader.studying,"Seasonal plates")
        reader.hide()
        view.squalls.extinction=.18
        wildlife.update(view,0.)
        check(wildlife.sighting.get("species")!=flight.key,"Fog")
        var begin := Time.get_ticks_usec()
        for tick in 120:
            w.clock.advance(.04)
            batch.update(w,origin)
            var i: int = batch.serials[0]
            check(flight.frames[i].is_finite() and absf(flight.frames[i].basis.determinant()-1.)<.002,"Invalid axes")
        print("Mean flock update µs ",(Time.get_ticks_usec()-begin)/120.)
        check(point.distance_to(batch.centres[0])>8.,"Frozen flock")
        w.clock.set_date(stamp+item[1]*60)
        w.advance(0.)
        batch.update(w,origin)
        check(point.distance_to(batch.centres[0])<.002,"Date jump")
        batch.update(w,Vector2(8000,5000))
        check(batch.centres.is_empty() and batch.multimesh.visible_instance_count==0,"Outside range")
    for hour in 24:
        w.clock.set_date(S.stamp(2026,6,12)+hour*3600)
        w.advance(0.)
        for f in [k,s]:
            f.update(w,f.centre)
            check(f.sections==0,"Large summer gathering")
    trial.free()
    await create_timer(.2).timeout
    print("Flock failures ",errors)
    quit(errors)
