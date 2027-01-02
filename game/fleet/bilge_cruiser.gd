## C1, a fictional 7.60 m estuary sloop. Metres, +X forward, +Z starboard.
## The waterline is y=0. Both soles lie on the same plane at -DRAUGHT.
extends RefCounted

const DRAUGHT := 1.03
const FOOT := .927
const IVORY := "f3edd6"
const NONSKID := "d3d6c9"
const BRIGHT := "bdc9c8"
const SHADE := "536367"
const DARK := "1e2d38"
const TEAK := "ad6a38"
const GLASS := "235568"
const COPPER := "9d4134"
const GOLD := "e2aa54"
const CANVAS := "284961"
const MAST := Vector3(.58,9.26,0)
# Station, beam/2, heel of stem or bottom at centreline, sheer.
const LINES := [
    [-3.80,.79,-.012,.95],[-3.52,.92,-.018,.917],[-3.05,1.065,-.152,.884],
    [-2.40,1.19,-.273,.847],[-1.66,1.287,-.37,.827],[-.86,1.34,-.436,.822],
    [0.,1.35,-.46,.835],[.72,1.307,-.45,.861],[1.43,1.181,-.398,.897],
    [2.08,.974,-.326,.951],[2.64,.722,-.231,1.005],[3.08,.465,-.111,1.06],
    [3.37,.279,-.071,1.10],[3.54,.163,-.036,1.127],[3.80,.008,.014,1.166]]
var st := SurfaceTool.new()
var enamel := "173f58"

func tri(a: Vector3,b: Vector3,c: Vector3,colour: String):
    var n := (c-a).cross(b-a)
    if n.length_squared()<1e-16: return
    st.set_normal(n.normalized())
    st.set_color(Color(colour))
    st.add_vertex(a)
    st.add_vertex(b)
    st.add_vertex(c)

func quad(a,b,c,d,colour):
    tri(a,b,c,colour)
    tri(a,c,d,colour)

func bridge(a: Array,b: Array,colour: String):
    for i in a.size():
        quad(a[i-1],a[i],b[i],b[i-1],colour)

func cap(loop: Array,colour: String):
    for j in range(2,loop.size()):
        tri(loop[0],loop[j-1],loop[j],colour)

func slab(p: Vector3,size: Vector3,colour: String):
    var a := []
    var b := []
    for i in [Vector3(-1,0,-1),Vector3(1,0,-1),Vector3(1,0,1),Vector3(-1,0,1)]:
        a.append(p+(i-Vector3.UP)*size*.5)
        b.append(p+(i+Vector3.UP)*size*.5)
    bridge(a,b,colour)
    cap(a,colour)
    cap(b,colour)

func tube(a: Vector3,b: Vector3,r: float,colour: String,n:=6,end_radius:=-1.):
    var axis := (b-a).normalized()
    var u := axis.cross(Vector3.UP if absf(axis.y)<.93 else Vector3.RIGHT).normalized()
    var v := axis.cross(u)
    var start := []
    var end := []
    for j in n:
        var t := TAU*j/n
        var arm := u*cos(t)+v*sin(t)
        start.append(a+arm*r)
        end.append(b+arm*(r if end_radius<0 else end_radius))
    bridge(start,end,colour)
    if r>.021:
        cap(start,colour)
        cap(end,colour)

func rail(points: Array,r: float,colour: String):
    for i in range(1,points.size()):
        tube(points[i-1],points[i],r,colour)

