## The two marked patches are sightings, not waypoints. Only the printed
## sheet gets these circles. All world positions use Blackwater metres.
extends RefCounted

const SIGHTINGS = [Vector2(3390,2170),Vector2(5000,2540)]
const CENTRES = [Vector2(3419,2226),Vector2(5048,2482)]
const COLOURS = ["Coral","Yellow"]
const PAPER = Vector3(0,.94,-2.038)
const REACH = 3.55
const LIFT_TIME = .75
var hook := false
var carrying := -1
var stowed := [false,false]
var seen := false
var reading := false
var finish := false
var drift := [Vector2.ZERO,Vector2.ZERO]
var elapsed := 0.
var lift := 0.
var lift_from := Vector3.ZERO
var notice := ""
var notice_time := 0.

func replay():
    if not finish: return
    stowed.fill(false)
    drift.fill(Vector2.ZERO)
    finish = false
    hook = false
    carrying = -1
    lift = 0.
    tell("Another gust! Both hats are back on the water.")

func count() -> int:
    return int(stowed[0])+int(stowed[1])

func position(i: int) -> Vector2:
    return CENTRES[i]+drift[i]

func tick(water,dt: float,scale_factor: float):
    notice_time = maxf(0.,notice_time-dt)
    lift = maxf(0.,lift-dt)
    # Keep drifting during a search, but within a small eddy around each
    # sighting. A missed pass must never send a hat out of the sailing area.
    var seconds := dt*scale_factor
    elapsed += seconds
    for i in 2:
        if stowed[i] or i==carrying: continue
        var p := position(i)
        # Small freeboard. A little windage relative to the moving water.
        var stream: Vector2 = water.flow(p)
        var v: Vector2 = stream+(water.air(p)-stream)*.022+Vector2.from_angle(elapsed*.013+i)*.022
        var limit := maxf(19.,drift[i].length()-.32*seconds)
        var offset: Vector2 = (drift[i]+(v-drift[i]*.014)*seconds).limit_length(limit)
        # On a spring ebb, move back into the channel before the edge dries.
        # Even the deepest strip at Heybridge can dry on a large spring.
        # Never change the simulated bed to guarantee a passage.
        if water.depth(CENTRES[i])<1.48 or water.depth(p)<1.08:
            drift[i] = drift[i].move_toward(Vector2.ZERO,seconds*.20)
        elif water.depth(CENTRES[i]+offset)>1.03:
            drift[i] = offset

# Deflect a missed hat around the chine instead of letting the hull swallow
# it. Allow a short excursion beyond the eddy, then drift back naturally.
func pass_hull(craft):
    var forward: Vector2 = craft.bow()
    var side := forward.orthogonal()
    for i in 2:
        if stowed[i] or carrying==i: continue
        var delta: Vector2 = position(i)-craft.position
        if delta.length_squared()>18.: continue
        var along := delta.dot(forward)
        if along>3.84 or along< -3.67: continue
        var beam := lerpf(1.36,.22,smoothstep(1.42,3.84,along))
        var across := delta.dot(side)
        if absf(across)<beam:
            drift[i] += side*((-beam if across<0 else beam)-across)

func on_bow(crew) -> bool:
    return crew.mode==crew.WALK and crew.topside and crew.feet.y<=-2.45 and crew.climb_time==0.

func paper_in_view(crew) -> bool:
    if crew.mode!=crew.WALK or crew.topside or crew.feet.y>-.34: return false
    var ray: Vector3 = PAPER-crew.eye()
    # Hit the whole width even when leaning right over the sill.
    var gaze: Vector3 = -crew.look().z
    if gaze.z>-.25: return false
    var miss: Vector3 = gaze*(ray.z/gaze.z)-ray
    return absf(miss.x)<.36 and absf(miss.y)<.145

func plotter_in_view(crew) -> bool:
    if crew.mode!=crew.WALK or crew.binoculars or crew.climb_time>0. or crew.topside or crew.feet.y>-.21: return false
    var gaze: Vector3 = -crew.look().z
    if gaze.x<.25: return false
    var p: Vector3 = crew.eye()+gaze*((.746-crew.eye().x)/gaze.x)
    return absf(p.y-.89)<.205 and absf(p.z+1.338)<.39

