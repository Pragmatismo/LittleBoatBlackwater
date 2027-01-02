## One physical copy on the starboard sideboard. Time still passes aboard.
extends Control

const SIZE := Vector2(1360,780)
const INK := Color("213532")
const TEAL := Color("21605a")
const RUST := Color("9c422c")
const RULE := Color("bfaa83")
const PAPER := Color("faf2dc")
const GOLD := Color("edc381")
const TONES := [Color("e7deca"), Color("c7ccae"), Color("77a394"), TEAL]
const MONTHS := ["J","F","M","A","M","J","J","A","S","O","N","D"]
const FIRST_BIRD := 4
var book: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://book/pages.json"))
var serif := SystemFont.new()
var sans := ThemeDB.fallback_font
var spread := 0
var buttons: Array = []
var plate: Texture2D
var studies := {}
var credits := false
var studying := false
var last_seen := ""
var pointer := Vector2(-1,-1)
var trial
var clock = preload("res://almanac/clock.gd").new()
var tide_pages := preload("res://book/tide_pages.gd").new()
var watch_pages := preload("res://book/watch_pages.gd").new()
var thunder_page := preload("res://book/thunder_page.gd").new()
var weather_page := preload("res://book/weather_page.gd").new()
var solar_page := preload("res://book/solar_page.gd").new()
var today := preload("res://book/almanac_page.gd").new()
var lessons := preload("res://book/lessons.gd").new()
var example := false
var annual := preload("res://book/daylight.gd").new()

func boats_page() -> int:
    return FIRST_BIRD+book.birds.size()

func cruiser_page() -> int:
    return boats_page()+1

func dinghy_page() -> int:
    return cruiser_page()+1

func tender_page() -> int:
    return dinghy_page()+1

func almanac_page() -> int:
    return tender_page()+1

const MARKS := ["daylight","sky","moon","tides","log","streams","today","solar","thunder","weather","wind","methods"]

func last_page() -> int:
    return almanac_page()+MARKS.size()-1

func tides_page() -> int:
    return almanac_page()+3

func moon_page() -> int:
    return almanac_page()+2

var study_minute := -1

func _process(_dt):
    if visible and studying and study_minute!=clock.utc/60: queue_redraw()
    if visible and spread==3 and clock.date.month!=printed_month:
        queue_redraw()
    if visible and spread in [tides_page()+1,tides_page()+2] and tide_pages.second!=clock.utc:
        queue_redraw()
    if visible and spread==moon_page() and watch_pages.minute!=clock.utc/60:
        queue_redraw()

func _ready():
    hide()
    mouse_filter = MOUSE_FILTER_IGNORE
    serif.font_names = PackedStringArray(["Georgia","Liberation Serif","Times New Roman","DejaVu Serif"])
    var saved := ConfigFile.new()
    if saved.load("user://companion.cfg")==OK:
        var mark = saved.get_value("book","mark","")
        for i in book.birds.size():
            if book.birds[i].id==mark: spread = FIRST_BIRD+i
        if mark=="tender": spread = tender_page()
        if mark=="dinghies": spread = dinghy_page()
        if mark=="bilge_cruiser": spread = cruiser_page()
        if mark=="boats": spread = boats_page()
        if mark in MARKS: spread = almanac_page()+MARKS.find(mark)
        if mark in ["home","hook_page","season","calendar"]: spread = ["home","hook_page","season","calendar"].find(mark)

func in_view(crew) -> bool:
    if crew.mode!=crew.WALK or crew.topside or crew.binoculars or crew.climb_time>0.: return false
    var ray: Vector3 = -crew.look().z
    if ray.y>-.12 or crew.feet.y>.32: return false
    var reach: float = (.60-crew.eye().y)/ray.y
    var p: Vector3 = crew.eye()+ray*reach
    return reach>0 and reach<1.45 and absf(p.x-.594)<.17 and absf(p.z+.25)<.236

func open_book():
    show()
    go(spread)

func close_book():
    hide()
    plate = null
    studies.clear()
    var cfg := ConfigFile.new()
    var mark := "daylight"
    if spread==boats_page(): mark = "boats"
    elif spread==tender_page(): mark = "tender"
    elif spread==dinghy_page(): mark = "dinghies"
    elif spread==cruiser_page(): mark = "bilge_cruiser"
    elif spread>=almanac_page(): mark = MARKS[spread-almanac_page()]
    else:
        mark = book.birds[spread-FIRST_BIRD].id if spread>=FIRST_BIRD else ["home","hook_page","season","calendar"][spread]
    cfg.set_value("book","mark",mark)
    cfg.save("user://companion.cfg")

