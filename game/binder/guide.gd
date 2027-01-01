extends "res://binder/sheets.gd"

const BOOK := Vector2(.253,.304)
const CENTRE := Vector2(.045,-2.029)
const TABS := ["IX","H","M","E","W","T1","T2","T3","T4","GA"]
var refresh := 0.

static func floor_height(a1:bool) -> float:
    return (-.109 if a1 else -.255)+.023

static func fit(b):
    var p := Vector3(CENTRE.x,floor_height(b.a1),CENTRE.y)
    var up := Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP)
    var cloth := "164051"
    for y in [.005,.059]:
        b.slab(p+Vector3.UP*y,Vector3(BOOK.x,.009,BOOK.y),cloth,.006)
    b.slab(p+Vector3.UP*.032,Vector3(.242,.046,.292),"ebdfbf",.004)
    b.slab(p+Vector3(-.119,.032,0),Vector3(.021,.063,.301),cloth,.005)
    for i in 3:
        b.slab(p+Vector3(.12,.021+i*.011,-.095+.07*i),Vector3(.024,.003,.051),["e3a23c","5ca998","cb6249"][i])
        b.tube(p+Vector3(-.104,.064,.093*(i-1)),p+Vector3(-.095,.064,.093*(i-1)),.004,b.CHROME)
    b.slab(p+Vector3(.008,.064,-.029),Vector3(.19,.002,.094),"f1e3b8",.004)
    b.slab(p+Vector3(.008,.065,.032),Vector3(.19,.002,.009),b.AMBER)
    b.legend(p+Vector3(.008,.067,-.048),"GUIDE TO",.010,cloth,up)
    b.legend(p+Vector3(.008,.067,-.013),"AQUARIUS",.019,cloth,up)
    b.legend(p+Vector3(.008,.066,.092),"A1    /    ENGINEERING",.008,"efe4c9",up)

func in_view(crew) -> bool:
    if crew.mode!=crew.WALK or crew.topside or crew.binoculars or crew.climb_time>0.: return false
    if not crew.opened.get("Electronics",false): return false
    var eye:Vector3=crew.eye()
    var ray:Vector3=-crew.look().z
    if ray.y>=-.05 or ray.z>=-.05: return false
    var y := floor_height(trial.craft.a1!=null)+.065
    var t := (y-eye.y)/ray.y
    if t<0. or t>2.15: return false
    var lip := eye+ray*((-1.81-eye.z)/ray.z)
    if lip.y>.54 or absf(lip.x-.045)>.33: return false
    var hit := eye+ray*t
    return Rect2(CENTRE-BOOK*.5,BOOK).grow(.028).has_point(Vector2(hit.x,hit.z))

func open():
    current=trial.craft.profile
    pointer=Vector2(-1,-1)
    show()
    queue_redraw()

func _process(dt):
    if visible and spread in [3,9]:
        refresh-=dt
        if refresh<=0.:
            refresh=.25
            queue_redraw()

func go(index:int):
    spread=clampi(index,0,INDEX.size()-1)
    targets.clear()
    queue_redraw()

func compare():
    if spread in [5,6,8]:
        comparison=(comparison+1)%4
        queue_redraw()

func factor() -> float:
    return minf(size.x/SIZE.x,size.y/SIZE.y)

func handle(e) -> bool:
    if e is InputEventKey and e.pressed and not e.echo:
        match e.keycode:
            KEY_ESCAPE,KEY_E,KEY_Q: return true
            KEY_LEFT,KEY_PAGEUP: go(spread-1)
            KEY_RIGHT,KEY_PAGEDOWN: go(spread+1)
            KEY_HOME: go(0)
            KEY_END: go(INDEX.size()-1)
            KEY_C: compare()
            KEY_T: go(5)
            KEY_X: trial.craft.lever=0.
    if e is InputEventMouse:
        pointer=(e.position-size*.5)/factor()+SIZE*.5
        queue_redraw()
        if e is InputEventMouseButton and e.pressed:
            match e.button_index:
                MOUSE_BUTTON_WHEEL_UP: go(spread-1)
                MOUSE_BUTTON_WHEEL_DOWN: go(spread+1)
                MOUSE_BUTTON_LEFT:
                    for item in targets:
                        if item[0].has_point(pointer):
                            if item[1]==-1: compare()
                            else: go(item[1])
                            break
    return false

func _draw():
    targets.clear()
    draw_rect(Rect2(Vector2.ZERO,size),Color("09161ee3"))
    draw_set_transform((size-SIZE*factor())*.5,0.,Vector2.ONE*factor())
    box(28,18,1294,718,BLUE)
    box(37,26,1274,701,Color("285262"))
    for i in TABS.size():
        var y := 45+67*i
        var over := link(Rect2(1300,y,51,62),i)
        box(1300,y,51,62,BRASS if i==spread else ICE if over else LIGHT)
        mono(1314,y+37,TABS[i],16,BLUE,35)
    for side in 2:
        var x := 49+647*side
        for i in 4: box(x+6-i*2,47-i*2,606,677,Color("c9c7b3") if i%2 else CREAM)
        box(x,37,611,682,CREAM)
        mono(x+8,704,"%02d"%(spread*2+side+1),14,RED)
    for y in [118,261,504,645]:
        for x in [636,722]:
            draw_circle(Vector2(x,y),10.,RULE)
            draw_circle(Vector2(x,y),7.,INK)
        rule(636,y+3,722,y+3,INK,10.)
        rule(636,y,722,y,Color("81918b"),9.)
        rule(636,y-2,722,y-2,Color("e4e4d8"),3.)
        rule(679,y-4,679,y+4,INK,1.5)
    var pair:Array=file()[spread]
    match pair[0]:
        "turns": turns()
        "stopping": stopping()
        "ledger": ledger()
        _:
            sheet(L,pair[0])
            sheet(R,pair[1])
    mono(53,761,"← →   Turn     Home   Index     T   Trials     E   Put away     Q   Helm     X   Cut power",16,CREAM,907)
    mono(999,761,"FITTED   /   "+NAMES[current].to_upper(),16,BRASS,321)
