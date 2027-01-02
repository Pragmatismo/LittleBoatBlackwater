## Shared indexed, vertex-painted geometry in metres. +X forward, +Z starboard.
extends RefCounted
var st := SurfaceTool.new()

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