func last_sighting():
    for i in book.birds.size():
        if book.birds[i].id==last_seen:
            go(FIRST_BIRD+i,true)
            return

func sea_mark() -> String:
    if spread<almanac_page() or spread>=last_page(): return ""
    return MARKS[spread-almanac_page()]

func today_page() -> int:
    return almanac_page()+MARKS.find("today")

func toggle_example():
    if sea_mark().is_empty(): return
    example=not example
    queue_redraw()

func go(page: int, notes:=false):
    example=false
    spread = clampi(page,0,last_page())
    credits = false
    plate = null
    studies.clear()
    studying = false
    if spread==tender_page():
        for key in ["tender","thwarts"]:
            studies[key]=illustration("res://book/plates/"+key+".webp")
    elif spread==dinghy_page():
        for key in ["laser","laser_yard","dart","dart_yard"]:
            studies[key]=illustration("res://book/plates/"+key+".webp")
    elif spread==cruiser_page():
        for view in ["hull","feet","rig"]:
            studies[view]=illustration("res://book/plates/c1_"+view+".webp")
    elif spread>=FIRST_BIRD and spread<boats_page():
        var row: Dictionary = book.birds[spread-FIRST_BIRD]
        studying = notes and row.has("observations")
        if studying:
            for form in row.forms:
                studies[form] = illustration("res://book/june/"+form+".webp")
            plate = studies[row.id]
        else:
            plate = illustration("res://book/plates/"+row.id+".webp")
    queue_redraw()

func illustration(path: String) -> Texture2D:
    if ResourceLoader.exists(path): return load(path)
    return ImageTexture.create_from_image(Image.load_from_file(path))

func factor() -> float:
    return minf(size.x/SIZE.x,size.y/SIZE.y)

# True hands the player back to the simulation.
func handle(e) -> bool:
    if e is InputEventKey and e.pressed and not e.echo:
        match e.keycode:
            KEY_E, KEY_ESCAPE, KEY_Q: return true
            KEY_LEFT, KEY_PAGEUP: go(spread-1)
            KEY_RIGHT, KEY_PAGEDOWN: go(spread+1)
            KEY_HOME: go(0)
            KEY_C: go(3)
            KEY_A: go(today_page())
            KEY_S: go(almanac_page()+MARKS.find("solar"))
            KEY_P: toggle_example()
            KEY_T: go(spread+1 if spread in [tides_page(),tides_page()+1] else tides_page())
            KEY_L: go(last_page()-3)
            KEY_W: go(last_page()-2)
            KEY_I: go(last_page()-1)
            KEY_N: go(almanac_page()+1)
            KEY_D: go(almanac_page())
            KEY_G: last_sighting()
            KEY_B: go(spread,not studying)
    if e is InputEventMouse:
        pointer = (e.position-size*.5)/factor()+SIZE*.5
        queue_redraw()
        if e is InputEventMouseButton and e.pressed:
            match e.button_index:
                MOUSE_BUTTON_WHEEL_DOWN: go(spread+1)
                MOUSE_BUTTON_WHEEL_UP: go(spread-1)
                MOUSE_BUTTON_LEFT:
                    for pair in buttons:
                        if pair[0].has_point(pointer):
                            match pair[1]:
                                -7: toggle_example()
                                -6: last_sighting()
                                -5: go(spread,not studying)
                                -1: return true
                                -2: credits = not credits
                                -3: OS.shell_open(book.birds[spread-FIRST_BIRD].photo.source)
                                -4: OS.shell_open(book.birds[spread-FIRST_BIRD].photo.terms)
                                _: go(pair[1])
                            break
    return false

func line(x,y,u,v,col:=RULE,w:=1.):
    draw_line(Vector2(x,y),Vector2(u,v),col,w,true)

func label_at(x,y,s,pt,col:=INK,width:=-1,font: Font=serif):
    var align := HORIZONTAL_ALIGNMENT_CENTER if width>0 else HORIZONTAL_ALIGNMENT_LEFT
    if width>0:
        while pt>11 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>width: pt -= 1
    draw_string(font,Vector2(x,y),s,align,width,pt,col)

func small(x,y,s,pt:=15,col:=TEAL,width:=-1):
    label_at(x,y,s,pt,col,width,sans)

# Fit the copy to its allotted space even when a platform substitutes fonts.
func prose(x,y,w,s,pt:=25,limit:=642) -> float:
    var rows := []
    var bottom: float
    while true:
        rows.clear()
        bottom = y
        for paragraph in s.split("\n\n"):
            var row := ""
            for word in paragraph.split(" "):
                var next: String = word if row=="" else row+" "+word
                if serif.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x>w:
                    rows.append([bottom,row])
                    bottom += pt+7
                    row = word
                else: row = next
            rows.append([bottom,row])
            bottom += pt+24
        if rows[-1][0]<=limit or pt<=14: break
        pt -= 1
    for row in rows: label_at(x,row[0],row[1],pt)
    return bottom