func hull():
    for side in [-1.,1.]:
        var previous := []
        var trim := []
        for row in LINES:
            var x: float=row[0]
            var w: float=row[1]*side
            var low: float=row[2]
            var high: float=row[3]
            var top := Vector3(x,high,w)
            # Rake the stem aft below the deck. The boot stripe stays level.
            var stem := smoothstep(2.64,3.8,x)
            var entry := x-.43*stem
            var wl := .014
            var sheer := high-wl
            var ring := [Vector3(entry,low,0),Vector3(entry,lerpf(low,wl,.065),w*.34),
                Vector3(entry,lerpf(low,wl,.25),w*.62),Vector3(entry,lerpf(low,wl,.57),w*.80),
                Vector3(entry,wl,w*.89),Vector3(entry+.032*stem,wl+.083*sheer,w*.908),
                Vector3(entry+.163*stem,wl+.41*sheer,w*.958),Vector3(x-.055*stem,high-.125*sheer,w*.996),
                Vector3(x-.042*stem,high-.094*sheer,w*.998),Vector3(x-.019*stem,high-.043*sheer,w),
                top,Vector3(x,high,minf(.49,absf(w))*side if x<=-1.66 else 0.)]
            # The cockpit well interrupts the deck between two frames.
            if previous:
                for j in range(1,ring.size()):
                    var paint := [COPPER,COPPER,COPPER,COPPER,IVORY,enamel,enamel,GOLD,enamel,IVORY,IVORY][j-1] as String
                    quad(previous[j-1],previous[j],ring[j],ring[j-1],paint)
                if x<=-3.52 or is_equal_approx(x,-.86):
                    quad(previous[-1],ring[-1],Vector3(x,high,0),Vector3(previous[0].x,previous[-1].y,0),IVORY)
            if absf(x)>=3.8:
                cap(ring+[Vector3(x,high,0)],enamel)
            trim.append(top+Vector3.UP*.014)
            previous=ring
        rail(trim,.03,TEAK)
        # Splayed, swept foil with a long flat grounding shoe.
        var prior := []
        for row in [[-.18,.651,-.12,1.95,.091],[-.15,.697,-.28,1.86,.086],
                    [-.09,.805,-.58,1.67,.071],[.02,FOOT,-DRAUGHT,1.43,.067]]:
            var loop := []
            for j in 20:
                var t := TAU*j/20.
                var breadth: float = sin(t)*row[4]*(1.+.32*cos(t))
                loop.append(Vector3(row[0]+cos(t)*row[3]*.5,row[2],side*(row[1]+breadth)))
            if prior: bridge(prior,loop,COPPER)
            prior=loop
        cap(prior,COPPER)
        slab(Vector3(.02,-DRAUGHT+.013,side*FOOT),Vector3(1.424,.026,.123),"76382f")
    # Rudder, exposed shaft, bronze hub and blades.
    tube(Vector3(-3.28,-.56,0),Vector3(-3.28,1.04,0),.039,SHADE)
    var root := [Vector3(-3.1,.05,-.05),Vector3(-3.64,.05,-.05),Vector3(-3.64,.05,.05),Vector3(-3.1,.05,.05)]
    var toe := [Vector3(-3.22,-.83,-.026),Vector3(-3.66,-.83,-.026),Vector3(-3.66,-.83,.026),Vector3(-3.22,-.83,.026)]
    bridge(root,toe,COPPER)
    cap(toe,COPPER)
    var hub := Vector3(-2.81,-.456,0)
    tube(Vector3(-1.61,-.269,0),hub,.021,BRIGHT)
    tube(hub-Vector3.RIGHT*.07,hub+Vector3.RIGHT*.07,.043,GOLD)
    for i in 3:
        var a := Vector3.UP.rotated(Vector3.RIGHT,i*TAU/3.)
        tube(hub,hub+a*.171,.019,GOLD,7,.044)