func locker_in_view(crew) -> bool:
    if crew.mode!=crew.WALK or crew.climb_time>0. or not crew.opened.get("Bench",false) or crew.topside or crew.feet.y<1.08: return false
    if crew.focus()=="Bench": return true
    var gaze: Vector3 = -crew.look().z
    if gaze.y>-.2: return false
    var p: Vector3 = crew.eye()+gaze*((.535-crew.eye().y)/gaze.y)
    return absf(p.x)<1. and p.z>2.59 and p.z<3.32

# Sight along the view ray in world space. A generous capture radius around
# the brim accounts for the roll of the deck. Reject the far side of the hull.
func target(view,water) -> int:
    var crew = view.aboard
    if not on_bow(crew) or crew.binoculars or not hook or carrying>=0: return -1
    var hull: Transform3D = view.boat.global_transform
    var eye: Vector3 = hull*crew.eye()
    var gaze: Vector3 = hull.basis*(-crew.look().z)
    var grip := eye-Vector3.UP*.49
    var best := .68
    var found := -1
    for i in 2:
        if stowed[i]: continue
        var p := position(i)
        var brim := Vector3(p.x,maxf(water.level,water.bottom(p))+.08,p.y)
        var local := hull.affine_inverse()*brim
        if local.z> -2.35 or (local.z> -3.79 and absf(local.x)<.16+(local.z+3.79)*.75): continue
        if grip.distance_to(brim)>REACH: continue
        var ray := brim-eye
        if gaze.dot(ray)<=0.: continue
        var miss := ray.cross(gaze).length()
        if miss<best:
            best = miss
            found = i
    return found

func tell(words: String,seconds:=3.5):
    notice = words
    notice_time = seconds

func action(view,water) -> String:
    var crew = view.aboard
    if crew.mode!=crew.WALK or crew.binoculars or crew.climb_time>0.: return ""
    if paper_in_view(crew): return "Read the note"
    if plotter_in_view(crew): return "Inspect chart"
    if locker_in_view(crew):
        if carrying>=0: return "Stow hat"
        return "Return boathook" if hook else "Take boathook"
    if target(view,water)>=0: return "Hook hat"
    return ""

# Return true only if the mission consumed E. Ordinary furniture keeps its
# previous key bindings, including F to close the bench with the hook out.
func use(view,water) -> bool:
    var crew = view.aboard
    if crew.mode!=crew.WALK or crew.binoculars or crew.climb_time>0.: return false
    if paper_in_view(crew):
        seen = true
        reading = true
        notice_time = 0.
    elif locker_in_view(crew):
        if carrying>=0:
            stowed[carrying] = true
            carrying = -1
            lift = 0.
            tell("Both hats safe. Put the boathook back." if count()==2 else "One safe in the locker. One still afloat.")
        else:
            hook = not hook
            if hook:
                tell("Boathook ready. Climb to the bow and aim at a hat.")
            elif count()==2 and not finish:
                finish = true
                tell("Two hats rescued!  “You’ve saved the wedding photos.”   —   Dot",8.)
            else: tell("Boathook stowed")
    else:
        var pick := target(view,water)
        if pick<0: return false
        carrying = pick
        var p := position(carrying)
        lift_from = Vector3(p.x,maxf(water.level,water.bottom(p))+.07,p.y)
        lift = LIFT_TIME
        tell(COLOURS[carrying]+" hat caught! Take it to the aft locker.")
    return true

func advice(crew) -> String:
    if crew.binoculars: return ""
    if notice_time>0.: return notice
    if not seen and not hook and count()==0 and not crew.opened.get("Bench",false):
        if elapsed>24. and crew.driving(): return ""
        return "Two hats adrift    /    Read the note on the cabin windowsill"
    if carrying>=0: return COLOURS[carrying]+" hat in hand    /    Stow it under the aft bench"
    if finish: return "Boathook in hand" if hook else ""
    if count()==2: return "Both hats safe    /    Return the boathook to the aft locker"
    if not hook and locker_in_view(crew): return "Take the hook, then press F to close the locker"
    if not hook and crew.opened.get("Bench",false): return "The boathook is under the aft bench"
    if not hook: return "%d / 2 hats    /    F   Open the aft bench for the boathook"%count()
    if crew.topside and not on_bow(crew): return "Walk forward to the bow to use the hook"
    if on_bow(crew): return "%d / 2 hats    /    Aim at the brim when it’s within reach"%count()
    return "%d / 2 hats    /    Boathook in hand"%count()
