## Continuous upper Blackwater, with the detailed Maldon frontage.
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
    buildings = Architecture.new(v)
    for b in db.buildings:
        buildings.mapped(b)
        v.wildlife.screen(at(Vector2(b[0],b[1]),b[4]*.5),Vector3(b[2],b[4],b[3]),b[5])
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
            v.wildlife.screen(Vector3(mid.x,2.78,mid.y),Vector3(a.distance_to(b)+.1,.32,1.88),-(b-a).angle())
            for k in range(0,int(a.distance_to(b)),7):
                var post := a+a.direction_to(b)*k
                v.wildlife.reach.add_post(Vector3(post.x,3.14,post.y))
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
    buildings.queens_head(Vector3(1719,4.1,2150))
    maldon(db)
    holiday_shores(db)
    finish()

func maldon(db: Dictionary):
    church(at(Vector2(1688,2249),-1.2),false)
    church(at(Vector2(935,1934),-1.),true)
    barge(2130,"953e2f",1751)
    barge(2178,"a65339",1770)
    # Level stone apron over the sloping bank, with the timber piles
    # showing all the way down to the mud on the river side.
    var along := Vector3(.9,0,2.66)
    var quay_turn := Vector3(0,atan2(along.x,along.z),0)
    var quay := Vector3(1723,3.94,2113)
    var quay_mid := quay+along*18.5
    var length_m := along.length()*38.
    v.prop(quay_mid-Vector3(0,3.25,0),Vector3(2.,6.25,length_m),"565047",quay_turn)
    v.prop(quay_mid-Vector3(3.06,.57,-1.04),Vector3(8.46,1.14,length_m),"867b6d",quay_turn)
    v.prop(quay_mid-Vector3(0,.09,0),Vector3(2.11,.2,length_m+.1),"9d927d",quay_turn)
    for j in 38:
        var post := quay+along*j+Vector3(1.1,0,0)
        v.prop(post-Vector3.UP*2.91,Vector3(.39,6.66,.39),TAR,quay_turn)
        v.prop(post+Vector3.UP*.45,Vector3(.41,.09,.41),"c5b397",quay_turn)
    for z in [2131,2165,2188,2205]:
        var post := Vector3(1718.7+(z-2122)*.331,3.94,z)
        rod(post,post+Vector3.UP*3.34,.125,IRON)
        box(post+Vector3.UP*3.58,Vector3(.37,.52,.37),"ffe2a1")
        box(post+Vector3.UP*3.87,Vector3(.49,.1,.49),TAR)
        cone(post+Vector3.UP*3.9,.33,.33,4,TAR)
    # Churchyard boundary on the rise behind the barges.
    for i in 19:
        var a := at(Vector2(1708.+i*.58,2164.+i*2.1))
        var b := at(Vector2(1708.58+i*.58,2166.1+i*2.1))
        var mid := (a+b)*.5
        v.prop(mid,Vector3(.54,2.28,2.25),"825642",Vector3(0,.27,0))
        v.prop(mid+Vector3.UP*1.17,Vector3(.66,.16,2.27),"b5a185",Vector3(0,.27,0))
        if i%4==0:
            box(a+Vector3.UP*.55,Vector3(.87,1.82,.87),"875641")
            box(a+Vector3.UP*1.5,Vector3(.98,.19,.98),"b5a185")
        if i in [1,3,6,13,15,16]:
            tree(a.x-3,a.z,6.+sin(i)*2.)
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
        var p := Vector2(x,z)
        buildings.hut(Vector3(x,maxf(3.45,v.water.bottom(p)+.5),z),i)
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
                    buildings.caravan(foot,0.,12.,4.32)
    for p in [Vector2(9210,3110),Vector2(3330,2050),Vector2(6370,6420)]:
        for i in 16:
            var foot := at(p+Vector2(rng.randf_range(-41,41),rng.randf_range(-26,26)))
            rod(foot,foot+Vector3.UP*rng.randf_range(8,17),.145,"b7b4a6")