func cabin():
    # Crown and tumblehome. Side ports sit in the same ruled plane as the walls.
    var last := []
    for row in [[-1.66,1.22],[-1.39,1.36],[.35,1.36],[1.5,1.29],[2.04,1.025]]:
        var x: float=row[0]
        var y: float=row[1]
        var loop := []
        for p in [Vector2(.78,1.04),Vector2(y-.047,.799),Vector2(y,.719),Vector2(y+.036,0)]:
            loop.append(Vector3(x,p.x,-p.y*minf(1.,1.-maxf(0.,x-.3)*.149)))
        # Mirror the first half in reverse order.
        for j in [2,1,0]: loop.append(loop[j]*Vector3(1,1,-1))
        if last: bridge(last,loop,IVORY)
        if x==-1.66 or x==2.04: cap(loop,IVORY)
        last=loop
    for side in [-1.,1.]:
        for port in [[-1.29,-.56,1.276],[-.47,.26,1.276],[.42,1.36,1.208]]:
            for inset in [0.,.024]:
                var pane := []
                var l: float=port[0]+inset
                var r: float=port[1]-inset
                var top: float=port[2]-inset
                for p in [Vector2(l,1.026+inset),Vector2(l+.057,top),Vector2(r-.123,top),Vector2(r,1.026+inset)]:
                    var slope := .241/(.533-maxf(0.,p.x-.35)*.061)
                    var z: float = (1.04-(p.y-.78)*slope)*minf(1.,1.-maxf(0.,p.x-.3)*.149)
                    pane.append(Vector3(p.x,p.y,side*(z+.014+inset*.34)))
                cap(pane,DARK if inset==0. else GLASS)
        for x in [-1.23,-.58,.05,.62,1.15]:
            tube(Vector3(x,1.244,side*.583),Vector3(x,1.435,side*.583),.021,TEAK)
        tube(Vector3(-1.27,1.435,side*.583),Vector3(1.2,1.435,side*.583),.024,TEAK)
    slab(Vector3(1.13,1.376,0),Vector3(.505,.061,.555),BRIGHT)
    slab(Vector3(1.13,1.414,0),Vector3(.46,.02,.51),GLASS)
    slab(Vector3(-1.68,1.047,0),Vector3(.06,.48,.63),DARK)
    # Seating, lockers, teak cockpit sole and tiller.
    slab(Vector3(-2.59,.51,0),Vector3(1.92,.1,1.06),NONSKID)
    for j in range(-4,5): slab(Vector3(-2.59,.565,j*.099),Vector3(1.77,.017,.088),TEAK)
    for side in [-1.,1.]:
        slab(Vector3(-2.59,.69,side*.511),Vector3(1.89,.36,.077),IVORY)
        for j in 5:
            slab(Vector3(-2.57,.90,side*(.55+j*.076)),Vector3(1.79,.036,.068),TEAK)
        slab(Vector3(-2.54,.93,side*.933),Vector3(1.84,.19,.091),IVORY)
        var base := Vector3(-2.17,1.025,side*.933)
        tube(base,base+Vector3.UP*.128,.065,SHADE)
        tube(base+Vector3.UP*.119,base+Vector3.UP*.153,.077,BRIGHT)
    slab(Vector3(-3.51,.721,0),Vector3(.086,.375,1.03),IVORY)
    rail([Vector3(-3.28,.995,0),Vector3(-3.14,1.063,0),Vector3(-2.17,1.011,.093)],.031,TEAK)
    # Fabric sprayhood with a swept windscreen and open aft face.
    var last_arc := []
    for j in 13:
        var t := PI*j/12.
        var z := cos(t)*.84
        var y := pow(sin(t),.55)*.642
        var arc := [Vector3(-1.02,1.197,z),Vector3(-1.45,1.197+y,z),Vector3(-1.99,1.163+y,z)]
        if last_arc:
            quad(last_arc[0],last_arc[1],arc[1],arc[0],GLASS if j in [3,4,5,6,7,8,9,10] else CANVAS)
            quad(last_arc[1],last_arc[2],arc[2],arc[1],CANVAS)
            tube(last_arc[2],arc[2],.016,IVORY)
        if j in [2,6,10]: tube(arc[0],arc[1],.023,CANVAS)
        last_arc=arc

