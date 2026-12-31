## F2 developer tools. Previewing a date never moves the boat or consumes time.
extends Control
const A = preload("res://almanac/sky.gd")
var save_path := "user://almanac.cfg"
const INK := Color("f8f5df")
const GOLD := Color("f6c477")
const MINT := Color("93dbc9")
const PANEL := Color("102e35")
const SIZE := Vector2(844,748)
var trial
var wall: int
var second := false
var selected := 0
var buttons := []
var hint := ""
const Wind = preload("res://wind.gd")
var direction := 0
var knots := 0
var gusts := true
const Weather = Wind.Weather
var pattern := Weather.SEASON
var number := 308
var restart := false

func _ready():
    hide()
    mouse_filter = MOUSE_FILTER_IGNORE

func edit():
    var c = trial.water.clock
    var wind = trial.water.wind
    pattern=wind.weather.mode
    number=wind.weather.key
    restart=false
    direction = roundi(wind.from_deg)
    knots = roundi(wind.speed*Wind.KNOTS)
    gusts = wind.variable
    wall = c.utc+c.zone-c.utc%60
    second = c.zone==0 and A.from_wall(wall)!=wall
    hint = "Replay complete. Select a new start." if c.ended else ""
    show()
    trial.mouse_mode()
    queue_redraw()

func close():
    hide()
    trial.mouse_mode()

func bump(step: int):
    var d := Time.get_datetime_dict_from_unix_time(wall)
    if selected==8:
        pattern=posmod(pattern+step,Weather.NAMES.size())
        return
    if selected==9:
        number=posmod(number+step,10000)
        return
    if selected>=5:
        pattern=Weather.MANUAL
        if selected==5: direction=posmod(direction+step*15,360)
        if selected==6: knots=clampi(knots+step,0,24)
        if selected==7: gusts=not gusts
        return
    if selected==0: wall += step*A.DAY
    elif selected==1 or selected==2:
        var index: int = d.year*12+d.month-1+step*(1 if selected==1 else 12)
        var y := index/12
        var m := index%12+1
        wall = A.stamp(y,m,mini(d.day,A.last_day(y,m)))+wall%A.DAY
    else: wall += step*(3600 if selected==3 else 60)
    wall = clampi(wall,A.stamp(2000,1,1),A.stamp(2100,1,1)-60)
    second = false
    hint = ""

func save_slot():
    var c = trial.water.clock
    var cfg := ConfigFile.new()
    cfg.set_value("watch","time",[c.utc,c.fraction,c.replay_start,trial.craft.wh])
    cfg.set_value("watch","capacity",trial.craft.capacity)
    var wind = trial.water.wind
    cfg.set_value("watch","wind",[wind.from_deg,wind.speed,wind.variable])
    cfg.set_value("watch","sea_edits",wind.sea_edits)
    cfg.set_value("watch","weather",wind.weather.settings())
    hint = "Current clock, weather and battery saved." if cfg.save(save_path)==OK else "Could not save this clock."

func restore_slot():
    var cfg := ConfigFile.new()
    if cfg.load(save_path)!=OK:
        hint = "No saved clock yet."
        return
    var state = cfg.get_value("watch","time",[])
    if not state is Array or state.size()!=4 or (state[2]!=0 and (state[0]<state[2] or state[0]>=state[2]+trial.water.clock.SPAN)):
        hint = "No usable time in this slot."
        return
    var wind = cfg.get_value("watch","wind",[])
    if wind is Array and wind.size()==3 and wind[0] is float and wind[1] is float and wind[2] is bool:
        trial.water.wind.configure(wind[0],wind[1],wind[2])
    trial.water.wind.sea_edits.clear()
    var edits = cfg.get_value("watch","sea_edits",[])
    if edits is Array and edits.size()<=64:
        for row in edits:
            if row is Array and row.size()==3 and row[0] is int and row[1] is float and row[2] is float:
                trial.water.wind.sea_edits.append(row)
    var wx = cfg.get_value("watch","weather",[])
    if wx is Array and wx.size()==3 and wx[0] is int and wx[1] is int and wx[2] is int:
        trial.water.wind.weather.set_pattern(wx[0],wx[1],wx[2])
    trial.water.clock.restore(state[0],state[2],state[1])
    var stored = cfg.get_value("watch","capacity",trial.craft.CAPACITY)
    if stored not in [trial.craft.CAPACITY,trial.craft.CAPACITY*2.]: stored=trial.craft.CAPACITY
    trial.craft.wh = clampf(state[3]/stored,0.,1.)*trial.craft.capacity
    trial.sync_date()
    close()

