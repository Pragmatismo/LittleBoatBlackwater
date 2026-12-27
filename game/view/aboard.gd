## All positions are in Aquarius' moving frame. There is no independent body
## to drift out of the cockpit when the boat turns or the tide changes.
extends RefCounted

enum {OUTSIDE, PLAN, HELM, WALK, SEATED}
var mode := OUTSIDE
var seat := ""
var feet := Vector2.ZERO
var yaw := 0.
var pitch := 0.
var binoculars := false
var power := 4.
var opened := {}
var available := false

const LOOK_FOV = 78.
const SEATS = {
    "Helm": Vector3(.719,1.99,1.73),
    "Sofa": Vector3(-.59,1.045,-.64),
    "Bench": Vector3(0,1.628,2.996),
    "Lounger": Vector3(-.777,1.535,1.431)
}
# Aim points use the same local coordinates as the furniture. Long cushions
# have several points, so the far end is usable from the steps as well.
const TARGETS = {
    "Helm": [Vector3(.719,1.265,1.138),Vector3(.719,1.11,1.71),Vector3(.719,1.36,1.992)],
    "Lounger": [Vector3(-.77,.76,1.02),Vector3(-.77,.76,1.72)],
    "Bench": [Vector3(-.62,.815,2.91),Vector3(0,.815,2.91),Vector3(.62,.815,2.91)],
    "Sofa": [Vector3(-.59,.274,-.05),Vector3(-.59,.274,-.72),Vector3(-.59,.274,-1.36)],
    "Cupboard0": [Vector3(.46,.13,-.565)],
    "Cupboard1": [Vector3(.46,.13,.065)]
}
const NAMES = {"Helm":"Take helm", "Lounger":"Sit on lounger", "Bench":"Sit aft",
    "Sofa":"Sit on sofa bed", "Cupboard0":"forward cupboard", "Cupboard1":"aft cupboard"}

func first_person() -> bool:
    return mode in [HELM,WALK,SEATED]

func driving() -> bool:
    return mode==OUTSIDE or mode==HELM

func change(next: int):
    mode = next
    seat = "Helm" if mode==HELM else ""
    binoculars = false
    yaw = 0.
    pitch = -.218

func stand():
    feet = Vector2(0.,{"Helm":1.59,"Sofa":-.64,"Lounger":1.43,"Bench":2.36}[seat])
    change(WALK)
    pitch = -.36

func eye() -> Vector3:
    if not seat.is_empty(): return SEATS[seat]
    # Duck under the lip before stepping down into the forward cabin.
    return Vector3(feet.x,lerpf(1.216,1.974,smoothstep(.56,1.14,feet.y)),feet.y)

func look() -> Basis:
    return Basis.from_euler(Vector3(pitch,yaw,0.))

func turn(delta: Vector2):
    var gain := .0027/(power if binoculars else 1.)
    yaw = wrapf(yaw-delta.x*gain,-PI,PI)
    pitch = clampf(pitch-delta.y*gain,-1.505,1.45)

func inside(at: Vector2) -> bool:
    if at.y< -1.52 or at.y>2.48: return false
    if at.y<.89: return at.x>=-.156 and at.x<=.249
    if at.y<=2.26: return absf(at.x)<=.255
    return absf(at.x)<=.835

func walk(stick: Vector2,dt: float):
    if mode!=WALK or binoculars: return
    var shift := stick.limit_length().rotated(-yaw)*minf(dt,.1)*1.32
    if inside(feet+Vector2(shift.x,0)): feet.x += shift.x
    var ahead := feet+Vector2(0,shift.y)
    if inside(ahead):
        feet = ahead
    elif shift.y<0. and ahead.y>=-1.52:
        # Slide around the two shoulders of the narrow companionway.
        var towards := clampf(feet.x,-.156,.249) if ahead.y<.89 else clampf(feet.x,-.255,.255)
        feet.x = move_toward(feet.x,towards,absf(shift.y))

func focus() -> String:
    if mode!=WALK or binoculars: return ""
    var best := .89
    var hit := ""
    var gaze := -look().z
    for key in TARGETS:
        if (key=="Sofa" or key.begins_with("Cupboard")) != (feet.y<.64): continue
        for point in TARGETS[key]:
            var ray: Vector3 = point-eye()
            if ray.length()>1.96: continue
            var score := ray.normalized().dot(gaze)-.018*ray.length()
            if score>best:
                best = score
                hit = key
    return hit

func use(storage:=false):
    if binoculars: return
    if mode==HELM or mode==SEATED:
        if not storage: stand()
        return
    var key := focus()
    if key.is_empty(): return
    if key.begins_with("Cupboard") or (key in ["Bench","Sofa"] and (storage or opened.get(key,false))):
        opened[key] = not opened.get(key,false)
    elif not storage:
        if key=="Helm":
            change(HELM)
        else:
            change(SEATED)
            seat = key
            if key in ["Sofa","Lounger"]: yaw = -PI/2

func prompt() -> String:
    if binoculars: return "%.0f×     •     Wheel   Magnification"%power
    if mode==HELM: return "E   Leave helm"
    if mode==SEATED: return "E   Stand up"
    var key := focus()
    if key.is_empty(): return "WASD   Walk"
    var action := "Close" if opened.get(key,false) else "Open"
    if key.begins_with("Cupboard"): return "E   "+action+" "+NAMES[key]
    if opened.get(key,false): return "E   Close locker"
    return "E   "+NAMES[key]+("     F   Open locker" if key in ["Sofa","Bench"] else "")

func update(boat,camera: Camera3D,craft,dt: float):
    if not available: return
    boat.display(craft)
    boat.canopy.visible = mode!=PLAN
    for key in boat.lids:
        var pivot: Node3D = boat.lids[key]
        var open: bool = opened.get(key,false)
        if key.begins_with("Cupboard"):
            # A sliding shutter keeps the narrow aisle clear.
            pivot.scale.y = move_toward(pivot.scale.y,.065 if open else 1.,dt*3.8)
            pivot.position.y = -.246+.69*(1.-pivot.scale.y)
        elif key=="Bench":
            pivot.rotation.x = move_toward(pivot.rotation.x,1.18 if open else 0.,dt*3.8)
            pivot.position.z = 3.224-.2*sin(pivot.rotation.x)
        else:
            pivot.rotation.z = move_toward(pivot.rotation.z,1.14 if open else 0.,dt*3.8)
            pivot.position.x = -.92+.255*sin(pivot.rotation.z)
    camera.near = .035 if first_person() else .18
    camera.fov = 53.
    if mode==PLAN:
        camera.transform = boat.transform*Transform3D(Basis(Vector3.RIGHT,-PI/2),Vector3(0,9.96,-.13))
    elif first_person():
        camera.fov = rad_to_deg(2.*atan(tan(deg_to_rad(LOOK_FOV*.5))/power)) if binoculars else LOOK_FOV
        camera.transform = boat.transform*Transform3D(look(),eye())
