## Original scenery studies of a Laser / ILCA 7 and a Dart 15 in single-sail trim.
## Kept on launching gear at Marconi. Hoist cloth and fit foils for book views.
extends "res://fleet/geometry.gd"
const WHITE := "f7f4e9"
const GREY := "b4c4c9"
const DECK := "dbe5e2"
const DARK := "213643"
const BLUE := "196493"
const RED := "d84424"
const ROPE := "567780"
const RUBBER := "303339"
const WATER := "399bb1"
const LASER_MAST := Vector3(1.27,6.35,0)
const DART_MAST := Vector3(.53,6.61,0)
const WHEEL := .164
const AXLE := -.315
const CAT_AXLE := -.438

func build(cat: bool, sailing: bool) -> ArrayMesh:
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    if cat: dart(sailing)
    else: laser(sailing)
    if sailing: sail(cat)
    else: launching_gear(cat)
    st.index()
    return st.commit()

func laser(sailing: bool):
    # Rolled gunwale, broad stern and rounded cockpit with recessed floor.
    var last := []
    for row in [[-2.115,.433,.012,.224],[-1.87,.499,-.028,.212],
                [-1.51,.575,-.081,.202],[-1.33,.607,-.105,.201],
                [-.66,.673,-.142,.197],[0.,.685,-.152,.207],
                [.17,.675,-.145,.212],[.74,.596,-.102,.232],
                [1.21,.474,-.066,.266],[1.66,.302,-.024,.296],
                [1.99,.131,.031,.319],[2.115,.018,.065,.335]]:
        var x: float=row[0]
        var w: float=row[1]
        var y: float=row[3]
        var low: float=row[2]
        var well:= x>=-1.33 and x<=.17
        var loop := []
        for side in [-1.,1.]:
            var half := [Vector3(x,low,0),Vector3(x,low+.035,w*.59*side),
                Vector3(x,low+.101,w*.826*side),Vector3(x,y-.051,(w-.029)*side),
                Vector3(x,y-.032,w*side),Vector3(x,y,w*side),
                Vector3(x,y+.026,minf(w*.72,.271)*side)]
            if last:
                var prev: Array=last[int(side>0)]
                for i in range(1,half.size()):
                    quad(prev[i-1],prev[i],half[i],half[i-1],[WHITE,WHITE,WHITE,BLUE,DARK,DECK][i-1])
                if not well or x==-1.33:
                    quad(prev[-1],half[-1],Vector3(x,y+.026,0),Vector3(prev[-1].x,prev[-1].y,0),WHITE)
                else:
                    quad(prev[-1],half[-1],Vector3(x,.044,.22*side),Vector3(prev[-1].x,.044,.22*side),GREY)
            if x==-2.115 or x==2.115: cap(half+[Vector3(x,y+.026,0)],WHITE)
            loop.append(half)
        last=loop
    slab(Vector3(-.58,.038,0),Vector3(1.51,.022,.45),DECK)
    for x in [-1.33,.17]: slab(Vector3(x,.133,0),Vector3(.028,.198,.544),GREY)
    # Toestrap, board case and forward splash rail.
    rail([Vector3(-1.28,.12,0),Vector3(-.68,.163,0),Vector3(.115,.12,0)],.033,DARK)
    slab(Vector3(.31,.253,0),Vector3(.351,.041,.091),DARK)
    for side in [-1.,1.]:
        rail([Vector3(.48,.246,.545*side),Vector3(.91,.286,.36*side),Vector3(1.06,.3,0)],.046,WHITE)
        tube(Vector3(-2.02,.258,side*.352),Vector3(-2.064,.32,0),.009,ROPE)
    tube(Vector3(1.27,.244,0),LASER_MAST,.034,GREY,10,.023)
    tube(Vector3(1.27,1.156,0),Vector3(-1.524,.953,0),.033,GREY,8)
    tube(Vector3(1.259,.33,0),Vector3(.52,1.1,0),.015,DARK)
    if sailing:
        slab(Vector3(.31,-.22,0),Vector3(.289,1.06,.038),WHITE)
        slab(Vector3(.31,.317,0),Vector3(.325,.037,.066),BLUE)
        rudder(-2.115,0,.21)
        tube(Vector3(-2.06,.32,0),Vector3(-1.488,.955,0),.012,DARK)
        tube(Vector3(-.41,.99,0),Vector3(-.49,.155,0),.009,RED)
    else:
        tube(Vector3(-1.511,.225,0),Vector3(-1.511,.951,0),.014,ROPE)

func rudder(x: float,z: float,y: float):
    var head := Vector3(x-.053,y,z)
    slab(head,Vector3(.131,.209,.052),DARK)
    tube(head+Vector3.UP*.08,head+Vector3(.853,.158,0),.022,DARK)
    var a:=[Vector3(x-.018,y,z-.022),Vector3(x-.205,y,z-.022),
        Vector3(x-.205,y,z+.022),Vector3(x-.018,y,z+.022)]
    var b:=[]
    for p in a: b.append(p+Vector3(-.056,-.677,0))
    bridge(a,b,WHITE)
    cap(b,WHITE)

