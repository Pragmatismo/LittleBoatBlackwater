## T1. Rigid pram tender, 2.6 x 1.3 m. Local origin on the keel.
extends "res://fleet/geometry.gd"

func build(oars:=true) -> ArrayMesh:
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var last := []
    # x, half beam, rocker and sheer. A narrow, flat bow transom.
    for station in [[-1.3,.48,.09,.52],[-.96,.56,.04,.49],[-.52,.627,.01,.475],
            [0.,.65,0.,.47],[.44,.625,.015,.49],[.83,.545,.06,.53],[1.12,.39,.13,.59],[1.3,.215,.21,.63]]:
        var section := []
        var x: float=station[0]
        var w: float=station[1]
        var y: float=station[2]
        var h: float=station[3]
        for side in [-1,1]:
            var rim := [Vector3(x,h,w*side),Vector3(x,h-.095,(w-.021)*side),
                Vector3(x,y+.12,w*.87*side),Vector3(x,y,w*.58*side)]
            if side==1: rim.reverse()
            section.append_array(rim)
        if last.is_empty() or x>1.29: cap(section,"dad7c2")
        if not last.is_empty():
            for i in 7:
                quad(last[i],last[i+1],section[i+1],section[i],["efeedd","e5e3d5","c0c6ba","97aaa1","c0c6ba","e5e3d5","efeedd"][i])
            for i in [0,7]:
                tube(last[i],section[i],.028,"354347")
                tube(last[i]-Vector3.UP*.052,section[i]-Vector3.UP*.052,.013,"3c7980",4)
        last=section
    for z in [-.19,0.,.19]:
        slab(Vector3(0,.057,z),Vector3(1.52,.038,.145),"a48358")
    for x in [-1.06,.06,.95]:
        var beam:=1.146 if x==.06 else (.734 if x>0 else .89)
        var fore: float=beam*.5-(.081 if x>0.5 else (-.026 if x<0 else .003))
        var aft: float=beam*.5+(.061 if x>0.5 else (-.027 if x<0 else .003))
        var top:=[Vector3(x-.13,.315,-aft),Vector3(x+.13,.315,-fore),Vector3(x+.13,.315,fore),Vector3(x-.13,.315,aft)]
        var base:=[]
        for pt in top: base.append(pt-Vector3.UP*.05)
        bridge(top,base,"98683b")
        cap(top,"b88553")
        cap(base,"a47142")
        for s in [-1,1]:
            slab(Vector3(x,.224,s*(beam*.5-.068)),Vector3(.22,.09,.045),"7f6753")
    for s in [-1,1]:
        var pin:=Vector3(-.29,.49,s*.633)
        tube(pin-Vector3.UP*.06,pin+Vector3.UP*.037,.014,"50565a")
        rail([pin+Vector3(0,.10,-.041),pin+Vector3(0,.03,-.032),
            pin+Vector3(0,.03,.032),pin+Vector3(0,.10,.041)],.012,"879699")
        if oars:
            var a:=Vector3(-1.19,.346,s*.295)
            tube(a,a+Vector3(1.94,0,0),.022,"d9b175",8)
            tube(a+Vector3(.7,0,0),a+Vector3(.98,0,0),.026,"735239")
            slab(a+Vector3(1.98,0,0),Vector3(.39,.028,.114),"bb8444")
            slab(a+Vector3(2.14,0,0),Vector3(.07,.031,.117),"427376")
    slab(Vector3(1.197,.603,0),Vector3(.13,.046,.40),"b88553")
    for j in 3:
        var rope:=[]
        for k in 17:
            rope.append(Vector3(.93+.105*cos(k*PI/8),.324+j*.016,.115*sin(k*PI/8)))
        rail(rope,.009,"c09b63")
    rail([Vector3(1.,.35,0),Vector3(1.22,.635,0),Vector3(1.32,.63,0),Vector3(1.31,.515,0)],.009,"c09b63")
    st.index()
    return st.commit()
