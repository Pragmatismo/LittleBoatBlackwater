## Decision and movement state only. Local X is the direction of travel.
extends RefCounted
const Vigilance = preload("res://birds/vigilance.gd")
var next_scan := 0.
var warning_delay := -1.
var alerted := false
var lifting_from := 0.
var home: Vector2i
var leader # One-way link to a companion in the same cell.
var identity: String
var key: String
var plumage: String
var retiring := false
var data: Dictionary
var rng := RandomNumberGenerator.new()
var action := ""
var age := 0.
var duration := 0.
var phase := 0.
var yaw := 0.
var last_yaw := 0.
var pos := Vector3.ZERO
var previous := Vector3.ZERO
var start_pos := Vector3.ZERO
var goal := Vector3.ZERO
var bend := Vector2.ZERO
var post := Vector3.INF
var return_to_post := false
var flight_height := 0.
var cooldown := 0.
var dormant := false
var ring := Vector3.INF
var ring_time := 99.
var ring_size := 1.
var since_surface := 99.
var afloat := false
var feeding_depth := 0.
var display_wait := 0.
var feeding_style := 0
var run_heading := 0.

func flat() -> Vector2:
    return Vector2(pos.x,pos.z)

func change(next: String, seconds: float):
    assert(data.verbs.has(next),next)
    if next=="watch" and data.has("vigilance"):
        lifting_from = smoothstep(0.,.42,minf(age,duration-age)) if action=="graze" else 0.
    action = next
    age = 0.
    duration = seconds
    start_pos = pos

func start(reach, id: String, at: Vector2, perch: Vector3):
    key = id
    data = reach.species[key]
    plumage = reach.season.form(key,identity)
    rng.seed = hash(identity)
    yaw = rng.randf_range(-PI,PI)
    phase = rng.randf_range(0.,TAU)
    pos = Vector3(at.x,reach.water.level,at.y)
    if key=="oystercatcher": feeding_style = hash([identity,"bill"])%3
    if key=="lapwing": display_wait = rng.randf_range(6.,42.)
    if data.has("vigilance"): next_scan = rng.randf_range(.8,5.)
    post = perch
    afloat = data.guild=="dabbling" and reach.depth(at)>.126
    if post!=Vector3.INF:
        pos = post+Vector3.UP*.23
        change("spread",rng.randf_range(7.,29.))
        age = rng.randf_range(1.,duration*.74)
    elif data.guild=="aerial":
        pos.y += rng.randf_range(3.5,6.)
        patrol(reach)
    else:
        pos.y = surface(reach,at)
        forage(reach)
    previous = pos
    last_yaw = yaw

# Newly uncovered habitat receives arrivals from beyond the draw radius.
func arrive(reach):
    goal = pos
    return_to_post = post!=Vector3.INF
    var offset: Vector2 = flat()-reach.centre
    var edge: Vector2 = reach.centre+Vector2.from_angle(offset.angle())*maxf(314.,offset.length()+30.)
    yaw = edge.direction_to(flat()).angle()
    last_yaw = yaw
    var distance := edge.distance_to(flat())
    pos = Vector3(edge.x,reach.water.level+12.,edge.y)
    previous = pos
    bend = Vector2.ZERO
    flight_height = 4.
    change("flypatrol" if data.guild=="aerial" else "fly",maxf(1.,distance/data.cruise))

func surface(reach, p: Vector2) -> float:
    var level: float = reach.water.level
    match data.guild:
        "shell": return reach.water.bottom(p)+.152
        "curlew": return reach.water.bottom(p)+.205
        "lapwing": return reach.water.bottom(p)+.116
        "mallard": return maxf(level+.025,reach.water.bottom(p)+.145)
        "shore": return reach.water.bottom(p)+.087
        "pasture": return reach.water.bottom(p)+.078
        "wader": return reach.water.bottom(p)+.296
        "dabbling": return maxf(level+.029,reach.water.bottom(p)+.155)
        "diver": return level-.016 if key=="grebe" else level-.035
        "pintail": return level+.021
        "swan": return level+.077
        "greylag": return maxf(level+.044,reach.water.bottom(p)+.235)
        "brent": return maxf(level+.032,reach.water.bottom(p)+.165)
        "gull": return maxf(level+.015,reach.water.bottom(p)+.119)
    return level+4.

