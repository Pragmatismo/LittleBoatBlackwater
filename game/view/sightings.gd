## One print, rendered once for both the folded sheet and its reading view.
extends Node2D

const PAGE = Vector2i(1200,830)
const ORIGIN = Vector2(1230,1080)
const STEP = 4
const INK = Color("243e46")
const RED = Color("ac3c35")
const PAPER = Color("f8efd3")
const SEA = Color("a5c7c6")
const TWO = preload("res://hat_run.gd")
var typeface := ThemeDB.fallback_font
var coast: ImageTexture

func chart_point(p: Vector2) -> Vector2:
    return Vector2(38,113)+(p-ORIGIN)/STEP

func setup(region):
    # Same samples as the plotter, simplified into ink washes. Keep this
    # chart static so neither tide nor boat position gives the search away.
    var im := Image.create(1124,550,false,Image.FORMAT_RGB8)
    var first := Vector2i((ORIGIN-region.START)/STEP)
    var inks := [Color("83b3bd"),SEA,Color("c4c6a2"),Color("e7d9b1"),Color("f0e6c4")]
    var heights: PackedFloat32Array = region.heights
    for y in 550:
        var row: int = (first.y+y)*region.COLS+first.x
        for x in 1124:
            var h := heights[row+x]
            var tone := 0 if h< -1.28 else (1 if h<-.48 else (2 if h<.78 else (3 if h<2.21 else 4)))
            im.set_pixel(x,y,inks[tone])
    coast = ImageTexture.create_from_image(im)
    queue_redraw()

func words(x: float,y: float,s: String,sz:=22,ink:=INK):
    draw_string(typeface,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,ink)

func hat(at: Vector2,tint: Color,band: Color):
    draw_set_transform(at,-.14,Vector2.ONE)
    draw_circle(Vector2(0,-7),16,tint)
    draw_rect(Rect2(-16,-9,32,11),tint)
    draw_rect(Rect2(-16,-6,32,6),band)
    draw_line(Vector2(-28,3),Vector2(28,3),tint,7.,true)
    draw_circle(Vector2(12,-7),5,band)
    draw_set_transform(Vector2.ZERO)

func _draw():
    if not coast: return
    draw_rect(Rect2(Vector2.ZERO,PAGE),PAPER)
    draw_rect(Rect2(15,15,1170,800),Color("8b9376"),false,2.)
    words(42,66,"Two hats adrift",41)
    words(43,96,"BLACKWATER     /     MALDON TO NORTHEY",18)
    hat(Vector2(764,74),Color("dc3d60"),Color("ffce7d"))
    words(805,79,"1   Dot’s",23)
    hat(Vector2(974,74),Color("efa616"),Color("38546e"))
    words(1015,79,"2   Jean’s",23)
    draw_texture(coast,Vector2(38,113))
    draw_rect(Rect2(38,113,1124,550),INK,false,2.)
    for j in 12:
        draw_line(Vector2(38+j*100,114),Vector2(38+j*100,662),Color("35565b22"))
    for j in 6:
        draw_line(Vector2(39,114+j*100),Vector2(1160,114+j*100),Color("35565b22"))
    words(85,293,"MALDON",23)
    words(92,325,"Hythe Quay",16)
    words(365,272,"Heybridge Basin",20)
    words(223,520,"Promenade Park",18)
    words(649,509,"NORTHEY",22)
    words(660,536,"ISLAND",18)
    words(819,189,"Osea Leisure Park",17)
    words(936,592,"River Blackwater",16)
    words(1090,158,"N",21)
    draw_colored_polygon(PackedVector2Array([Vector2(1098,166),Vector2(1085,211),Vector2(1098,201),Vector2(1111,211)]),INK)
    draw_line(Vector2(81,624),Vector2(206,624),INK,4.)
    for x in [81,206]: draw_line(Vector2(x,617),Vector2(x,631),INK,3.)
    words(117,610,"500 m",17)
    for i in 2:
        var centre := chart_point(TWO.SIGHTINGS[i])
        var points := PackedVector2Array()
        for j in 86:
            var a := j*.08+i
            var r := 42.+1.7*sin(3.*a)+cos(7.*a)+j*.04
            points.append(centre+Vector2(cos(a),.88*sin(a))*r)
        draw_polyline(points,RED,4.,true)
        var tag := centre+Vector2(49,-46)
        draw_circle(tag,18,RED)
        words(tag.x-7,tag.y+8,str(i+1),22,PAPER)
    # Soft fold either side of the central crease.
    for i in 10:
        draw_line(Vector2(598-i,17),Vector2(598-i,812),Color(0.22,0.15,0.08,.09-i*.009))
    draw_line(Vector2(600,17),Vector2(600,812),Color("ffffff83"),2.)
    words(44,706,"Dear Aquarius, one gust took both our hats on the way to the wedding.",24)
    words(44,742,"The barge crew circled where they last saw them. Could you fish them out?",24)
    words(44,790,"Please mind the flowers!",22,RED)
    words(378,790,"© OpenStreetMap contributors   •   EA LiDAR",15,INK)
    words(925,790,"Love, Dot & Jean",23,RED)
