extends SceneTree
const A = preload("res://almanac/sky.gd")
const Clock = preload("res://almanac/clock.gd")
var errors := 0

func check(condition: bool, note: String):
    if not condition:
        push_error(note)
        errors += 1

func _initialize():
    run.call_deferred()

func run():
    var c := Clock.new()
    # UTide FUV (Harwich anomalies), then Python transfer (m AOD).
    for test in [[A.stamp(2000,1,1),-.804272,-.945759],[A.stamp(2026,6,14),.599315,1.450461],
            [A.stamp(2026,12,11),1.559708,2.038034],[A.stamp(2099,12,31),.945233,.977516]]:
        check(absf(c.tide.anomaly(test[0])-test[1])<.0001,"UTide phase and satellites")
        check(absf(c.tide.exact(test[0])-test[2])<.0001,"Osea transfer")
    var worst := 0.
    for i in 720:
        var t := c.utc+i*169733+319
        worst = maxf(worst,absf(c.sample(t)-c.tide.exact(t)))
    print("Largest sampled interpolation discrepancy (m) ",worst)
    check(worst<.002,"Cubic cache accuracy")
    var q := c.state_at(c.start,A.MALDON)
    check(q.level==q.osea_prediction and q.harwich_observation!=null and q.residual==null,"No cross-site subtraction")
    check(c.state_at(c.utc,A.MALDON).harwich_observation==null,"No invented observations")
    var date: int = c.date.midnight
    var turns := c.turns(date)
    check(turns.size()==3 and turns[1].high and absf(turns[1].utc-date-667*60)<90,"June high time")
    check(c.next_turn()==turns[1],"Next event on the curve")
    check(A.turn_time(date-3601).day==13,"23:59 stays on its own sheet")
    check(absf(turns[1].level-2.4)<.01,"June high level")
    var big: float = turns[1].level-turns[0].level
    var small := c.turns(date+10*A.DAY)
    check(big>absf(small[1].level-small[0].level)+.5,"Spring to neap change")
    for change in [A.stamp(2024,2,29),A.stamp(2026,3,29),A.stamp(2026,10,25),A.stamp(2026,12,31)]:
        var prev := {}
        for n in range(-1,2):
            var day: int = change+n*A.DAY
            for e in c.turns(day):
                check(A.civil(e.utc).midnight==day,"Correct UK day")
                if prev: check(e.utc>prev.utc and prev.high!=e.high and e.utc-prev.utc<9*3600,"No missing or duplicate turns")
                prev = e
    var initial := c.utc
    var launch := c.sample(initial)
    c.advance(31*A.DAY)
    check(c.utc==initial+31*A.DAY and not c.ended,"Continuous calendar")
    c.set_date(initial)
    check(is_equal_approx(c.sample(c.utc),launch),"Rewind reproducible")
    var trial = load("res://trial.tscn").instantiate()
    root.add_child(trial)
    trial.set_process(false)
    trial.set_physics_process(false)
    var r = trial.companion
    c = trial.water.clock
    check(trial.craft.clearance>0 and trial.water.rate>0,"Hythe launch")
    r.open_book()
    var key := InputEventKey.new()
    key.keycode = KEY_T
    key.pressed = true
    r.go(0)
    r.handle(key)
    await process_frame
    await process_frame
    check(r.spread==r.tides_page() and r.tide_pages.strip.size()==15 and r.tide_pages.selected==7,"Moon strip")
    r.pointer = Vector2(1250,300)
    r.queue_redraw()
    await process_frame
    await process_frame
    check(r.tide_pages.selected==14 and c.utc==initial,"Inspect a date without changing time")
    r.handle(key)
    await process_frame
    await process_frame
    check(r.tide_pages.second==c.utc,"Live log")
    r.handle(key)
    await process_frame
    await process_frame
    check(r.spread==r.tides_page()+2 and r.book.streams.size()==4,"Live stream page")
    trial.options.perform(21)
    check(c.replay_start==c.start and c.utc==c.start and trial.water.level==c.gauge(c.utc),"Explicit replay")
    await process_frame
    await process_frame
    trial.options.perform(21)
    check(not c.replay_start and trial.water.level==c.tide.sample(c.utc)+c.surge.height(c.utc),"Same date, forecast restored")
    r.go(r.last_page())
    await process_frame
    await process_frame
    check(r.book.methods.size()==6,"Sources chapter")
    print("Tide failures ",errors)
    quit(errors)