func perform(id: int):
    match id:
        10: wall = A.stamp(2026,6,14)+615*60
        11: wall = A.stamp(2026,12,11)+15*3600+45*60
        12: wall = A.stamp(2026,12,11)+23*3600+55*60
        18: wall = A.stamp(2026,11,15)+22*3600
        19: wall = A.stamp(2026,12,23)+17*3600+25*60
        20: wall = A.stamp(2026,12,9)+3600
        21:
            var clock = trial.water.clock
            if clock.replay_start: clock.set_date(clock.utc)
            else: clock.replay_gauge()
            trial.sync_date()
            close()
        22,23,24,25,26:
            selected = 5+(id-22)/2
            bump(-1 if id%2==0 else 1)
        27,28,29,30:
            selected=8+(id-27)/2
            bump(-1 if id%2 else 1)
        31: restart=not restart
        13: second = not second
        14: save_slot()
        15: restore_slot()
        16: close()
        17:
            # Applying an unchanged minute mustn't rewind a multi-day replay.
            var at := A.from_wall(wall,second)
            var c = trial.water.clock
            var wind=trial.water.wind
            var wx=wind.weather
            var change: bool = c.ended or at!=c.utc-c.utc%60
            var anchor: int = at if change else c.utc
            if pattern==wx.mode and number==wx.key and not restart: anchor=wx.start
            var dirty: bool = wx.settings()!=[pattern,number,anchor] or pattern==Weather.MANUAL
            # A forward clock jump ages an existing manual wind shift.
            # A new trial or a rewind starts with developed conditions.
            var edit_time: int=at if change else c.utc
            if pattern!=Weather.MANUAL or restart or edit_time<c.utc: edit_time=0
            wind.configure(direction,knots/Wind.KNOTS,gusts,edit_time)
            wx.set_pattern(pattern,number,anchor)
            if change: trial.set_scenario_time(at)
            elif dirty: trial.sync_weather()
            close()
        _:
            selected = id/2
            bump(1 if id%2==0 else -1)
    if id in [18,19,20]: pattern=Weather.FAIR
    if id==10: pattern=Weather.SEASON
    if id in [10,11,12,18,19,20]:
        second = false
        hint = ""
    queue_redraw()

func scale_to_fit() -> float:
    return minf(1.,minf(size.x/SIZE.x,size.y/SIZE.y))

func handle(e):
    if e is InputEventKey and e.pressed:
        match e.keycode:
            KEY_ESCAPE, KEY_F2:
                if not e.echo: close()
            KEY_R:
                if not e.echo: perform(21)
            KEY_LEFT: selected = posmod(selected-1,10)
            KEY_RIGHT, KEY_TAB: selected = (selected+1)%10
            KEY_UP: bump(1)
            KEY_DOWN: bump(-1)
            KEY_ENTER,KEY_KP_ENTER: perform(17)
        queue_redraw()
    if e is InputEventMouseButton and e.pressed:
        var p: Vector2 = (e.position-size*.5)/scale_to_fit()+SIZE*.5
        if e.button_index==MOUSE_BUTTON_LEFT:
            for item in buttons:
                if item[0].has_point(p):
                    perform(item[1])
                    break
        elif e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
            if p.y>92 and p.y<217: selected = clampi(int((p.x-43)/152),0,4)
            elif p.y>=364 and p.y<=445: selected=clampi(int((p.x-43)/254),0,2)+5
            elif p.y>=450 and p.y<505: selected=8 if p.x<410 else 9
            else: return
            bump(1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1)
        queue_redraw()

func label(x,y,w,value,pt:=16,ink:=INK):
    draw_string(ThemeDB.fallback_font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_CENTER,w,pt,ink)

func button(x,y,w,h,value,id,accent:=false):
    var rect := Rect2(x,y,w,h)
    draw_rect(rect,GOLD if accent else Color("23484d"))
    buttons.append([rect,id])
    label(x,y+h*.5+6,w,value,16,PANEL if accent else INK)