func dart(sailing: bool):
    for side in [-1.,1.]:
        var z: float=side*.906
        var last := []
        # Slim asymmetric profile, rounded deck and integral skeg aft.
        for row in [[-2.27,.071,.039,.289],[-1.96,.111,-.053,.322],
                    [-1.58,.141,-.155,.351],[-1.32,.151,-.291,.36],
                    [-.86,.157,-.225,.371],[-.22,.159,-.164,.38],
                    [.53,.157,-.133,.397],[1.02,.141,-.107,.413],
                    [1.62,.106,-.075,.433],[2.08,.052,-.03,.454],[2.27,.008,.009,.46]]:
            var x: float=row[0]
            var w: float=row[1]
            var y: float=row[3]
            var low: float=row[2]
            var loop:=[Vector3(x,low,z)]
            for sign_z in [-1.,1.]:
                var edge: float=w*sign_z
                var half:=[Vector3(x,maxf(low+.064,-.064),z+edge*.62),
                    Vector3(x,y*.47,z+edge*.96),Vector3(x,y-.095,z+edge),
                    Vector3(x,y-.048,z+edge),Vector3(x,y-.018,z+edge*.925)]
                if sign_z<0:
                    loop.append_array(half)
                    loop.append(Vector3(x,y,z))
                else:
                    half.reverse()
                    loop.append_array(half)
            if last:
                for i in loop.size():
                    var paint:=WHITE
                    if i in [4,9]: paint=RED if x<1.62 else "f8ae30"
                    if i in [5,8]: paint=DARK
                    quad(last[i-1],last[i],loop[i],loop[i-1],paint)
            if x==-2.27 or x==2.27: cap(loop,WHITE)
            last=loop
        if sailing: rudder(-2.27,z,.291)
        # Forestay bridle and shrouds.
        tube(Vector3(1.834,.452,z),Vector3(1.841,1.085,0),.009,DARK,4)
        tube(Vector3(-.327,.376,z+side*.142),Vector3(.53,5.47,0),.009,DARK,4)
        for j in 22:
            var x := -1.407+j*.087
            tube(Vector3(x,.423,side*.706),Vector3(x+.039,.369,side*.804),.009,WHITE,4)
        slab(Vector3(-.47,.45,side*.395),Vector3(1.73,.02,.052),DARK)
    for x in [-1.53,.53]:
        tube(Vector3(x,.399,-1.058),Vector3(x,.399,1.058),.061,DARK,10)
    slab(Vector3(-.50,.409,0),Vector3(2.04,.029,1.447),BLUE)
    for j in range(-3,4):
        tube(Vector3(-1.47,.425,j*.204),Vector3(.48,.425,j*.204),.006,WATER,4)
    tube(Vector3(.53,.422,0),DART_MAST,.047,DARK,10,.029)
    tube(Vector3(1.841,1.085,0),Vector3(.53,5.47,0),.01,DARK,4)
    if sailing:
        tube(Vector3(-1.47,.449,-.906),Vector3(-1.47,.449,.906),.019,GREY)
        tube(Vector3(-1.47,.449,0),Vector3(-.074,.524,.372),.016,DARK)
        tube(Vector3(-1.53,.45,0),Vector3(-1.69,1.013,0),.021,DARK)

func sail(cat: bool):
    var mast:=DART_MAST if cat else LASER_MAST
    var prev:=[]
    var foot:=.633 if cat else 1.18
    var chords:=[2.22,2.16,2.,1.814,1.59,1.31,1.04,.693,.19] if cat else [2.78,2.465,2.15,1.83,1.498,1.15,.79,.424,.056]
    for j in 9:
        var row:=[]
        var t:=j/8.
        var y:=lerpf(foot,mast.y-.036,t)
        var chord: float=chords[j]
        for i in 9:
            var f:=i/8.
            var rise:=.38 if cat else -.193
            row.append(Vector3(mast.x-chord*f,y+rise*f*(1.-t),.083*chord*sin(f*PI)))
            if i==0 or j==0: continue
            var panel:=WHITE
            if cat: panel=["fbefc2","ffba36","eb532a","c32d22","f17b26","ffbe36","fff2da","fff7de"][j-1]
            elif i==1: panel="dae6ed"
            quad(prev[i-1],prev[i],row[i],row[i-1],panel)
        if j>0:
            tube(prev[8],row[8],.014,RED if cat else BLUE)
            if j<8: rail(row,.009,WHITE if cat else GREY)
        prev=row

func launching_gear(cat: bool):
    var y:=CAT_AXLE if cat else AXLE
    var span:=1.19 if cat else .79
    tube(Vector3(0,y,-span),Vector3(0,y,span),.024,GREY)
    for side in [-1.,1.]:
        var c:=Vector3(0,y,side*span)
        tube(c-Vector3.BACK*.066,c+Vector3.BACK*.066,WHEEL,RUBBER,16)
        tube(c-Vector3.BACK*.073,c+Vector3.BACK*.073,.077,"d99a33",12)
        tube(c-Vector3.BACK*.088,c+Vector3.BACK*.088,.025,GREY)
        if cat:
            var z: float=side*.906
            slab(Vector3(0,-.326,z),Vector3(.335,.246,.191),GREY)
            for sign_z in [-1.,1.]:
                tube(Vector3(0,-.202,z),Vector3(0,-.054,z+.13*sign_z),.047,DARK)
            # A small rest under the aft beam keeps both skegs clear.
            tube(Vector3(-1.53,y-WHEEL,z*.66),Vector3(-1.53,.35,z*.66),.025,GREY)
        else:
            tube(Vector3(0,y,.68*side),Vector3(2.41,y,0),.024,GREY)
            tube(Vector3(0,y,.58*side),Vector3(0,.08,.58*side),.026,GREY)
            tube(Vector3(0,-.17,0),Vector3(0,.088,.583*side),.049,DARK)
    if cat:
        tube(Vector3(-1.53,y-WHEEL+.022,-.684),Vector3(-1.53,y-WHEEL+.022,.684),.022,GREY)
    else:
        rail([Vector3(2.41,y-WHEEL,0),Vector3(2.41,y,0),Vector3(2.01,.06,0)],.025,GREY)
        tube(Vector3(2.41,y,-.214),Vector3(2.41,y,.214),.029,DARK)
