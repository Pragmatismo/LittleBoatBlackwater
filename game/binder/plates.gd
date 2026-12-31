extends "res://binder/ink.gd"

const A1 = preload("res://a1.gd")
const Data = A1.Data

func elevation(x):
    grid(x,154,232)
    var o := Vector2(x+270,292)
    var scale_m := 62.
    for i in [0,1,2,3,5,7]:
        var curve := []
        for s in Data.SECTIONS: curve.append(o+Vector2(s[i].z,-s[i].y)*scale_m)
        path(curve,CREAM if i in [0,7] else ICE,2. if i in [0,7] else 1.)
    for s in Data.SECTIONS:
        var section := []
        for p in s: section.append(o+Vector2(p.z,-p.y)*scale_m)
        path(section,LIGHT,1.)
    for line in [
        [[-2.37,.91],[-1.53,1.52],[.56,1.54],[.56,.72]],
        [[-1.62,1.57],[.61,1.61]], [[-.7,.79],[-.7,1.53]],
        [[.43,1.32],[1.43,1.12],[2.45,.94],[3.37,.88],[3.37,.69]],
        [[-3.6,1.13],[-3.92,1.74],[-3.08,1.57],[-2.98,.99]],
        [[3.5,.16],[3.77,.16],[3.77,.06],[3.5,.06]],
        [[2.45,-.5],[2.45,-.93],[2.66,-.93]],[[3.,-.5],[3.,-.86],[3.2,-.86],[3.2,-.49]]]:
        var points := []
        for p in line: points.append(o+Vector2(p[0],-p[1])*scale_m)
        path(points,CREAM)
    for z in [-1.34,-.54]:
        rule(o.x+z*scale_m,189,o.x+(z+.76)*scale_m,189,BRASS,4.)
    draw_circle(o+Vector2(2.62,.755)*scale_m,8.,BRASS,false,1.5,true)
    rule(x+13,304,x+513,303,BRASS,1.5)
    mono(x+17,326,"WL  /  SOLO",14,BRASS)
    mono(x+327,177,"STBD   •   FIG 01",15,CREAM)
    mono(x+24,370,"SHELL    7.28 m     /     10 STATIONS",15,CREAM)

func section(x,h):
    grid(x,154,226)
    var o := Vector2(x+264,271)
    var line := []
    var b := Basis.from_euler(Vector3(h.rest.y,0.,h.rest.z))
    var lift: float=h.rest.x-h.centre*sin(h.rest.y)
    for side in [-1,1]:
        for p in Data.SECTIONS[6]:
            var point:Vector3=b*(p*Vector3(side,1,1))
            var q := o+Vector2(point.x,-point.y-lift)*104.
            if side<0: line.push_front(q)
            else: line.append(q)
    path(line,CREAM,3.)
    box(x,271,W,109,Color("43afcd36"))
    rule(x+8,271,x+520,271,ICE,2.)
    var g:Vector3=b*h.cg
    var mark := o+Vector2(g.x,-g.y-lift)*104.
    draw_circle(mark,7.,BRASS)
    rule(mark.x,mark.y,mark.x,318,BRASS)
    mono(mark.x+14,mark.y+5,"G",17,BRASS)
    mono(x+16,177,"PORT",14,CREAM)
    mono(x+422,177,"STBD",14,CREAM)
    mono(x+16,361,"LOOKING FORWARD    /    z +0.64 m",15,CREAM)

func footprint(x,h):
    grid(x,154,226)
    var o := Vector2(x+273,266)
    for side in [-1,1]:
        var edge := []
        for s in Data.SECTIONS:
            edge.append(o+Vector2(s[6].z,s[6].x*side)*62.)
            draw_circle(o+Vector2(s[1].z,s[1].x*side)*62.,3.,BRASS)
            draw_circle(o+Vector2(s[0].z,0)*62.,2.5,BRASS)
        path(edge,CREAM)
        for strip in h.strips:
            var a := o+Vector2(-strip.x,side*strip.y)*62.
            draw_circle(a,5.,ICE,false,2.,true)
    rule(x+42,o.y,x+494,o.y,LIGHT)
    for z in [2.62,3.049]: draw_circle(o+Vector2(z*62.,0),6.,SWATCH[2])
    mono(x+16,178,"BOW    /    PLAN",14,CREAM)
    mono(x+16,365,"o  WAVE SAMPLES",14,ICE)
    mono(x+295,365,"•  BOTTOM PROBES",14,BRASS)

func drivetrain(x):
    grid(x,154,226)
    box(x+38,177,450,26,Color("416372"))
    rule(x+38,203,x+488,203,CREAM,2.)
    box(x+181,204,21,75,LIGHT)
    box(x+143,258,116,45,ICE)
    box(x+189,296,12,39,LIGHT)
    box(x+189,333,108,9,LIGHT)
    box(x+262,233,10,92,BRASS)
    draw_circle(Vector2(x+267,280),11.,CREAM)
    box(x+406,203,8,115,CREAM)
    box(x+373,215,100,104,Color("76b1b9"))
    mono(x+385,278,"RUDDER",16,BLUE)
    mono(x+18,236,"FIXED POD",15,CREAM)
    rule(x+101,241,x+158,271,CREAM)
    mono(x+15,337,"SKEG",15,CREAM)
    rule(x+62,334,x+176,337,CREAM)
    mono(x+274,365,"Ø 259 mm   /   PROP",15,BRASS)
    rule(x+307,350,x+276,310,BRASS)

func cells(x,dual):
    grid(x,154,226)
    for j in 2:
        var l:float=x+33+j*248
        var c := ICE if j==0 or dual else Color("87a0a8")
        for y in [203,287]: rule(l,y,l+210,y,c,2.)
        for dx in [0,210]: rule(l+dx,203,l+dx,287,c,2.)
        for i in 2:
            box(l+22+145*i,191,21,12,BRASS if i else c)
            box(l+57+76*i,237,20,18,c)
        mono(l+20,268,"E100    /    51.2 V" if j==0 or dual else "SPARE CRADLE",14,c)
        mono(l+15,312,"z  +1.32 m" if j==0 else "z  +2.06 m",16,CREAM)
    mono(x+30,357,"630 × 320 × 240 mm    /    EACH CASE",16,BRASS)

func pv(x):
    grid(x,154,226)
    for side in [-1,1]:
        for j in 2:
            var a:float=x+252+118*j
            var b:float=258+side*49-43
            box(a,b,110,86,ICE)
            for u in 5:
                for v in 4: box(a+4+u*21,b+4+v*20,18,17,BLUE)
        var y:float=264+side*34-24
        box(x+101,y,62,48,BRASS)
        for u in 3:
            for v in 2: box(x+105+u*19,y+4+v*21,16,18,BLUE)
    path([Vector2(x+216,180),Vector2(x+164,180),Vector2(x+15,264),Vector2(x+164,348),Vector2(x+216,348)],CREAM)
    mono(x+60,369,"2 × 20 Wp",14,BRASS)
    mono(x+327,369,"4 × 90 Wp",14,ICE)
