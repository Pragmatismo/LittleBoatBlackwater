## A live trim panel. Leave WASD, the camera and cut power available.
extends Control

var sound
var row := 0
var changed := false
var previous := []

func _ready():
    mouse_filter=MOUSE_FILTER_IGNORE
    hide()

func handle(e: InputEventKey) -> bool:
    if e.keycode==KEY_F4 and not e.echo:
        if visible: close()
        else:
            previous=sound.levels.duplicate()
            show()
        return true
    if not visible: return false
    if e.keycode==KEY_L and not e.echo:
        sound.flashes=posmod(sound.flashes+1,3)
        changed=true
        queue_redraw()
        return true
    var levels: Array=sound.levels
    match e.keycode:
        KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER: close()
        KEY_UP: row=posmod(row-1,levels.size())
        KEY_DOWN: row=posmod(row+1,levels.size())
        KEY_LEFT,KEY_RIGHT,KEY_HOME,KEY_END,KEY_BACKSPACE:
            match e.keycode:
                KEY_HOME: levels[row]=0
                KEY_END: levels[row]=100
                KEY_BACKSPACE: levels[row]=previous[row]
                _: levels[row]=clampi(levels[row]+(5 if e.keycode==KEY_RIGHT else -5),0,100)
            sound.apply_master()
            changed=true
        _: return false
    queue_redraw()
    return true

func close():
    if changed: sound.save_levels()
    changed=false
    hide()

func _draw():
    var font := ThemeDB.fallback_font
    var base := Vector2(size.x-384.,(size.y-407.)*.5).round()
    var style := StyleBoxFlat.new()
    style.set_corner_radius_all(12)
    style.bg_color=Color("0a242ef5")
    var mint := Color("83dcc9")
    var ink := Color("f8f4df")
    draw_style_box(style,Rect2(base,Vector2(366,407)))
    draw_string(font,base+Vector2(22,32),"Sound levels",HORIZONTAL_ALIGNMENT_LEFT,-1,20,ink)
    draw_string(font,base+Vector2(249,31),"F4   Close",HORIZONTAL_ALIGNMENT_LEFT,-1,16,mint)
    for i in sound.GROUPS.size():
        var p := base+Vector2(22,66+i*35)
        var level: int=sound.levels[i]
        if row==i: draw_rect(Rect2(p-Vector2(10,22),Vector2(342,33)),Color("26545a"))
        draw_string(font,p,sound.GROUPS[i],HORIZONTAL_ALIGNMENT_LEFT,-1,16,ink)
        var a := p+Vector2(83,-9)
        draw_rect(Rect2(a,Vector2(180,5)),Color("426569"))
        draw_rect(Rect2(a,Vector2(1.8*level,5)),mint)
        draw_circle(a+Vector2(1.8*level,2.5),5.,ink if row==i else mint)
        draw_string(font,p+Vector2(267,0),"%d%%"%level,HORIZONTAL_ALIGNMENT_RIGHT,53,15,ink)
    draw_string(font,base+Vector2(22,319),"L    Lightning    ·    "+["Off","Soft glow","Full"][sound.flashes],HORIZONTAL_ALIGNMENT_LEFT,-1,17,mint)
    draw_string(font,base+Vector2(22,355),"↑ ↓   Select      ← →   Adjust      Home   Mute",HORIZONTAL_ALIGNMENT_LEFT,-1,14,mint)
    draw_string(font,base+Vector2(22,384),"Backspace   Undo row     ·     WASD still works",HORIZONTAL_ALIGNMENT_LEFT,-1,14,ink)