func button(rect: Rect2,target: int) -> bool:
    buttons.append([rect,target])
    var over := rect.has_point(pointer)
    if over: draw_rect(rect,Color(0.75,0.49,0.19,.18))
    return over

func _draw():
    buttons.clear()
    draw_rect(Rect2(Vector2.ZERO,size),Color(.025,.07,.076,.71))
    draw_set_transform((size-SIZE*factor())*.5,0.,Vector2.ONE*factor())
    draw_rect(Rect2(25,19,1316,721),Color(0,0,0,.33))
    draw_rect(Rect2(21,10,1318,720),Color("133f39"))
    draw_rect(Rect2(28,16,1304,706),RULE,false,1.4)
    for i in 6:
        draw_rect(Rect2(43-i,28+i*2,1274+2*i,677),Color("c6b388") if i%2 else PAPER)
    draw_rect(Rect2(43,28,1274,677),PAPER)
    for i in 46:
        var shade := Color(.24,.14,.04,.24*pow(1-i/46.,3))
        line(680-i,28,680-i,705,shade)
        line(681+i,28,681+i,705,shade)
    var section: String = ["M A L D O N    ·    E S S E X","I    /    B O A T   E Q U I P M E N T","I I    /    W I L D L I F E"][mini(spread,2)]
    if spread==tender_page(): section = "B O A T S     /     R O W I N G   T E N D E R S"
    elif spread==dinghy_page(): section = "B O A T S     /     S A I L I N G   D I N G H I E S"
    elif spread in [boats_page(),cruiser_page()]: section = "I I    /    B O A T S   O F   T H E   B L A C K W A T E R"
    elif spread==almanac_page(): section = "I I I    /    D A Y L I G H T"
    elif sea_mark()=="solar": section = "S O L A R    /    P A S S A G E   L O G"
    elif spread==today_page(): section = "T O D A Y ’ S    A L M A N A C"
    elif spread==last_page(): section = "V I I I    /    H O W   W E   K N O W"
    elif spread==last_page()-1: section = "V I I    /    W I N D   &   L E E W A Y"
    elif spread==last_page()-3: section = "V I    /    T H U N D E R   &   L I G H T N I N G"
    elif spread==last_page()-2: section = "V I    /    W E A T H E R"
    elif spread>=tides_page(): section = "V    /    T H E   T I D E S"
    elif spread>almanac_page(): section = "I V    /    T H E   N I G H T   W A T C H"
    for side in 2:
        var x := 83+638*side
        if side==0 and not sea_mark().is_empty():
            small(x,68,"EXAMPLE     /     TIME RUNS ON" if example else "S E A    &    S K Y     /     A Q U A R I U S",14,RUST if example else TEAL,362)
        else:
            small(x,68,"A Q U A R I U S     /     S H I P ’ S   L I B R A R Y" if not side else section,14,TEAL,556)
        line(x,83,x+556,83)
        line(x,659,x+556,659)
        if side==1 and spread in [boats_page(),cruiser_page(),dinghy_page(),tender_page()]: small(1274,686,str(2+spread*2),15,RUST,40)
        elif sea_mark().is_empty(): label_at(x,688,str(1+spread*2+side),19,INK,556)
        else: small(45 if side==0 else 1274,686,str(1+spread*2+side),15,RUST,40)
    tabs()
    if example: lessons.draw(self,sea_mark())
    elif spread==today_page(): today.draw(self)
    elif sea_mark()=="solar": solar_page.draw(self)
    elif spread==0: front()
    elif spread==1: equipment()
    elif spread==2: season()
    elif spread==3: calendar()
    elif spread==boats_page(): fleet_plate()
    elif spread==cruiser_page(): cruiser_plate()
    elif spread==dinghy_page(): dinghy_plate()
    elif spread==tender_page(): tender_plate()
    elif spread==almanac_page(): annual.draw(self)
    elif spread==last_page(): tide_pages.sources(self)
    elif spread==last_page()-1: wind_page()
    elif spread==last_page()-2: weather_page.draw(self)
    elif spread==last_page()-3: thunder_page.draw(self)
    elif spread==tides_page(): tide_pages.fortnight(self)
    elif spread==tides_page()+1: tide_pages.live(self)
    elif spread==tides_page()+2: tide_pages.streams(self)
    elif spread>almanac_page(): watch_pages.draw(self,spread==moon_page())
    else: species(book.birds[spread-FIRST_BIRD])
    for nav in [[43,128,"‹   Previous",maxi(0,spread-1)],[180,125,"Contents",0],[316,156,"C   Calendar",3],[1024,146,"E   Close",-1],[1180,137,"Next   ›",spread+1]]:
        if nav[3]>last_page(): continue
        var over := button(Rect2(nav[0],737,nav[1],38),nav[3])
        small(nav[0],763,nav[2],18,GOLD if over else PAPER,nav[1])
    if last_seen.is_empty():
        small(471,763,"Time runs on    ·    Q   Helm    /    X   Cut power",17,GOLD,552)
    else:
        button(Rect2(479,737,213,38),-6)
        small(479,763,"G   Last sighting",18,GOLD,213)
        small(692,763,"Time runs on   ·   Q   Helm   /   X   Stop",15,PAPER,324)

