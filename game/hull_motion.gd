## Small-motion strip model for Aquarius. Axes in this file are forward,
## starboard and up. Positive pitch raises the bow, positive roll raises
## starboard. The reference point is the centre of the still waterplane.
extends RefCounted
const Lines = preload("res://hull_lines.gd")
const WEIGHT := 1020.*9.81 # assumed estuary water, N/m³
const LIMIT := Vector3(.44,.135,.205)
const DAMPING := Vector3(.61,.59,.44)

# Each pair of adjacent hull stations encloses a strip. At any cut,
# integrate the tapered width between the two raked ends. Store the
# change of immersed volume per side relative to the painted waterline.
class Strip:
    var x: float
    var y: float
    var area: float
    var bottom: float
    var low: float
    var high: float
    var flare: float
    var areas := PackedFloat32Array()
    var integral := PackedFloat32Array()

    func set_curve(data: Array):
        x=data[0]
        y=data[1]
        areas=PackedFloat32Array(data.slice(2))
        area=areas[6]
        integral.resize(areas.size())
        integral[0]=0.
        for i in range(1,areas.size()):
            integral[i]=integral[i-1]+.05*(areas[i-1]+areas[i])

    func displaced(h: float) -> float:
        var cut := clampf(6.+10.*h,0.,12.)
        var i := mini(11,int(cut))
        var t := cut-i
        var v := integral[i]-integral[6]+.1*t*lerpf(areas[i],areas[i+1],t*.5)
        return v+maxf(0.,h-.6)*areas[12]


    func cut(a: PackedVector3Array,b: PackedVector3Array,h: float) -> Vector3:
        var i := 5
        while i<9 and h<a[i].y: i+=1
        var l := a[i].lerp(a[i-1],inverse_lerp(a[i].y,a[i-1].y,h))
        var r := b[i].lerp(b[i-1],inverse_lerp(b[i].y,b[i-1].y,h))
        var width := l.x+r.x
        var centre := (l.x+2.*r.x)/(3.*width)
        return Vector3((r.z-l.z)*width*.5,-lerpf(l.z,r.z,centre),width*.5)

    func _init(a: PackedVector3Array,b: PackedVector3Array):
        var plane := cut(a,b,0.)
        area=plane.x
        x=plane.y
        y=plane.z/sqrt(3.) # two-point Gauss rule across the beam
        bottom=a[9].y
        low=cut(a,b,a[8].y).x
        high=cut(a,b,a[7].y).x
        flare=cut(a,b,.42).x

    func volume(h: float) -> float:
        if not areas.is_empty(): return displaced(h)
        # Approximate the area curve between the keel, chines and topsides.
        # Integrating, rather than multiplying by the final area, ensures
        # the force is continuous as a chine emerges.
        if h>0.:
            var rise := minf(h,.42)
            return rise*(area+.5*(flare-area)*rise/.42)+flare*maxf(0.,h-.42)
        var fall := minf(-h,.27)
        var lost := fall*(area+.5*(high-area)*fall/.27)
        if h<-.27:
            fall=minf(-h-.27,.155)
            lost+=fall*(high+.5*(low-high)*fall/.155)
        if h<-.425:
            var depth := -.425-bottom
            fall=minf(-h-.425,depth)
            lost+=fall*low*(1.-.5*fall/depth)
        return -lost

var strips: Array[Strip] = []
var centre := 0.
var moments := Vector3.ZERO # waterplane area, second moments for pitch and roll
var wind_arm := 0.
var roll_centre := 0.
var twist_moment := 0.
var stiffness := Vector3.ZERO
var inertia := Vector3.ZERO
var damping := Vector3.ZERO
var surface := PackedVector2Array() # port, starboard
var rest := Vector3.ZERO # equilibrium at current loading
var pose := Vector3.ZERO # heave (m), pitch and roll (radians)
var rate := Vector3.ZERO
var load := Vector3.ZERO # surge N, sway N and yaw N m
var resistance := 0.
var entry := Vector2.ZERO # speed of water rising against each bow shoulder
var last_bow := Vector2.ZERO
var ready := false

func _init(mass: float):
    # Side silhouette above the water. Include the swept cabin as a
    # trapezoid, then the exposed topsides to the gunwale at each strip.
    var side_area := .5*(2.93+2.09)*.69
    var wind_moment := side_area*1.17
    var prev := Lines.chine(Lines.STATIONS[0],1.)
    for i in range(1,Lines.STATIONS.size()):
        var next := Lines.chine(Lines.STATIONS[i],1.)
        var strip := Strip.new(prev,next)
        var span := next[0].z-prev[0].z
        var h := prev[0].y
        var end := next[0].y
        side_area+=span*(h+end)*.5
        wind_moment+=span*(h*h+h*end+end*end)/6.
        strips.append(strip)
        centre+=strip.x*strip.area*2.
        moments.x+=strip.area*2.
        prev=next
    wind_arm=wind_moment/side_area+.21 # estimated depth of lateral resistance
    finish_plane()
    # Incremental buoyancy about the designed trim. The visual shell is
    # too full for a literal mass/displacement balance. See lab/waves.
    stiffness=moments*WEIGHT-Vector3(0.,1.,1.)*(mass*9.81*.28)
    inertia=mass*Vector3(3.35,3.4*1.87*1.87,2.55*.76*.76)
    update_damping()