func forage(reach):
    var d: float = reach.depth(flat())
    match data.guild:
        "shell":
            if action!="walk": change("walk",rng.randf_range(1.2,4.))
            elif rng.randf()<.26: change("peck",.55)
            elif feeding_style==0 and d<=0.: change("hammer",rng.randf_range(1.6,2.6))
            elif feeding_style==1 and d>=-.018: change("pry",1.64)
            else: change("probe",1.27)
        "curlew":
            if action not in ["walk","wade"]: change("wade" if d>.005 else "walk",rng.randf_range(1.,4.6))
            elif rng.randf()<.27: change("peck",.76)
            else: change("probe",rng.randf_range(1.5,3.6))
        "lapwing":
            if action=="run": change("peck",.6)
            elif action=="walk": change("run",rng.randf_range(.6,1.3))
            else: change("walk",rng.randf_range(1.5,4.))
        "mallard":
            if d<=.12:
                change("graze" if action=="walk" and grazing(reach,flat()) else "walk",rng.randf_range(1.6,4.))
            elif action=="swim" and d<=.56:
                change("upend" if d>=.38 else "dabble",rng.randf_range(1.6,3.6))
            elif action=="swim" and rng.randf()<.48:
                change("dabble",2.)
            else: change("swim",rng.randf_range(2.,5.))
        "shore","pasture":
            if action!="walk": change("walk",rng.randf_range(.7,2.8))
            elif key=="knot" and rng.randf()<.32: change("peck",.49)
            else: change("probe",rng.randf_range(.75,1.38))
        "wader":
            match action:
                "stalk": change("watch",rng.randf_range(1.4,5.))
                "watch":
                    if rng.randf()<.58: change("stir",rng.randf_range(1.4,3.3))
                    else: change("strike",.7)
                "stir":
                    if rng.randf()<.74: change("strike",.7)
                    else: change("watch",2.)
                _: change("stalk",rng.randf_range(2.,7.))
        "dabbling":
            if d<.21 and action!="sieve" and rng.randf()<.8:
                change("sieve",rng.randf_range(2.,6.))
            else: change("swim" if d>.126 else "wade",rng.randf_range(2.,5.))
        "pintail":
            if action!="swim": change("swim",rng.randf_range(2.,6.))
            elif d>=.38: change("upend",rng.randf_range(2.,4.5))
            else: change("dabble",rng.randf_range(1.,3.))
        "swan":
            if action=="swim" and d<=1.18 and rng.randf()<.73:
                if d>=.81: change("upend",rng.randf_range(4.5,9.))
                else: change("dabble",rng.randf_range(2.3,5.2))
            else: change("swim",rng.randf_range(4.,11.))
        "greylag":
            if d>.191: change("swim",rng.randf_range(3.,7.))
            elif grazing(reach,flat()) and (action!="graze" or rng.randf()<.53):
                change("graze",rng.randf_range(3.,7.))
            else: change("walk",rng.randf_range(1.,3.4))
        "brent":
            if d>.133:
                if action=="swim" and d<.36: change("dabble",rng.randf_range(1.5,3.))
                else: change("swim",rng.randf_range(2.,6.))
            elif grazing(reach,flat()) and action!="graze":
                change("graze",rng.randf_range(2.,5.))
            else: change("walk",rng.randf_range(2.,6.))
        "gull":
            if cooldown<=0. and action in ["swim","walk"] and rng.randf()<.31:
                depart(reach,false)
            elif d>.104: change("swim",rng.randf_range(4.,11.))
            elif d<.035 and action!="peck": change("peck",rng.randf_range(.65,1.3))
            else: change("walk",rng.randf_range(1.,4.))
        "diver":
            if action=="swim" and d>1.2:
                change("dive",rng.randf_range(4.,10.))
                splash(reach)
            elif action=="dive":
                since_surface = 0.
                splash(reach,1.6)
                change("swim",rng.randf_range(7.,13.))
            else: change("swim",rng.randf_range(4.,12.))