func tabs():
    var mark := sea_mark()
    var chapter := mini(spread,2)
    if spread>=almanac_page(): chapter=3
    if spread==today_page(): chapter=4
    if spread==last_page(): chapter=5
    var targets := [0,1,2,almanac_page(),today_page(),last_page()]
    for i in targets.size():
        var x:=83+(i%3)*186+(638 if i>=3 else 0)
        var rect:=Rect2(x,13,178,32)
        draw_rect(rect,TEAL if chapter==i else Color("e6d6b4"))
        button(rect,targets[i])
        small(x,35,["Contents","Aboard","Landscape","Sea & Sky","A   Today’s Almanac","Sources"][i],16,PAPER if chapter==i else INK,178)
    if spread in [boats_page(),cruiser_page(),dinghy_page(),tender_page()]:
        for i in 4:
            var rect:=Rect2(714+137*i,665,135,31)
            var target:=boats_page()+i
            if spread==target: draw_rect(rect,TEAL)
            button(rect,target)
            small(rect.position.x,686,["Boats at Marconi","Bilge-keel cruiser","Sailing Dinghies","Rowing tenders"][i],15,PAPER if spread==target else TEAL,135)
    if mark.is_empty(): return
    for i in MARKS.size()-1:
        var x:=86+109*i if i<5 else 724+91*(i-5)
        var tab_width:=103 if i<5 else 86
        var active: bool=MARKS[i]==mark
        var rect:=Rect2(x,665,tab_width,31)
        if active: draw_rect(rect,TEAL)
        button(rect,almanac_page()+i)
        small(x,686,book.sea[MARKS[i]].tab,16,PAPER if active else TEAL,tab_width)
    draw_rect(Rect2(457,48,182,31),RUST if example else TEAL)
    button(Rect2(457,48,182,31),-7)
    small(457,69,"P    Back to live" if example else "P    See example",16,PAPER,182)

func front():
    label_at(85,159,"A Little Companion",39,TEAL,550)
    label_at(85,220,"to the Blackwater",57,INK,550)
    landscape()
    small(85,619,"F R O M   T H E   H Y T H E   T O   T H E   S A L T I N G S",14,RUST,550)
    label_at(738,153,"On leaving Maldon",42)
    prose(738,198,517,book.intro,24,398)
    draw_rect(Rect2(155,535,410,42),TEAL)
    button(Rect2(155,535,410,42),boats_page())
    label_at(155,564,"Boats of the Blackwater   ·   Marconi",22,PAPER,410)
    var links := [1,2,almanac_page(),almanac_page()+1,tides_page(),last_page()-2,last_page()-1,last_page()]
    for i in links.size():
        var y := 412+i*31
        line(738,y-21,1254,y-21)
        button(Rect2(730,y-20,534,30),links[i])
        small(743,y+7,["I","II","III","IV","V","VI","VII","VIII"][i],18,RUST)
        label_at(800,y+9,["Aboard   ·   The boathook","Birds   ·   A year on the river","Daylight   ·   A year of sunsets","The night watch   ·   Finding north","The tides   ·   T for the river today","Weather   ·   W outlook   /   L lightning","Wind   ·   I for the breeze aboard","How we know   ·   Sources & methods"][i],24,TEAL,376)
        label_at(1200,y+9,str(links[i]*2+1),24,RUST)

