## Fixed explanatory plates. These never set the clock, change a preset or
## read the last storm. Coordinates are in the reader's two-page space.
extends RefCounted
const NIGHT := Color("193744")
const GREEN := Color("89d8bc")
const GOLD := Color("f7c97d")
const MILK := Color("fcf5dc")
const BLUE := Color("82adc2")

func arrow(r,a: Vector2,b: Vector2,col: Color):
    var d:=a.direction_to(b)
    var f:=d.orthogonal()*6.
    r.draw_line(a,b-d*9.,col,2.5,true)
    r.draw_colored_polygon(PackedVector2Array([b,b-d*15.+f,b-d*15.-f]),col)

func draw(r,mark: String):
    var page: Dictionary=r.book.sea[mark]
    r.label_at(83,147,page.title,39,r.INK,552)
    r.prose(94,209,526,page.passages[0],25,339)
    r.line(92,384,625,384)
    r.draw_circle(Vector2(360,384),7.,r.PAPER)
    r.draw_circle(Vector2(360,384),4.,r.RUST)
    r.prose(94,439,526,page.passages[1],24,609)
    r.small(725,123,"P L A T E    /    "+page.tab.to_upper()+"     ·     I L L U S T R A T I O N",16,r.RUST,542)
    r.draw_rect(Rect2(725,151,542,294),NIGHT)
    match page.plate:
        "surge","range","flow": courses(r,page.plate)
        "wind":
            var o:=Vector2(870,364)
            var side:=Vector2(1110,364)
            var tip:=Vector2(1110,230)
            arrow(r,o,side,GREEN)
            arrow(r,side,tip,BLUE)
            arrow(r,o,tip,GOLD)
            r.small(873,393,"Air over land",18,GREEN,225)
            r.small(1120,295,"Reverse of",16,BLUE,132)
            r.small(1120,317,"boat motion",16,BLUE,132)
            r.small(754,240,"Air aboard",19,GOLD,215)
        "energy":
            for i in 2:
                var x:=762+i*255
                var width:=93*(1+i)
                var height:=136 if i==0 else 68
                r.small(x,194,["A bright interval","A longer spell"][i],18,MILK,214)
                r.line(x,361,x+211,361,BLUE)
                r.draw_rect(Rect2(x+107-width*.5,360-height,width,height),GOLD if i==0 else GREEN)
                r.small(x,353-height,["200 W","100 W"][i],16,MILK,214)
                r.small(x,366-height*.5,"50 Wh",19,NIGHT,214)
                r.small(x,395,["15 minutes","30 minutes"][i],17,MILK,214)
        "phase":
            r.draw_arc(Vector2(973,304),94,0.,TAU,88,BLUE,1.,true)
            r.draw_circle(Vector2(973,304),29,GREEN)
            r.draw_circle(Vector2(973,210),20,Color("395364"))
            r.draw_arc(Vector2(973,210),10,-PI/2,PI/2,48,MILK,20.,true)
            for i in 3: arrow(r,Vector2(1230,209+46*i),Vector2(1097,209+46*i),GOLD)
            r.small(1100,347,"Sunlight",18,GOLD,126)
            r.small(784,215,"First quarter",17,MILK,148)
            r.small(812,309,"Earth",18,GREEN,116)
        "pointers":
            var a:=Vector2(816,338)
            var step:=Vector2(64,-21)
            for i in 6:
                var p:=a+step*i
                r.draw_dashed_line(p,p+step,GOLD,1.,5.)
                r.draw_circle(p,5. if i<2 else 2.,MILK)
            r.draw_circle(a+6*step,5.,GOLD)
            r.small(769,378,"Merak",17,MILK,92)
            r.small(826,289,"Dubhe",17,MILK,92)
            r.small(1137,190,"Polaris",17,GOLD,117)
            r.small(744,419,"Beyond Dubhe    /    about five more steps",17,GREEN,501)
        "depth":
            r.draw_rect(Rect2(763,221,465,130),Color("316374"))
            r.draw_rect(Rect2(763,351,465,65),Color("614f40"))
            r.line(763,221,1228,221,GREEN,2.)
            r.line(763,351,1228,351,GOLD,2.)
            r.draw_colored_polygon(PackedVector2Array([Vector2(808,196),Vector2(993,196),Vector2(982,291),Vector2(870,291)]),MILK)
            arrow(r,Vector2(936,294),Vector2(936,350),GOLD)
            r.small(784,327,"0.60 m clear",17,GOLD)
            r.small(1039,209,"Water   +2.30",17,GREEN)
            r.small(1039,291,"Keel   +1.60",17,MILK)
            r.small(1039,377,"Bank   +1.00",17,GOLD)
        "front":
            r.draw_colored_polygon(PackedVector2Array([Vector2(803,386),Vector2(1266,182),Vector2(1266,386)]),Color("305467"))
            arrow(r,Vector2(794,338),Vector2(1038,226),GOLD)
            r.small(764,238,"Warm air",18,GOLD,141)
            r.small(1065,363,"Cool air",18,MILK,133)
            for i in 3:
                for j in 7:
                    r.draw_circle(Vector2(832+147*i+12*j,310-58*i-7*sin(j*.7)),31.-9*i,BLUE if i==0 else MILK)
            for i in 9: r.line(824+i*12,345,814+i*12,381,BLUE,2.)
            r.line(756,387,1241,387,GREEN,2.)
            arrow(r,Vector2(924,417),Vector2(1075,417),GOLD)
        "light":
            for i in 4:
                var y:=166+i*66
                r.draw_rect(Rect2(749,y,494,60),[Color("c18b58"),Color("56778b"),Color("364a65"),Color("122738")][i])
                r.small(778,y+38,["Civil","Nautical","Astronomical","Night"][i],19,MILK)
                r.small(1041,y+38,["0° to 6°","6° to 12°","12° to 18°","Beyond 18°"][i],18,MILK,168)
        "thunder":
            var flash: Dictionary=r.thunder_page.illustration()
            r.thunder_page.plate(r,flash)
            for i in 4:
                r.small(730+i*133,417,"%.1f s"%flash.arrivals[i].delay,18,GOLD,131)
        _: push_error("Missing Companion illustration "+page.plate)
    r.small(728,478,page.caption,17,r.TEAL,533)
    r.label_at(738,539,"Try it aboard",27,r.RUST)
    r.prose(739,574,516,page.question,21,640)

func courses(r,kind: String):
    var paths := [PackedVector2Array(),PackedVector2Array(),PackedVector2Array()]
    var names := ["Astronomy","Surge","Combined"]
    for i in 201:
        var u:=i/200.
        var x:=759.+475.*u
        var base:=cos(TAU*(u-.6))
        var extra:=.8*exp(-pow((u-.31)/.15,2.))
        var heights := [base,extra,base+extra]
        if kind=="range":
            var size:=.72+.28*cos(TAU*u)
            heights=[size,-size]
            names=["High water","Low water"]
        if kind=="flow":
            heights=[base,-sin(TAU*(u-.66))]
            names=["Height","Flow inland"]
        for j in heights.size(): paths[j].append(Vector2(x,276.-86.*heights[j]))
    for y in [190,276,362]: r.line(757,y,1237,y,GOLD if y==276 and kind=="flow" else Color("426270"))
    for j in names.size():
        var ink: Color=[MILK,GOLD,GREEN][j]
        r.draw_polyline(paths[j],ink,2.4,true)
        var width:=510/names.size()
        r.small(741+j*width,419,names[j],17,ink,width)