func rig():
    tube(Vector3(.58,1.37,0),MAST,.064,BRIGHT,10,.041)
    var end := Vector3(-2.71,2.117,0)
    tube(Vector3(.58,2.136,0),end,.058,BRIGHT)
    # Mainsail stowed in a canvas cover with stitched bindings.
    tube(Vector3(.55,2.269,0),end+Vector3.UP*.079,.164,CANVAS,10,.083)
    for f in [.06,.29,.53,.78,.95]:
        var knot := Vector3(.55,2.269,0).lerp(end+Vector3.UP*.079,f)
        tube(knot,knot+Vector3.RIGHT*.029,.17-.08*f,NONSKID,10)
    tube(end,MAST,.009,SHADE,4)
    # Vang, halyard cleats and mainsheet tackle.
    tube(Vector3(.48,1.45,0),Vector3(-.56,2.116,0),.024,BRIGHT)
    for i in [-1.,1.]:
        tube(end+Vector3(0,0,i*.03),Vector3(-2.95,1.066,i*.90),.011,IVORY)
        slab(Vector3(.575,1.67,i*.069),Vector3(.052,.159,.031),SHADE)
    tube(Vector3(-3.68,1.02,0),MAST,.011,SHADE,4)
    var stem := Vector3(3.685,1.177,0)
    tube(stem,MAST,.015,BRIGHT)
    tube(stem,stem.lerp(MAST,.041),.049,SHADE)
    tube(stem.lerp(MAST,.04),stem.lerp(MAST,.944),.052,CANVAS,7,.026)
    for i in 13:
        var f := .061+.068*i
        tube(stem.lerp(MAST,f),stem.lerp(MAST,f+.003),.057-.026*f,NONSKID)
    for side in [-1.,1.]:
        var tip := Vector3(.55,5.123,side*.979)
        tube(Vector3(.58,5.12,0),tip,.024,BRIGHT)
        rail([Vector3(.513,.92,side*1.21),tip,MAST],.011,SHADE)
        tube(Vector3(-.302,.887,side*1.26),Vector3(.58,5.125,0),.009,SHADE,4)
        tube(Vector3(.58,9.18,.051*side),Vector3(.403,1.423,.245*side),.009,IVORY,4)
        var last := Vector3.ZERO
        for j in [0,2,4,6,8,10,11,13]:
            var row: Array = LINES[j]
            var base := Vector3(row[0],row[3],side*(row[1]-.045))
            var top := base+Vector3.UP*.579
            tube(base,top,.016,BRIGHT)
            if j>0:
                var r := .017 if j in [2,11,13] else .009
                tube(last,top,r,BRIGHT)
                tube(last-Vector3.UP*.28,top-Vector3.UP*.28,.008,BRIGHT)
            last=top
        rail([last,Vector3(3.866,1.728,.084*side),Vector3(3.866,1.728,0)],.018,BRIGHT)
        for x in [-3.42,3.14]:
            var foot := Vector3(x,.94 if x<0 else 1.074,side*(.754 if x<0 else .317))
            slab(foot,Vector3(.07,.084,.049),SHADE)
            slab(foot+Vector3.UP*.042,Vector3(.212,.026,.05),BRIGHT)
    tube(Vector3(-3.8,1.529,-.745),Vector3(-3.8,1.529,.745),.018,BRIGHT)
    for j in 32:
        var a := Vector3(-3.842,1.326,.378)
        tube(a+Vector3.UP.rotated(Vector3.RIGHT,j*TAU/32.)*.227,
             a+Vector3.UP.rotated(Vector3.RIGHT,(j+1)*TAU/32.)*.227,
             .047,IVORY if j%8<2 else "f56727")
    # Folding ladder on the opposite quarter.
    for z in [-.588,-.221]:
        rail([Vector3(-3.74,1.,z),Vector3(-3.918,1.132,z),Vector3(-3.96,.25,z)],.018,BRIGHT)
    for j in 4:
        slab(Vector3(-3.956,.293+j*.204,-.404),Vector3(.064,.033,.39),TEAK)

func build(paint:="173f58") -> ArrayMesh:
    enamel=paint
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    hull()
    cabin()
    rig()
    st.index()
    return st.commit()