func landscape():
    # A small colour woodcut. Slivers of paper show through the water.
    var rng := RandomNumberGenerator.new()
    rng.seed = 991
    draw_rect(Rect2(92,264,534,303),Color("e8d9b7"))
    draw_circle(Vector2(468,359),57,Color("ce6e46"))
    var pine := Color("43695e")
    for i in 72:
        var x := 98+i*7
        var y := 421-19*sin(i*.08)-rng.randi_range(0,11)
        draw_rect(Rect2(x,y,9,451-y),pine)
        draw_circle(Vector2(x+4,y),6,pine)
    for i in 12:
        var x := 139+21*i
        var y := 401-rng.randi_range(1,22)
        draw_rect(Rect2(x,y,20,431-y),[PAPER,Color("c99c75"),RULE][i%3])
        draw_colored_polygon([Vector2(x-1,y),Vector2(x+10,y-12),Vector2(x+21,y)],INK)
        draw_rect(Rect2(x+6,y+5,4,8),TEAL)
    draw_rect(Rect2(222,349,32,66),RUST)
    draw_rect(Rect2(229,338,18,12),PAPER)
    draw_colored_polygon([Vector2(226,338),Vector2(238,289),Vector2(250,338)],INK)
    for x in [229,242]: draw_rect(Rect2(x,360,5,13),INK)
    draw_rect(Rect2(92,430,534,137),Color("7ca8a1"))
    for i in 110:
        var x := rng.randf_range(93,590)
        var y := rng.randf_range(432,564)
        line(x,y,x+rng.randf_range(4,35),y,GOLD if absf(x-449)<45 else PAPER,rng.randf_range(.5,2.3))
    draw_colored_polygon([Vector2(92,451),Vector2(266,463),Vector2(125,474),Vector2(381,493),Vector2(187,524),Vector2(389,567),Vector2(92,567)],TEAL)
    for i in 90:
        var x := rng.randf_range(93,255)
        line(x,567,x+rng.randf_range(-1,11),rng.randf_range(521,545)+.12*(x-93),INK,2.)
    for i in 16:
        var x := rng.randf_range(320,585)
        var y := 325+sin(i)*24+.2*(x-450)
        var r := rng.randf_range(5,16)
        draw_polyline([Vector2(x-r,y-3),Vector2(x-r*.5,y-4),Vector2(x,y),Vector2(x+r*.5,y-5),Vector2(x+r,y-6)],INK,1.7,true)
    draw_rect(Rect2(86,258,546,315),RULE,false)

func equipment():
    label_at(96,148,book.hook.name,45)
    # Fork, raised nose and collars follow the telescoping prop in salvage.gd.
    line(109,231,606,231,INK,15.)
    line(110,231,550,231,Color("98a9a5"),12.)
    line(110,228,550,228,PAPER,2.)
    line(109,231,219,231,Color("1c3340"),21.)
    for x in range(116,212,5): line(x,222,x,240,TEAL,2.)
    for x in [127,199,215,374,546]: line(x,220,x,242,Color("d67434"),8.)
    draw_polyline([Vector2(586,231),Vector2(569,204),Vector2(538,197)],INK,10.,true)
    small(109,273,"Rubber grip",15)
    small(315,273,"Sliding shaft",15)
    small(519,273,"Crook",15)
    prose(96,334,520,book.hook.passage,23)
    label_at(740,148,"A little extra reach",39)
    prose(740,201,507,book.hook.detail,24,300)
    draw_rect(Rect2(729,325,540,313),Color("e6e6ce"))
    draw_rect(Rect2(735,331,528,301),RULE,false)
    small(755,366,"O N   A Q U A R I U S     /     T H E   T W O   H A T S",15,RUST)
    prose(755,402,476,book.hook.box,21,611)

func months(x,y,s,dx,headers):
    for m in 12:
        if headers: small(x+m*dx,y-9,MONTHS[m],15,INK,dx)
        draw_rect(Rect2(x+m*dx+1,y,dx-2,17),TONES[int(s[m])])

func legend_row(x,y):
    for n in 4:
        draw_rect(Rect2(x+136*n,y-14,15,15),TONES[n])
        small(x+21+136*n,y,book.legend[n],15,INK)

var printed_month := 0

func calendar():
    printed_month = clock.date.month
    var half := ceili(book.birds.size()*.5)
    var step := minf(25.,456./half)
    for side in 2:
        var x := 83+638*side
        label_at(x,129,["A year on the river","From pools to pasture"][side],34)
        for j in half:
            var i := side*half+j
            if i>=book.birds.size(): break
            var row = book.birds[i]
            var y := 171+j*step
            button(Rect2(x-3,y-4,562,step),i+FIRST_BIRD)
            label_at(x,y+14,row.name,18 if serif.get_string_size(row.name,0,-1,20).x>190 else 20)
            if row.has("observations"): draw_circle(Vector2(x+185,y+7),3.5,RUST)
            months(x+194,y,row.months,30,j==0)
        var current := printed_month-1
        draw_rect(Rect2(x+194+current*30,169,30,(half-1 if side==0 else book.birds.size()-half-1)*step+21),RUST,false,1.5)
        if side==0: legend_row(x,640)
        else:
            draw_circle(Vector2(x+4,634),3.5,RUST)
            small(x+16,640,"Field notes aboard Aquarius. Select a bird to read.",16)