func finish_plane():
    roll_centre=0.
    twist_moment=0.
    centre/=moments.x
    for strip in strips:
        var x := strip.x-centre
        moments.y+=2.*strip.area*x*x
        moments.z+=2.*strip.area*strip.y*strip.y
        roll_centre+=2.*strip.area*strip.y*strip.y*x
    # The fuller stern puts the centre of transverse response aft of
    # flotation. Remove that offset so uniform heel cannot steer the hull.
    roll_centre/=moments.z
    for strip in strips:
        var arm := strip.x-centre-roll_centre
        twist_moment+=2.*strip.area*strip.y*strip.y*arm*arm
    surface.resize(strips.size())
    surface.fill(Vector2.ZERO)

func update_damping():
    var product := stiffness*inertia
    damping=2.*DAMPING*Vector3(sqrt(product.x),sqrt(product.y),sqrt(product.z))

func reset():
    pose=rest
    rate=Vector3.ZERO
    load=Vector3.ZERO
    entry=Vector2.ZERO
    resistance=0.
    ready=false

func height() -> float:
    return pose.x-centre*sin(pose.y)

# Evaluate the same modes as the mesh in hull coordinates. Short chop
# averages out over each patch. We never feed our own wake back to the hull.
func sample(modes: PackedVector4Array,count: int,bow: Vector2):
    surface.fill(Vector2.ZERO)
    for j in count:
        var m := modes[j]
        var k := Vector2(m.x,m.y)
        var f := k.dot(bow)
        var s := bow.cross(k)
        var a := m.z*exp(-.060*f*f-.042*s*s)
        if a<.000003: continue
        for i in strips.size():
            var strip := strips[i]
            var phase := m.w+f*strip.x
            var side := s*strip.y
            surface[i]+=Vector2(sin(phase-side),sin(phase+side))*a

func step(dt: float,mass: float,along: float,yaw: float,wind_side: float):
    var force := Vector3.ZERO
    var wave := Vector3.ZERO
    var twist := 0.
    var shoulder := Vector2.ZERO
    var offset := pose-rest
    for i in strips.size():
        var strip := strips[i]
        var x := strip.x-centre
        var y := strip.y
        var sea := surface[i]
        var gap := sea-Vector2.ONE*(offset.x+offset.y*x)-Vector2(-y,y)*offset.z
        var port := strip.volume(gap.x)
        var starboard := strip.volume(gap.y)
        force+=Vector3(port+starboard,(port+starboard)*x,(starboard-port)*y)
        var sum := (sea.x+sea.y)*strip.area
        var split := (sea.y-sea.x)*strip.area*y
        wave+=Vector3(sum,sum*x,split)
        twist+=x*split
        if i==2: shoulder=gap

    # Pressure gradients across the footprint give horizontal response.
    # A sloping crest pushes downhill. A different transverse slope at
    # each end also imparts a turning moment, including with the motor off.
    var slope := wave/moments
    var cross_slope := (twist-roll_centre*wave.z)/twist_moment
    load=Vector3(-.62*slope.y,-.36*slope.z,-.31*cross_slope)*mass*9.81
    var trim := -.012*along
    var heel := .23*yaw-clampf(wind_side*wind_arm/stiffness.z,-.08,.08)
    var equilibrium := slope+Vector3(0.,trim,heel)
    if not ready or dt<=0. or dt>.1:
        offset=equilibrium.clamp(-LIMIT,LIMIT)
        pose=rest+offset
        rate=Vector3.ZERO
        resistance=0.
        entry=Vector2.ZERO
        var front := strips[2]
        last_bow=surface[2]-Vector2.ONE*(offset.x+offset.y*(front.x-centre))-Vector2(-front.y,front.y)*offset.z
        ready=true
        return

    entry=((shoulder-last_bow)/dt).clamp(Vector2.ZERO,Vector2.ONE*2.8)
    last_bow=shoulder
    # Dissipation from repeated entries. Forward motion raises encounter
    # frequency in head seas. The extra resistance always opposes motion.
    var drag := minf(290.,440.*entry.length_squared()*.5*absf(along))
    resistance=lerpf(resistance,drag,1.-exp(-dt/1.45))
    load.x-=signf(along)*resistance

    # Keep the nonlinear part of each strip's lift. Apply the reduced
    # rotational stiffness to the linear part for the assumed CG height.
    var extra := WEIGHT*(force-moments*(slope-offset))
    var acceleration := (stiffness*(equilibrium-offset)+extra-damping*rate)/inertia
    rate+=acceleration*dt
    pose+=rate*dt
    for axis in 3:
        if absf(pose[axis]-rest[axis])>LIMIT[axis]:
            pose[axis]=rest[axis]+signf(pose[axis]-rest[axis])*LIMIT[axis]
            rate[axis]=0.