func _draw():
    buttons.clear()
    var c = trial.water.clock
    var utc := A.from_wall(wall,second)
    var d := Time.get_datetime_dict_from_unix_time(wall)
    var stamp := A.civil(utc)
    draw_rect(Rect2(Vector2.ZERO,size),Color("05131bc5"))
    draw_set_transform((size-SIZE*scale_to_fit())*.5,0.,Vector2.ONE*scale_to_fit())
    draw_rect(Rect2(Vector2.ZERO,SIZE),PANEL)
    draw_rect(Rect2(9,9,826,730),Color("43666a"),false,1.)
    label(0,44,844,"Developer options    /    Date, tide & weather",25,GOLD)
    label(0,75,844,"UK local time     ·     Arrow keys or wheel to adjust     ·     Enter to apply",16,MINT)
    for i in 5:
        var x := 43+152*i
        button(x,93,146,30,"+",i*2)
        label(x,158,146,[str(d.day),A.MONTHS[d.month-1],str(d.year),"%02d h"%d.hour,"%02d min"%d.minute][i],21,GOLD if i==selected else INK)
        button(x,177,146,30,"−",i*2+1)
        if i==selected: draw_rect(Rect2(x,93,146,114),GOLD,false,1.5)
    var sky := A.sun(utc,c.site)
    var status := "%s   %02d:%02d %s     /     %s UTC     /     Sun %+.1f°"%[A.WEEK[stamp.weekday],stamp.hour,stamp.minute,stamp.zone,A.hm((utc%86400)/60.),sky.altitude]
    label(0,241,844,status,17)
    if A.from_wall(wall)!=A.from_wall(wall,true):
        button(222,253,400,31,"Repeated hour   ·   Switch GMT / BST",13)
    else:
        var explanation := "Osea estimate   ·   %+.2f m AOD   ·   No weather correction"%c.tide.sample(utc)
        if stamp.hour!=d.hour: explanation = "UK clocks go forward. The missing hour will advance to 02:%02d."%d.minute
        label(0,271,844,explanation,16,MINT)
    for j in 3:
        button(43+j*254,289,248,29,["June bird trial","December dusk","Before midnight"][j],10+j)
        button(43+j*254,322,248,29,["Orion rising","Moon over the river","Dark skies"][j],18+j)
    draw_line(Vector2(43,358),Vector2(798,358),Color("476266"))
    for i in 3:
        var x := 43+i*254
        label(x,385,248,["MANUAL   /   FROM","MANUAL   /   SPEED","MANUAL   /   CONDITIONS"][i],13,MINT)
        if i==2:
            button(x,395,248,37,"Gusts & bank shelter" if gusts else "Steady everywhere",26)
        else:
            button(x,395,44,37,"−",22+2*i)
            button(x+204,395,44,37,"+",23+2*i)
            var rose := ["N","NE","E","SE","S","SW","W","NW"]
            label(x+44,421,160,("%s   %03d°"%[rose[roundi(direction/45.)%8],direction]) if i==0 else ("Calm" if knots==0 else "%d kn"%knots),20,INK)
        if selected==i+5: draw_rect(Rect2(x,395,248,37),GOLD,false,1.5)
    draw_line(Vector2(43,447),Vector2(798,447),Color("476266"))
    button(43,459,40,35,"‹",27)
    label(85,483,270,Weather.NAMES[pattern],19,GOLD if selected==8 else INK)
    button(358,459,40,35,"›",28)
    button(418,459,36,35,"−",29)
    label(456,483,128,"Seed %04d"%number,16,GOLD if selected==9 else INK)
    button(586,459,36,35,"+",30)
    if pattern>Weather.SEASON:
        button(640,459,154,35,"Restart on apply" if restart else "Restart trial",31,restart)
    else: label(631,483,170,"W   Book weather",15,MINT)
    label(0,522,844,Weather.NOTES[pattern],16,MINT)
    label(0,565,844,"Current    ·    %s    %02d:%02d %s    ·    %+.2f m AOD    ·    %.0f W solar"%[A.date_label(c.date),c.date.hour,c.date.minute,c.date.zone,trial.water.level,trial.craft.solar],17)
    var wx = trial.water.sky_at(c.utc,trial.craft.position)
    label(0,594,844,"%s   /   %s   ·   %.1f hPa   ·   %.1f °C"%[c.source(),wx.sky,wx.pressure,wx.temperature],15,MINT)
    label(0,632,844,hint if hint else "R   ·   Return to astronomical tide" if c.replay_start else "R   ·   Replay Harwich gauge from 11 Dec 2026    /    Changing the date exits replay.",15,GOLD)
    for i in 4: button(43+i*191,658,184,46,["Save current","Restore","Cancel","Apply"][i],14+i,i==3)