func species(row):
    var photo = row.photo
    label_at(83,143,row.name,43,INK,556)
    label_at(83,178,row.scientific,24,RUST,556)
    if studies.size()>1:
        var slot := 375./studies.size()
        var y := 193.
        for form in studies:
            var dim := Vector2((slot-11.)*5./3.,slot-11.)
            var actual: Vector2 = studies[form].get_size()
            actual *= minf(dim.x/actual.x,dim.y/actual.y)
            var rect := Rect2(Vector2(83,y)+(dim-actual)*.5,actual)
            draw_rect(rect.grow(3),RULE,false)
            draw_texture_rect(studies[form],rect,false)
            var words: PackedStringArray = row.forms[form].split(" · ")
            label_at(rect.end.x+18,y+slot*.46,words[0],23,INK,535-dim.x)
            small(rect.end.x+18,y+slot*.46+27,words[1],17,TEAL,535-dim.x)
            y += slot
    elif plate:
        var dim := plate.get_size()
        dim *= minf(540./dim.x,356./dim.y)
        var rect := Rect2(Vector2(361,379)-dim*.5,dim)
        draw_rect(rect.grow(5),RULE,false)
        draw_texture_rect(plate,rect,false)
    if studying:
        study_minute = clock.utc/60
        var hint := "Aboard Aquarius   ·   In-game plumage studies"
        if trial and trial.view.wildlife and trial.view.wildlife.flights.has(row.id):
            hint = trial.view.wildlife.flights[row.id].flight.watch(trial.water)
        elif row.id=="kingfisher" and trial and trial.view.wildlife:
            var wildlife = trial.view.wildlife
            for bird in wildlife.fishers:
                if bird.beat=="Hythe": hint = bird.hint(wildlife.reach)
        elif row.id in ["harrier","peregrine"]:
            hint = preload("res://birds/raptor.gd").watch(row.id,clock.sun.altitude)
        small(83,593,hint,16,INK,556)
        button(Rect2(122,605,478,41),-5)
        small(83,630,"‹   B   Photograph & species account",17,TEAL,556)
        label_at(735,142,"What to watch for",38)
        var lines := PackedStringArray()
        for action in row.observations:
            lines.append(action+"  —  "+row.observations[action])
        prose(735,190,525,"\n\n".join(lines),22,633)
        return
    small(83,593,photo.author+"   ·   "+photo.license,15,INK,556)
    var width := 278 if row.has("observations") else 556
    if width==278:
        button(Rect2(83,605,278,41),-5)
        small(83,630,"B   Field notes   ›",17,RUST,278)
    button(Rect2(639-width,605,width,41),-2)
    small(639-width,630,"Photograph & licence   ›" if not credits else "Return to account   ›",17,TEAL,width)
    if credits:
        label_at(737,147,"Photographic plate",39)
        var bottom := prose(737,202,514,photo.title,22)
        prose(737,bottom+15,515,book.photo_note+"\n\n"+book.changes,22,477)
        for i in 2:
            button(Rect2(737,492+i*60,505,50),-3-i)
            small(745,524+i*60,["Open source on Wikimedia Commons","Open licence   ·   "+photo.license][i],18)
        return
    small(735,130,row.where.to_upper(),17,RUST)
    prose(735,179,526,row.passage,24,421)
    line(735,443,1258,443)
    small(735,473,"T H R O U G H   T H E   G L A S S",15,RUST)
    prose(735,506,525,row.plumage,21,579)
    months(735,624,row.months,43,true)

