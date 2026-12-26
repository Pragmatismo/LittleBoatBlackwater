## Preserve the detailed waterfront in its real setting. Other buildings
## are simple volumes at the mapped footprints, batched by paint.
extends "res://view/maldon_front.gd"

func point(p: Array) -> Vector2:
    return Vector2(p[0],p[1])

func at(p: Vector2, offset:=0.) -> Vector3:
    return Vector3(p.x,v.water.bottom(p)+offset,p.y)

func build(scene):
    v=scene
    rng.seed=991
    for mesh in [land,afloat]: mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
    var db: Dictionary = v.water.margin.places
    for b in db.buildings:
        var p := Vector2(b[0],b[1])
        var w: float=b[2]
        var d: float=b[3]
        var h: float=b[4]
        var base := at(p)
        var wall: String = [CREAM,"d5c3a1","bc9175","995c43","d5cfb6"][rng.randi()%5]
        var roof: String = [SLATE,"625450",CLAY][rng.randi()%3]
        if b[6]:
            wall=["cdcaba","e1d8bd","a0b09b"][rng.randi()%3]
            roof="9d9b88"
        if p.x>1300 and p.x<1750 and absf(p.y-2170)<180 and w<19 and d<19 and h>4:
            house(base-Vector3.UP*.9,w,d,h+.9,wall,roof,p.x>1650)
        else:
            var turn := Vector3(0,b[5],0)
            v.prop(base+Vector3.UP*(h*.5-.8),Vector3(w,h+1.6,d),wall,turn)
            v.prop(base+Vector3.UP*h,Vector3(w+.5,.56,d+.5),roof,turn)
    for a in db.trees: tree(a[0],a[1],rng.randf_range(6,15))
    var crowns: Array = JSON.parse_string(v.water.Region.unpack("crowns").get_string_from_utf8())
    for a in crowns: tree(a[0],a[1],a[2])
    for line in db.piers:
        for j in range(1,line.size()):
            var a := point(line[j-1])
            var b := point(line[j])
            if a.x<900 or a.x>9730 or a.distance_to(b)>220:continue
            var mid := a.lerp(b,.5)
            v.prop(Vector3(mid.x,2.78,mid.y),Vector3(a.distance_to(b)+.1,.32,1.88),OAK,Vector3(0,-(b-a).angle(),0))
            for k in range(0,int(a.distance_to(b)),7):
                var post := a+a.direction_to(b)*k
                box(Vector3(post.x,.34,post.y),Vector3(.28,5.6,.28),TAR)
    for line in db.roads:
        for i in range(1,line.size()):
            var a := point(line[i-1])
            var b := point(line[i])
            var count := ceili(a.distance_to(b)/2.)
            for j in count:
                var p := at(a.lerp(b,float(j)/count),.03)
                var q := at(a.lerp(b,float(j+1)/count),.03)
                var across := (q-p).cross(Vector3.UP).normalized()*2.
                quad(p-across,p+across,q+across,q-across,"9f9982")
            if i%3==0:
                var post := at(a+(b-a).orthogonal().normalized()*3.)
                rod(post-Vector3.UP*.6,post+Vector3.UP*1.1,.13,OAK)
    for i in v.water.Region.BERTHS.size():
        var p: Vector2 = v.water.Region.BERTHS[i]+v.water.Region.OFFSETS[i]
        var mid := Vector3(p.x,.21,p.y)
        var turn := Vector3(0,0 if i==1 else PI/2,0)
        v.prop(mid,Vector3(13,.42,3),TAR,turn,true)
        v.prop(mid+Vector3.UP*.25,Vector3(13.12,.13,3.1),"a68a67",turn,true)
        for sign_x in [-1,1]:
            box(mid+Vector3(sign_x*6,0,1.4).rotated(Vector3.UP,turn.y),Vector3(.24,7,.24),TAR)
            box(mid+Vector3(sign_x*6,3.6,1.4).rotated(Vector3.UP,turn.y),Vector3(.28,.22,.28),CREAM)
    maldon(db)
    holiday_shores(db)
    finish()

