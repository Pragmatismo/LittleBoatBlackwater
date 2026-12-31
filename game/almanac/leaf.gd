## A single printed leaf. Repaint only when the printed date or replay changes.
extends Node2D
const A = preload("res://almanac/sky.gd")
const SIZE := Vector2i(660,840)
const INK := Color("183f46")
const RED := Color("a83f2a")
const GOLD := Color("b4884c")
const PAPER := Color("fff3d7")
const FACTS := [
    "A flood tide brings water in. An ebb carries it out.",
    "The depth beneath the keel is less than the depth of water.",
    "A knot is one nautical mile an hour.",
    "A nautical mile measures 1,852 metres.",
    "A north-east wind comes from the north-east.",
    "Slack water and high water need not coincide.",
    "A spring tide can come in any season.",
    "The two outer stars of the Plough’s bowl point towards Polaris.",
    "A boat’s heading can differ from her track over the ground.",
    "A fathom measures six feet.",
    "Facing the bow, starboard is on your right.",
    "Draught is measured down from the waterline.",
    "The Moon can be above the horizon in broad daylight.",
    "The shortest day need not have the earliest sunset."
]
var serif := SystemFont.new()
var clock
var printed := -1
var anchor := -1

func _ready():
    serif.font_names = PackedStringArray(["Georgia","Liberation Serif","DejaVu Serif"])

func write_line(y: int, value: String, pt: int, ink:=INK, x:=0, width:=660, plain:=false):
    var face: Font = ThemeDB.fallback_font if plain else serif
    while pt>13 and face.get_string_size(value,0,-1,pt).x>width-6: pt -= 1
    draw_string(face,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_CENTER,width,pt,ink)

func rule(y: float):
    draw_line(Vector2(37,y),Vector2(623,y),GOLD,1.8)

func disc(p: Vector2,age: float):
    draw_circle(p,81,GOLD,true,-1.,true)
    draw_circle(p,78,INK,true,-1.,true)
    var k := cos(TAU*age)
    for j in range(-75,76):
        var r := sqrt(76.*76.-j*j)
        var a := r*k if age<.5 else -r
        var b := r if age<.5 else -r*k
        draw_line(p+Vector2(a,j),p+Vector2(b,j),PAPER,1.3)
    for x in [-109,109]:
        draw_line(p+Vector2(x,-9),p+Vector2(x,9),GOLD,2.)
        draw_line(p+Vector2(x-7,0),p+Vector2(x+7,0),GOLD,2.)

func _draw():
    if clock==null: return
    var d: Dictionary = clock.date
    var age := A.moon(A.from_wall(d.midnight+43200))
    draw_rect(Rect2(Vector2.ZERO,SIZE),PAPER)
    draw_rect(Rect2(12,12,636,816),GOLD,false,2.)
    draw_rect(Rect2(19,19,622,802),GOLD,false,1.)
    draw_rect(Rect2(20,20,620,70),INK)
    write_line(66,"T H E    B L A C K W A T E R     •     "+str(d.year),23,PAPER,0,660,true)
    write_line(148,A.WEEK[d.weekday],57)
    rule(170)
    draw_line(Vector2(327,186),Vector2(327,425),GOLD,1.6)
    write_line(344,str(d.day),206,RED,30,290)
    write_line(410,A.MONTHS[d.month-1],51,INK,30,290)
    disc(Vector2(483,281),age)
    write_line(395,A.PHASES[roundi(age*8)%8],31,INK,335,294)
    rule(444)
    write_line(484,"H A R W I C H    /    G A U G E" if clock.replay_start else "O S E A    /    T I D E    E S T I M A T E",22,RED,0,660,true)
    var turns: Array = clock.turns(d.midnight)
    if turns.is_empty(): write_line(568,"No further readings",34)
    var change := A.offset(d.midnight)!=A.offset(d.midnight+43200)
    for i in turns.size():
        var t = turns[i]
        var local := A.turn_time(t.utc)
        var w := 584./turns.size()
        var x := 38.+i*w
        write_line(529,"HIGH" if t.high else "LOW",21,INK,x,w,true)
        write_line(579,"%02d:%02d"%[local.hour,local.minute],43,INK,x,w)
        if change: write_line(600,local.zone,16,INK,x,w,true)
        if i: draw_line(Vector2(x,507),Vector2(x,587),GOLD,1.3)
    var zone: String = d.zone
    if change: zone = "UK local time"
    var mode := "Gauge replay   ·   15 min samples" if clock.replay_start else "Tide + weather   ·   Game only"
    write_line(624,"%s   ·   %s"%[mode,zone],22,RED,29,602,true)
    rule(649)
    write_line(695,"F R O M    T H E    L O G",20,GOLD,0,660,true)
    var fact: String = FACTS[posmod(int(d.midnight/A.DAY),FACTS.size())]
    var split := fact.find(" ",int(fact.length()*.43))
    if fact.length()<38:
        write_line(761,fact,34,INK,40,580)
    else:
        write_line(745,fact.left(split),32,INK,40,580)
        write_line(786,fact.substr(split+1),32,INK,40,580)