func season():
    label_at(95,148,"On either side of the wall",39)
    prose(95,202,524,book.watch+"\n\n"+book.season,24,582)
    button(Rect2(95,596,508,46),3)
    small(98,626,"Turn to the seasonal calendar   ›",19,RUST)
    label_at(738,148,"Three bills at low tide",39)
    var shades := [Color("ac8f69"),INK,Color("e9e0ca")]
    for i in 3:
        var entry = book.bills[i]
        var index := 0
        for j in book.birds.size():
            if book.birds[j].id==entry[0]: index = j
        var y := 225+i*148
        button(Rect2(732,y-56,537,131),FIRST_BIRD+index)
        var feather: Color = shades[i]
        var bill: Color = Color("d76131") if i==1 else INK
        # Three profile studies. Trace the centre and taper the mandibles.
        draw_colored_polygon([Vector2(758,y+51),Vector2(780,y-16),Vector2(830,y+4),Vector2(818,y+51)],feather)
        draw_circle(Vector2(806,y-6),34,feather)
        if i==2:
            draw_arc(Vector2(806,y-6),23,PI*1.01,TAU,32,INK,22.,true)
        for n in 10:
            var px := 768+n*4
            line(px,y+47,px+7,y+28+sin(n)*7,Color(.22,.16,.03,.32),1.6)
        draw_circle(Vector2(816,y-10),5,GOLD if i==1 else PAPER)
        draw_circle(Vector2(816,y-10),4,INK)
        draw_circle(Vector2(817,y-11),1,PAPER)
        var origin := Vector2(833,y-2)
        var last := origin
        for n in range(1,41):
            var t := n/40.
            var tip := origin+Vector2(t*[154,107,141][i],t*t*t*[42,2,-32][i]+t*6)
            line(last.x,last.y,tip.x,tip.y,bill,lerpf(13.,6. if i==1 else 2.,sqrt(t)))
            last = tip
        label_at(1012,y-6,book.birds[index].name,27,TEAL)
        prose(1012,y+24,246,entry[1],19)
        line(738,y+76,1253,y+76)
    small(738,635,"Profiles drawn to compare shape. Select a study to read on.",16)

# Same bow-up convention as the optional repeater. Pointers mark the
# quarter the breeze comes from. The hull remains at twelve o'clock.
func wind_page():
    for i in 4:
        var item: Array = book.wind[i]
        var y := 132+i*136
        label_at(85,y,item[0],36 if i==0 else 26,INK if i==0 else TEAL,544)
        prose(89,y+30,537,item[1],21,y+107)
    label_at(720,132,"Which way is she going?",37,INK,560)
    if not trial: return
    var b=trial.craft
    var w=trial.water
    var site: Vector2 = w.Wind.SkyTime.lat_lon(b.position) if w.regional else w.Wind.SkyTime.MALDON
    var hub := Vector2(989,322)
    var heading: Vector2 = b.bow()
    draw_circle(hub,128,Color("eae2ca"))
    for radius in [89,119,128]:
        draw_arc(hub,radius,0,TAU,112,TEAL,1.,true)
    for j in 72:
        var ray := Vector2.from_angle(j*TAU/72.)
        draw_line(hub+ray*119.,hub+ray*(101. if j%9==0 else 111. if j%3==0 else 116.),TEAL,1.2,true)
    small(910,182,"B O W",15,INK,158)
    small(727,327,"PORT",15,RUST,116)
    small(1123,327,"STARBOARD",15,TEAL,129)
    var hull := PackedVector2Array()
    for p in [Vector2(0,-58),Vector2(15,-28),Vector2(19,1),Vector2(17,49),Vector2(-17,49),Vector2(-19,1),Vector2(-15,-28)]:
        hull.append(hub+p)
    draw_colored_polygon(hull,TEAL)
    draw_rect(Rect2(hub-Vector2(13,24),Vector2(26,42)),PAPER)
    for j in 4: line(979,308+j*7,999,308+j*7,TEAL,3.)
    for i in 2:
        var air: Vector2 = b.air if i==0 else b.apparent
        var ink := RUST if i==0 else TEAL
        var left := 732+i*275
        small(left,486,["LOCAL   /   FROM","ABOARD   /   FROM"][i],16,ink,255)
        label_at(left,518,w.Wind.reading(air,site),25,ink,255)
        if air.length()<.05: continue
        var d := Vector2.UP.rotated(heading.angle_to(-air))
        var tail := hub+d*(130. if i==0 else 93.)
        draw_colored_polygon(PackedVector2Array([tail+d.orthogonal()*10.,tail-d.orthogonal()*10.,tail-d*31.]),ink)
    line(741,540,1254,540)
    var cog := "%03d°T"%w.Wind.bearing(b.velocity,site) if b.velocity.length()>.05 else "—"
    var slip = b.leeway()
    var lee := "—" if slip==null else "%.1f°"%absf(slip)+(" port" if slip<-.05 else " starboard" if slip>.05 else "")
    small(728,573,"Heading %03d°T    ·    Track %s    ·    Leeway %s"%[w.Wind.bearing(heading,site),cog,lee],18,INK,536)
    prose(737,610,518,"The pointers show where the air comes from. Close the book and press I for the same view at the wheel.",20,643)