func maldon(db: Dictionary):
    church(at(Vector2(1688,2249),-1.2),false)
    church(at(Vector2(935,1934),-1.),true)
    house(Vector3(1719,3.6,2150),12,17,7.6,"e9d6aa","65473d",true)
    signboard(Vector3(1725.2,7.5,2150),"THE QUEEN’S HEAD")
    barge(2130,"953e2f",1751)
    barge(2178,"a65339",1770)
    for j in range(38):
        var base := Vector3(1723+j*.9,3.27,2113+j*2.66)
        v.prop(base-Vector3.UP*2.6,Vector3(2,5.3,3.3),"565047",Vector3(0,.326,0))
        box(base+Vector3(1,0,0),Vector3(.32,1.2,.32),TAR)
    for j in range(1,db.prom.size()):
        var a := point(db.prom[j-1])
        var b := point(db.prom[j])
        var p := a.lerp(b,.5)
        var turn := Vector3(0,-(b-a).angle(),0)
        var h := maxf(3.15,v.water.bottom(p))
        var base := Vector3(p.x,h,p.y)
        v.prop(base-Vector3.UP*1.62,Vector3(a.distance_to(b)+.45,3.36,2.44),"817a69",turn)
        v.prop(base+Vector3(0,.12,1.7),Vector3(a.distance_to(b)+.73,.26,5.7),"bba988",turn)
        if j%6==0:
            box(base+Vector3(0,.64,2),Vector3(1.95,.26,.65),OAK)
            box(base+Vector3(0,1.,2.27),Vector3(1.95,.62,.12),OAK)
            for side in [-1,1]:
                var end := base+Vector3(side*.93,1.02,-.82)
                rod(end,end-Vector3.UP,.09,IRON)
                rod(end,end+Vector3(0,-2.68,-3.6),.09,IRON)
    statue(Vector3(2521,3.74,2516))
    lake(Vector3(1863,3.39,2409),61,44,false)
    lake(Vector3(2300,2.85,2479),46,11,true)
    for i in 26:
        var x := rng.randf_range(1850,2390)
        tree(x,rng.randf_range(2512,2610),rng.randf_range(6,13))
    var wreck := at(Vector2(2494,2614),-.9)
    wreck_at(wreck)
    # The original clubhouse is a group of local primitives.
    offset = Vector3(2240,0,2481)
    clubhouse()
    offset = Vector3.ZERO

func holiday_shores(db: Dictionary):
    # Representative huts on the Osea Leisure frontage.
    for i in 17:
        var x := 4430.+i*8.
        var z := 1617.+i*8.6
        var p := Vector3(x,3.45,z)
        for side in [-1,1]:
            box(p+Vector3(1.35*side,-1.72,0),Vector3(.23,3.78,.28),OAK)
        var turn := Vector3(0,-.82,0)
        v.prop(p+Vector3.UP*1.25,Vector3(4.8,2.5,5.1),["95b9b1","f0e0bf","9bafbf","b98472"][i%4],turn)
        v.prop(p+Vector3.UP*2.6,Vector3(5.3,.27,5.7),SLATE,turn)
        v.prop(p+Vector3(-1.59,1.5,2.1),Vector3(3.83,1.5,.15),GLASS,turn)
    # Fill unmapped pitches within the actual holiday park outline.
    for park in db.parks:
        var poly := PackedVector2Array()
        for a in park[1]: poly.append(point(a))
        if park[0]=="Steeple Bay Holiday Park":
            for x in range(7830,8350,22):
                for z in range(4570,5140,15):
                    var p := Vector2(x,z)+Vector2(0,sin(x*.02)*5.)
                    if not Geometry2D.is_point_in_polygon(p,poly):continue
                    var foot := at(p)
                    box(foot+Vector3.UP*1.26,Vector3(12,3.6,4.32),["c6beaa","cbcaba","b8c3ad"][rng.randi()%3])
                    box(foot+Vector3.UP*3.12,Vector3(12.4,.23,4.6),"89897b")
    for p in [Vector2(9210,3110),Vector2(3330,2050),Vector2(6370,6420)]:
        for i in 16:
            var foot := at(p+Vector2(rng.randf_range(-41,41),rng.randf_range(-26,26)))
            rod(foot,foot+Vector3.UP*rng.randf_range(8,17),.145,"b7b4a6")