func grazing(reach,p: Vector2) -> bool:
    return reach.depth(p)<=.025 and reach.water.bottom(p)>(1.25 if key=="greylag" else .62)

func splash(reach, size:=1., offset:=0.):
    var p := flat()+Vector2.from_angle(yaw)*offset
    ring = Vector3(p.x,reach.water.level,p.y)
    ring_time = 0.
    ring_size = size

func patrol(reach):
    var p: Vector2 = reach.site(rng,Vector2(home)*reach.CELL,reach.CELL*.43,data,8.)
    if p==Vector2.INF: p = flat()
    var v := p-flat()
    goal = Vector3(p.x,reach.water.level+rng.randf_range(2.6,5.6),p.y)
    bend = Vector2.from_angle(yaw)*minf(22.,v.length()*.52)
    change("flypatrol",maxf(1.,v.length()/data.speed))

func depart(reach, disturbed: bool, threat:=Vector2.INF):
    var origin: Vector2 = reach.centre if threat==Vector2.INF else threat
    var destination := Vector2.INF
    return_to_post = false
    if post!=Vector3.INF and not disturbed and action=="swim":
        var q := Vector2(post.x,post.z)
        if q.distance_to(reach.centre)>data.flush+4 and post.y>reach.water.level+.3:
            destination = q
            return_to_post = true
    if threat==Vector2.INF and leader and leader.action in ["fly","bank"] and not leader.dormant:
        var near := Vector2(leader.goal.x,leader.goal.z)
        var partner: Vector2 = reach.site(rng,near,3.,data,data.flush+4.)
        if partner!=Vector2.INF and partner.distance_to(near)>.85: destination = partner
    if destination==Vector2.INF:
        for i in 4:
            destination = reach.site(rng,Vector2(home)*reach.CELL,reach.CELL*.49,data,data.flush+12.)
            if destination==Vector2.INF: continue
            if threat!=Vector2.INF and (destination-flat()).dot(flat()-origin)<0.:
                destination = Vector2.INF
                continue
            if destination.distance_to(flat())>13: break
    if destination==Vector2.INF:
        # No usable patch remains at this tide. Leave the reach in flight.
        destination = flat()+Vector2.from_angle((flat()-origin).angle())*340.
        dormant = true
    goal = post+Vector3.UP*.23 if return_to_post else Vector3(destination.x,surface(reach,destination),destination.y)
    var v := destination-flat()
    bend = Vector2.from_angle(yaw)*minf(v.length()*.38,12.)
    if disturbed: bend = (flat()-origin).normalized()*minf(v.length()*.48,21.)
    flight_height = minf(7.,v.length()*.135)
    cooldown = 18.
    var banking: bool = key=="lapwing" and reach.water.clock.date.month in [10,11,12,1,2] and v.length()>23.
    change("bank" if banking else "fly",maxf(1.4,v.length()/data.cruise))

func transit(reach,t: float):
    var from := Vector2(start_pos.x,start_pos.z)
    var to := Vector2(goal.x,goal.z)
    var p := from.lerp(to,t)+bend*(2.*t*(1.-t))
    var tangent := to-from+bend*(2.-4.*t)
    yaw = lerp_angle(yaw,tangent.angle(),.52)
    pos = Vector3(p.x,lerpf(start_pos.y,goal.y,t)+flight_height*sin(PI*t),p.y)
    pos.y = maxf(pos.y,reach.water.bottom(p)+.33)
    if t<1.: return
    if dormant: return
    if p.distance_to(reach.centre)<data.flush:
        depart(reach,true)
    elif return_to_post:
        change("perch",rng.randf_range(2.,6.))
    elif reach.suitable(p,data):
        if data.guild=="diver": splash(reach)
        forage(reach)
    else: depart(reach,false)