# Small identification studies. Left pair seen from above, cruiser from ahead.
func fleet_plate():
    for side in 2:
        var x := 94+638*side
        for i in 3:
            var part = book.boats[side*3+i]
            var y: int = [134,425,568][i]
            if i>0: line(x,y-31,x+525,y-31)
            label_at(x,y,part[0],40 if i==0 else 28,TEAL)
            prose(x,y+29,525,part[1],21,[228,528,637][i])
    var blue := Color("244466")
    var cream := Color("fffcf0")
    var sea := Color("afc7bb")
    # Dinghy with cockpit, centreboard case and tiller.
    draw_colored_polygon(PackedVector2Array([Vector2(215,235),Vector2(242,271),Vector2(251,317),Vector2(241,350),Vector2(189,350),Vector2(179,317),Vector2(188,271)]),TEAL)
    draw_rect(Rect2(193,284,44,54),sea)
    draw_rect(Rect2(212,284,6,35),PAPER)
    draw_circle(Vector2(215,270),4,RUST)
    line(215,328,215,359,INK,3)
    # Catamaran, cross beams and trampoline.
    draw_rect(Rect2(436,283,77,56),blue)
    for x in [431,508]:
        draw_colored_polygon(PackedVector2Array([Vector2(x+5,231),Vector2(x+12,274),Vector2(x+11,351),Vector2(x,351),Vector2(x-2,277)]),RUST)
    for y in [281,340]: line(427,y,522,y,INK,4)
    draw_circle(Vector2(474,281),4,GOLD)
    small(109,380,"DINGHY",14,TEAL,212)
    small(369,380,"CATAMARAN",14,TEAL,212)
    # Twin keels and the waterline band on the photographed blue cruiser.
    for side in [-1,1]:
        var foot: int = 995+side*84
        draw_colored_polygon(PackedVector2Array([Vector2(foot,311),Vector2(foot+side*22,354),Vector2(foot+side*38,354),Vector2(foot+side*24,302)]),RUST)
        line(foot+side*10,356,foot+side*52,356,INK,4)
        line(995,219,995+side*144,271,RULE,1.5)
    line(995,216,995,272,INK,4)
    draw_rect(Rect2(922,248,146,26),sea)
    for x in [932,1001]: draw_rect(Rect2(x,253,57,12),blue)
    draw_colored_polygon(PackedVector2Array([Vector2(846,269),Vector2(1144,269),Vector2(1113,312),Vector2(1054,329),Vector2(936,329),Vector2(877,312)]),RUST)
    draw_colored_polygon(PackedVector2Array([Vector2(846,273),Vector2(1144,273),Vector2(1124,299),Vector2(866,299)]),blue)
    line(865,300,1125,300,cream,4)
    small(763,380,"BILGE KEELS    /    BOW VIEW",14,TEAL,464)

func cruiser_plate():
    var copy: Array=book.bilge_cruiser
    label_at(92,136,copy[0][0],39,TEAL,534)
    prose(98,174,518,copy[0][1],22,209)
    draw_texture_rect(studies.hull,Rect2(95,225,530,278),false)
    small(95,526,"C1    /    THE MARCONI BOAT    ·    7.6 m",15,RUST,530)
    draw_texture_rect(studies.feet,Rect2(94,535,145,118),false)
    label_at(252,561,copy[4][0],25,TEAL)
    prose(252,588,370,copy[4][1],20,641)
    draw_texture_rect(studies.rig,Rect2(723,105,203,278),false)
    label_at(936,138,copy[1][0],27,TEAL,324)
    prose(941,173,315,copy[1][1],21,364)
    for i in 2:
        var y:=411+143*i
        line(734,y-29,1254,y-29)
        label_at(734,y,copy[i+2][0],26,TEAL)
        prose(734,y+27,521,copy[i+2][1],21,y+101)

func dinghy_plate():
    for side in 2:
        var x:=88+638*side
        var copy: Array=book.dinghies[side]
        var key: String=["laser","dart"][side]
        label_at(x,134,copy[0],39,TEAL,545)
        small(x,161,copy[1],15,RUST,545)
        draw_texture_rect(studies[key],Rect2(x,174,225,338),false)
        prose(x+237,202,303,copy[2],22,319)
        draw_texture_rect(studies[key+"_yard"],Rect2(x+247,321,270,178),false)
        line(x,506,x+545,506)
        label_at(x+6,540,copy[3],27,TEAL)
        prose(x+6,569,532,copy[4],21,641)

func tender_plate():
    var copy: Array=book.tender
    for side in 2:
        var x:=93+638*side
        var j:=side*2
        label_at(x,135,copy[j][0],38,TEAL,532)
        prose(x,174,532,copy[j][1],21,254)
        if side==0:
            draw_texture_rect(studies.tender,Rect2(x+39,251,454,265),false)
        else:
            draw_texture_rect(studies.thwarts,Rect2(x+28,263,476,246),false)
        line(x,510,x+532,510)
        label_at(x,543,copy[j+1][0],27,TEAL)
        prose(x,571,531,copy[j+1][1],21,644)
