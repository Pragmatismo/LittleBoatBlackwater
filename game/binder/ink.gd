## Loose-leaf drawing tools. Dimensions are paper coordinates at 1360 × 780.
extends Control

const SIZE := Vector2(1360,780)
const BLUE := Color("153c51")
const INK := Color("142f3b")
const SEA := Color("10695f")
const LIGHT := Color("b9d3d1")
const RULE := Color("bac3b9")
const CREAM := Color("fff9e9")
const RED := Color("a34225")
const BRASS := Color("ffbb58")
const ICE := Color("9ae3d5")
const SWATCH := [Color("ffc463"),Color("8bf2d1"),Color("ff9281")]
const W := 528.
var normal := ThemeDB.fallback_font
var typescript := SystemFont.new()
var pencil := SystemFont.new()
var errors: Array[String]=[]
var spread := 0

func _ready():
    typescript.font_names=PackedStringArray(["Liberation Mono","Courier New","DejaVu Sans Mono"])
    pencil.font_names=PackedStringArray(["Georgia","Liberation Serif","DejaVu Serif"])
    pencil.font_italic=true
    mouse_filter=MOUSE_FILTER_IGNORE
    hide()

func box(x,y,w,h,c):
    draw_rect(Rect2(x,y,w,h),c)

func rule(x,y,u,v,c:=RULE,weight:=1.):
    draw_line(Vector2(x,y),Vector2(u,v),c,weight,true)

func text(x,y,s:String,pt:=18,c:=INK,width:=W,face:Font=normal):
    var n := pt
    while n>13 and face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>width: n-=1
    if face.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>width:
        errors.append("Sheet %d overflow %s"%[spread,s])
    draw_string(face,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)

func mono(x,y,s,pt:=16,c:=SEA,width:=W):
    text(x,y,s,pt,c,width,typescript)

func para(x,y,s:String,width:=W,pt:=19,c:=INK,bottom:=650.,font:Font=normal):
    var lines := PackedStringArray()
    var n := pt
    while n>=15:
        lines.clear()
        var line := ""
        for word in s.split(" "):
            var plus := word if line=="" else line+" "+word
            if font.get_string_size(plus,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x>width:
                lines.append(line)
                line=word
            else: line=plus
        lines.append(line)
        if y+(lines.size()-1)*(n+6)<=bottom: break
        n-=1
    if n<15: errors.append("Sheet %d paragraph overflow"%spread)
    for j in lines.size(): text(x,y+j*(n+6),lines[j],n,c,width,font)

func note(x,s):
    box(x,551,W,112,Color("f8eacd"))
    box(x,551,4,112,RED)
    mono(x+16,574,"IN THE MARGIN   /   pencil",14,RED)
    para(x+16,599,s,W-32.,19,RED,648.,pencil)

func table(x,y,rows,step:=33):
    for i in rows.size():
        var baseline: float=y+i*step
        if i%2==0: box(x,baseline-21,W,step,Color("e7ece2"))
        text(x+9,baseline,rows[i][0],17,INK,238.)
        mono(x+259,baseline,rows[i][1],17,SEA,W-265.)

func paper(x,title,id):
    mono(x,76,"AQUARIUS   /   CONVERSION FILE",15)
    mono(x+411,76,id,15,RED,117.)
    rule(x,88,x+W,88,SEA,2.)
    text(x,131,title,33,INK)
    rule(x,681,x+W,681)
    mono(x,705,"A1    •    PRIVATE WORKING COPY",14)
    mono(x+358,705,"MALDON   /   ESSEX",14,RED,170.)

func grid(x,y,h,c:=BLUE):
    box(x,y,W,h,c)
    for i in range(8,int(W),16): rule(x+i,y,x+i,y+h,Color("ffffff12"))
    for j in range(8,int(h),16): rule(x,y+j,x+W,y+j,Color("ffffff12"))

func path(points:Array,c:=ICE,thick:=2.):
    draw_polyline(PackedVector2Array(points),c,thick,true)