func fish_from_air(reach,t: float):
    var level: float = reach.water.level
    match action:
        "flypatrol":
            var p := Vector2(start_pos.x,start_pos.z).lerp(Vector2(goal.x,goal.z),t)+bend*(2.*t*(1.-t))
            var v := p-flat()
            if v.length_squared()>.0001: yaw = rotate_toward(yaw,v.angle(),.39)
            pos = Vector3(p.x,lerpf(start_pos.y,goal.y,t)+.22*sin(phase+age*2.)*sin(PI*t),p.y)
            pos.y = maxf(pos.y,reach.water.bottom(p)+2.)
            if t>=1.:
                if reach.suitable(p,data) and p.distance_to(reach.centre)>data.flush and rng.randf()<.72:
                    change("hover",rng.randf_range(1.2,3.1))
                else: patrol(reach)
        "hover":
            pos.y = start_pos.y+.08*sin(age*5.)
            if flat().distance_to(reach.centre)<data.flush: patrol(reach)
            elif t>=1.:
                if rng.randf()<.8 and reach.suitable(flat(),data): change("plunge",.8)
                else: patrol(reach)
        "plunge":
            pos.y = lerpf(start_pos.y,level-.15,t*t)
            if t>=1.:
                splash(reach)
                change("fly",1.55)
        "fly":
            var p := Vector2(start_pos.x,start_pos.z)+Vector2.from_angle(yaw)*4.*t*t
            pos = Vector3(p.x,level-.15+3.9*sin(t*1.4),p.y)
            if t>=1.: patrol(reach)

