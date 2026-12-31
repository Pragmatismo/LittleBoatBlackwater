## A1 loading trial. Static solutions come from the same triangles as the mesh.
## Recalculate the skipper contribution only when their position changes.
extends "res://hull_motion.gd"

const Data = preload("res://a1_data.gd")
const PRESETS = {
    "original":"Original Aquarius",
    "solo":"A1   /   Solo",
    "party":"A1   /   Four birdwatchers, bags aft",
    "party_bags_forward":"A1   /   Move the bags forward",
    "starboard":"A1   /   Everyone to starboard",
    "second_pack":"A1   /   Second battery",
    "low_500":"A1   /   500 kg low amidships",
    "high_500":"A1   /   500 kg high amidships",
    "aft_500":"A1   /   500 kg aft",
    "party_plus_500":"A1   /   Birdwatchers plus 500 kg",
    "strip_500":"A1   /   500 kg lighter structure"
}
const RUDDER = Vector3(0,-.864,3.049)
var data: Dictionary
var skipper := Vector3.INF
var cg := Vector3.ZERO
var yaw_inertia := 0.
var wind_scale := 1.
var depth_scale := 1.
var probes := PackedVector3Array()
var names := PackedStringArray()
var draught := 0.
var limiting := "skeg"

func _init(key: String):
    data=Data.CASES[key]
    super(data.mass)
    moments=Vector3.ZERO
    centre=0.
    for i in strips.size():
        var strip := strips[i]
        strip.set_curve(data.strips[i])
        centre+=strip.x*strip.area*2.
        moments.x+=strip.area*2.
    finish_plane()
    move_skipper(Data.HELM)
    reset()

func solution(p: Vector3) -> Vector4:
    var base := Vector3i.ZERO
    var t := Vector3.ZERO
    for axis in 3:
        var grid: Array=Data.GRID[axis]
        var i := 0
        while i<grid.size()-2 and p[axis]>grid[i+1]: i+=1
        base[axis]=i
        t[axis]=clampf(inverse_lerp(grid[i],grid[i+1],p[axis]),0.,1.)
    var value := Vector4.ZERO
    for x in 2:
        for y in 2:
            var row: Array=data.samples[(base.x+x)*Data.GRID[1].size()+base.y+y]
            var scale := (t.x if x else 1.-t.x)*(t.y if y else 1.-t.y)
            for z in 2:
                var i := (base.z+z)*4
                value+=Vector4(row[i],row[i+1],row[i+2],row[i+3])*scale*(t.z if z else 1.-t.z)
    return value*.000001

func squared_arms(d: Vector3) -> Vector3:
    var q := d*d
    return Vector3(q.y+q.z,q.x+q.y,q.x+q.z)

func shoulder_height(value: Vector3) -> Vector2:
    var strip := strips[2]
    return Vector2.ONE*(value.x+value.y*(strip.x-centre))+Vector2(-strip.y,strip.y)*value.z

func move_skipper(p: Vector3):
    if skipper.is_equal_approx(p): return
    skipper=p
    var mass: float=data.mass
    var s := solution(p)
    var previous := rest
    rest=Vector3(s.x+centre*sin(s.y),s.y,s.z)
    # Keep entry velocity independent of the change of hydrostatic datum.
    if ready: last_bow+=shoulder_height(rest-previous)
    cg=data.cg+(p-Data.HELM)*(85./mass)
    # Move the skipper about the old G, then shift all axes to the new G.
    var rigid: Vector3=data.inertia+85.*(squared_arms(p-data.cg)-squared_arms(Data.HELM-data.cg))-mass*squared_arms(cg-data.cg)
    inertia=Vector3(3.35*mass,3.4*rigid.x,2.55*rigid.y)
    yaw_inertia=rigid.z
    stiffness=Vector3(moments.x*WEIGHT,moments.y*WEIGHT-mass*9.81*(cg.y+.29),mass*9.81*s.w)
    update_damping()
    var basis := Basis.from_euler(Vector3(s.y,0.,s.z))
    probes.clear()
    names.clear()
    draught=0.
    probe("skeg",basis*Data.SKEG,s.x)
    probe("rudder",basis*RUDDER,s.x)
    probe("prop",basis*(Data.HUB-Vector3.UP*.12954),s.x)
    var topsides := 0.
    var submerged := 0.
    var moment := 0.
    var prev := Vector3.ZERO
    for section in Data.SECTIONS:
        probe("keel",basis*section[0],s.x)
        for side in [-1.,1.]:
            probe("chine",basis*(section[1]*Vector3(side,1.,1.)),s.x)
        var keel: Vector3=basis*section[0]
        var end := Vector3(section[-1].y+s.x-section[-1].z*sin(s.y),maxf(0.,-keel.y-s.x),section[-1].z)
        if prev!=Vector3.ZERO:
            var span := end.z-prev.z
            topsides+=span*(end.x+prev.x)*.5
            submerged+=span*(end.y+prev.y)*.5
            moment+=span*(end.x*end.x+prev.x*prev.x+end.x*prev.x)/6.
        prev=end
    var cabin := .5*(2.93+2.09)*.69
    wind_scale=(topsides+cabin)/7.5
    wind_arm=(moment+cabin*(1.17+s.x))/(topsides+cabin)+.16
    depth_scale=submerged/1.96

func probe(label: String,v: Vector3,h: float):
    v.y+=h
    draught=maxf(draught,-v.y)
    probes.append(v)
    names.append(label)

func clearance_at(water,p: Vector2,f: Vector2,remember: bool) -> float:
    var right := Vector2(-f.y,f.x)
    var minimum := INF
    var index := 0
    for i in probes.size():
        var v := probes[i]
        var q := p-f*v.z+right*v.x
        var gap: float=water.level-water.bottom(q)+v.y
        if gap<minimum:
            minimum=gap
            index=i
    if remember: limiting=names[index]
    return minimum
