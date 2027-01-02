extends SceneTree
var errors := 0
var r

func check(ok: bool,note: String):
    if not ok:
        errors+=1
        push_error(note)

func _initialize():
    run.call_deferred()

func draw_page():
    r.queue_redraw()
    await process_frame
    await process_frame

func press(code: Key):
    var e:=InputEventKey.new()
    e.pressed=true
    e.keycode=code
    r.handle(e)

func click(id: int):
    for entry in r.buttons:
        if entry[1]!=id: continue
        var event:=InputEventMouseButton.new()
        event.position=r.size*.5+(entry[0].get_center()-r.SIZE*.5)*r.factor()
        event.pressed=true
        event.button_index=MOUSE_BUTTON_LEFT
        r.handle(event)
        return
    check(false,"Missing target "+str(id))

func run():
    var trial=load("res://trial.tscn").instantiate()
    root.add_child(trial)
    trial.set_physics_process(false)
    trial.set_process(false)
    r=trial.companion
    var w=trial.water
    var c=w.clock
    var initial: Array=[c.utc,w.level,trial.craft.position,trial.craft.wh,w.wind.weather.settings()]
    r.open_book()
    press(KEY_HOME)
    await draw_page()
    click(r.boats_page())
    await draw_page()
    check(r.spread==r.boats_page() and r.plate==null and r.sea_mark()=="","Fleet contents link")
    press(KEY_LEFT)
    check(r.spread==r.FIRST_BIRD+r.book.birds.size()-1,"Last bird before boats")
    press(KEY_RIGHT)
    await draw_page()
    click(r.cruiser_page())
    await draw_page()
    check(r.spread==r.cruiser_page() and r.studies.size()==3,"Cruiser spread")
    for texture in r.studies.values(): check(texture!=null,"Model plate")
    r.close_book()
    var copy=preload("res://book/reader.gd").new()
    root.add_child(copy)
    check(copy.spread==copy.cruiser_page(),"Cruiser bookmark")
    copy.free()
    r.open_book()
    await draw_page()
    click(r.dinghy_page())
    await draw_page()
    check(r.spread==r.dinghy_page() and r.studies.size()==4,"Dinghy comparison")
    for texture in r.studies.values(): check(texture!=null and texture.get_width()>0,"Dinghy picture")
    r.close_book()
    copy=preload("res://book/reader.gd").new()
    root.add_child(copy)
    check(copy.spread==copy.dinghy_page(),"Sailing Dinghies bookmark")
    copy.free()
    r.open_book()
    press(KEY_RIGHT)
    await draw_page()
    check(r.spread==r.tender_page() and r.studies.size()==2,"Tender after sailing dinghies")
    for texture in r.studies.values(): check(texture!=null and texture.get_width()>0,"Tender picture")
    r.close_book()
    copy=preload("res://book/reader.gd").new()
    root.add_child(copy)
    check(copy.spread==copy.tender_page(),"Tender bookmark")
    copy.free()
    r.open_book()
    press(KEY_RIGHT)
    check(r.spread==r.almanac_page(),"Daylight after boats")
    press(KEY_S)
    await draw_page()
    check(r.sea_mark()=="solar" and not r.example,"S opens solar log")
    press(KEY_A)
    await draw_page()
    check(r.spread==r.today_page() and not r.example,"Today defaults to live")
    check(r.book.sea.keys().size()==r.MARKS.size()-1,"One lesson per sea spread")
    for i in r.MARKS.size()-1:
        click(r.almanac_page()+i)
        await draw_page()
        check(not r.example and r.sea_mark()==r.MARKS[i],"Live spread "+r.MARKS[i])
        click(-7)
        await draw_page()
        check(r.example,"Illustration button")
        press(KEY_P)
        check(not r.example,"Return to live")
    check(initial==[c.utc,w.level,trial.craft.position,trial.craft.wh,w.wind.weather.settings()],"Illustrations do not run experiments on the boat")
    click(2)
    await draw_page()
    check(r.spread==2,"Landscape")
    click(r.today_page())
    var previous: Array=trial.pad.weather_key
    var wx=w.wind.weather
    wx.set_pattern(wx.GALE,308,c.utc-10800)
    trial.sync_weather()
    await draw_page()
    check(previous!=trial.pad.weather_key and w.level==c.sample(c.utc),"Calendar and live level refreshed")
    check(r.today.explain(c,c.surge.parts(c.utc)).contains("pressure"),"Wind against low pressure")
    trial.options.edit()
    trial.options.perform(10)
    trial.options.pattern=wx.SURGE
    trial.options.restart=true
    trial.options.perform(17)
    await draw_page()
    check(wx.mode==wx.SURGE and w.level-c.tide.sample(c.utc)>.4,"Playable surge from F2")
    var peak=c.next_turn()
    check(peak.high and peak.level>3.,"Surge on the June spring tide")
    c.replay_gauge()
    trial.sync_date()
    await draw_page()
    check(r.today.explain(c,Vector3.ZERO).contains("Harwich"),"No fake residual")
    press(KEY_P)
    r.open_book()
    check(not r.example,"Reopen in live mode")
    trial.free()
    await create_timer(.2).timeout
    print("Companion failures ",errors)
    quit(errors)