func think(reach, dt: float):
    previous = pos
    last_yaw = yaw
    age += dt
    since_surface += dt
    ring_time += dt
    if ring_time<2.5 and ring!=Vector3.INF:
        var drift: Vector2 = reach.water.flow(Vector2(ring.x,ring.z))*dt
        ring = Vector3(ring.x+drift.x,reach.water.level,ring.z+drift.y)
    cooldown -= dt
    var t := minf(age/duration,1.)
    if dormant and age>=duration+dt: return
    if retiring and not dormant and action!="dive":
        var away: Vector2 = (flat()-reach.centre).normalized()
        goal = pos+Vector3(away.x,0,away.y)*350.+Vector3.UP*9.
        return_to_post = false
        dormant = true
        bend = Vector2.ZERO
        flight_height = 3.
        change("fly",350./data.cruise)
        return
    if data.guild=="aerial" and not dormant:
        fish_from_air(reach,t)
        return
    if action in ["fly","bank"]:
        transit(reach,t)
        return
    var p := flat()
    var close: bool = p.distance_to(reach.centre)<data.flush
    if key=="lapwing":
        display_wait -= dt
        if action=="display":
            var u := TAU*t
            var offset := Vector2(17.*sin(u),10.*(1.-cos(u))).rotated(run_heading)
            var point := Vector2(start_pos.x,start_pos.z)+offset
            var h := start_pos.y+sin(PI*t)*(9.+4.*sin(2.*u))
            pos = Vector3(point.x,maxf(h,reach.water.bottom(point)+.116),point.y)
            yaw = run_heading+Vector2(17.*cos(u),10.*sin(u)).angle()
            if t>=1.:
                if reach.suitable(point,data): forage(reach)
                else: depart(reach,false)
            return
        if display_wait<=0. and not close and not leader and reach.water.clock.date.month in [3,4,5] and reach.water.clock.sun.altitude>0. and reach.suitable(p,data):
            run_heading = yaw
            display_wait = rng.randf_range(84.,180.)
            change("display",7.8)
            return
    if action in ["spread","perch"]:
        if close or (action=="spread" and t>=1.): depart(reach,close)
        elif t>=1.: change("spread",rng.randf_range(10.,32.))
        return
    if key=="grebe" and close and action=="swim" and reach.suitable(p,data):
        yaw = (p-reach.centre).angle()
        if since_surface>=7.:
            change("dive",rng.randf_range(5.,10.))
            splash(reach)
            t = 0.
        close = false
    # The nearest member can alert the party. Followers aim for suitable
    # patches around the leader's destination, each with a slight delay.
    if key in ["pintail","brent","knot","starling","greylag","swan","mallard","oystercatcher","lapwing"] and cooldown<0.:
        if close and leader and leader.action not in ["fly","bank"] and not leader.dormant:
            leader.depart(reach,true)
        if leader and leader.action in ["fly","bank"] and leader.age>.08+.055*phase:
            close = true
    if action!="dive" and (close or not reach.suitable(p,data)):
        depart(reach,close)
        return
    if data.has("vigilance"): Vigilance.tick(self,reach,dt)
    var speed: float = data.speed
    if action in ["watch","stir","strike"]: speed = 0.
    if action in ["sieve","dabble","graze"]: speed *= .26
    if action=="run": speed *= 4.
    if action in ["upend","peck","probe","hammer","pry"]: speed = 0.
    if action=="dive": speed *= 2.4
    if speed>0.:
        yaw += sin(phase+age*.84)*dt*.24
        if leader and not leader.dormant:
            var delta: Vector2 = leader.flat()-p
            if delta.length()>3.:
                yaw = rotate_toward(yaw,delta.angle(),dt*.86)
                speed *= 1.24
            elif delta.length()<.87:
                yaw = rotate_toward(yaw,(-delta).angle(),dt*2.)
        for turn in [0.,.65,-.65,1.5,-1.5,PI]:
            var next := p+Vector2.from_angle(yaw+turn)*speed*dt
            if next.distance_to(Vector2(home)*reach.CELL)>reach.CELL*.8: continue
            if reach.suitable(next,data):
                # Turn on the spot at a bank instead of snapping through 180°.
                yaw += clampf(turn,-dt*2.6,dt*2.6)
                if turn==0.: p = next
                break
    # Propulsive speed is relative to water. A planted foot stays put.
    if action in ["swim","dive","dabble","upend"] or (action=="sieve" and afloat):
        var carried: Vector2 = p+reach.water.flow(p)*dt
        if carried.distance_to(Vector2(home)*reach.CELL)<reach.CELL*.8 and reach.suitable(carried,data): p=carried
    pos = Vector3(p.x,surface(reach,p),p.y)
    var d: float = reach.depth(p)
    # Contact rings travel with the water. The egret's bill
    # reaches the water halfway through the short strike animation.
    if action=="strike" and age-dt<duration*.5 and t>=.5: splash(reach,.43,.33)
    if action=="stir" and ring_time>.7: splash(reach,.24,.05)
    if action=="swim" and ring_time>1.3 and since_surface>2.4: splash(reach,.5,-.15)
    if action=="sieve" and d>.005 and ring_time>.85: splash(reach,.32,.29)
    if action in ["dabble","upend"] and ring_time>.9: splash(reach,.36,.17)
    if key=="curlew" and action in ["walk","wade"]: action = "wade" if d>.005 else "walk"
    if key=="oystercatcher" and ((action=="hammer" and d>0.) or (action=="pry" and d<-.018)): duration = age
    if key=="mallard":
        if (d>.12)!=(action in ["swim","dabble","upend"]): duration = age
        if action=="upend" and (d<.38 or d>.56): duration = age
        if action=="graze" and not grazing(reach,p): duration = age
    elif key=="swan":
        feeding_depth = d
        if action=="upend" and (d<.81 or d>1.18): duration = age
        if action=="dabble" and d>=.81: duration = age
    else:
        if action=="upend" and d<.38: duration = age
        if action=="dabble" and d>.38: duration = age
    if data.guild in ["brent","gull","greylag"]:
        var afloat_now := d>(.133 if key=="brent" else (.191 if key=="greylag" else .104))
        if afloat_now!=(action in ["swim","dabble"]): duration = age
        if action in ["graze","watch"] and not grazing(reach,p): duration = age
    if action=="dive":
        pos.y -= clampf(d-.24,0.,1.65)*smoothstep(.32,1.,maxf(0.,minf(age,duration-age)))
    elif action=="swim" and since_surface<1.2:
        pos.y += .055*sin(PI*since_surface/1.2)
    elif data.guild=="dabbling":
        afloat = d>.126
        if action=="sieve" and d>.22: duration = age
        if action!="sieve": action = "swim" if d>.126 else "wade"
    if age>=duration:
        if post!=Vector3.INF and action=="swim" and cooldown<0. and rng.randf()<.42:
            depart(reach,false)
        else: forage(reach)
