## D1/K1 winter covers. Simplified down to the silhouette, trolley and mast.
extends "res://fleet/geometry.gd"
const SILVER := "bcc4c7"

func build(cat:bool,paint:String) -> ArrayMesh:
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    if cat:
        for side in [-.925,.925]: shell(side,2.28,.142,paint)
        slab(Vector3(-.38,.175,0),Vector3(2.35,.06,1.72),paint)
        for x in [-1.53,.78]: slab(Vector3(x,.21,0),Vector3(.09,.08,2.),SILVER)
        slab(Vector3(-1.53,-.20,0),Vector3(.09,.80,.11),SILVER)
    else:
        shell(0.,2.115,.686,paint)
        tube(Vector3(0,-.315,0),Vector3(2.41,-.454,0),.031,SILVER,4)
    var p:=Vector3(.53 if cat else 1.27,.23,0)
    tube(p,p+Vector3.UP*(6.38 if cat else 6.12),.047,SILVER,5,.026)
    var span:=1.19 if cat else .79
    var axle:=-.438 if cat else -.315
    slab(Vector3(0,axle,0),Vector3(.079,.075,span*2),SILVER)
    for side in [-span,span]:
        tube(Vector3(0,axle,side-.052),Vector3(0,axle,side+.052),.164,"272e31",8)
        slab(Vector3(0,axle+.1,side*.78),Vector3(.09,.23,.1),SILVER)
    st.index()
    return st.commit()

func shell(z:float,l:float,w:float,cloth:String):
    var last:=[]
    for row in [[-1.,.64,.057],[-.54,.92,0.],[0.,1.,0.],[.61,.72,.05],[1.,.05,.15]]:
        var x:float=row[0]*l
        var r:float=row[1]*w
        var h:float=row[2]
        var low:float=h-(.29 if w<.2 else .159)
        var ring:=[Vector3(x,low,z),Vector3(x,.17+h,z-r),Vector3(x,.26+h,z-r),
            Vector3(x,.32+h,z),Vector3(x,.26+h,z+r),Vector3(x,.17+h,z+r)]
        if last.is_empty() or x==l: cap(ring,"eae9d9")
        if last:
            for i in 6: quad(last[i-1],last[i],ring[i],ring[i-1],"eae9d9" if i<2 else cloth)
        last=ring
