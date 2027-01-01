extends SceneTree

const Drive = preload("res://drive.gd")
const Water = preload("res://waterway.gd")
const Trial = preload("res://trial.gd")
var failures := 0

func verify(ok: bool, reason: String):
    if not ok:
        push_error(reason)
        failures += 1

func _initialize():
    var a := Water.new()
    var b := Drive.new()
    if "--a1" in OS.get_cmdline_user_args(): b.fit("solo",a)
    var dt := 1.0/60
    b.berth(a)
    var e := b.wh
    b.energy(1800,0.)
    verify(absf(b.wh-e-451.98)<.01,"shore charging")
    b.wh = 4000
    b.moored = false
    b.lever = 1
    var before_sun:=b.pv.generated_wh
    for i in 60*25:
        b.tick(dt,0,0,a)
    print("Full power speed through water (kn) ", b.stw*Drive.KNOTS, " / Wh used ",4000-b.wh)
    verify(b.stw>1.8 and b.stw<3,"cruising speed")
    verify(absf(4000-b.wh-3028.0*25/3600+(b.pv.generated_wh-before_sun))<.01,"energy conservation")
    var along := b.velocity.x
    b.lever = 0
    b.tick(dt,0,0,a)
    verify(b.velocity.x>0 and b.velocity.x<along,"neutral coast")
    b.lever = -.5
    for i in 60*15: b.tick(dt,0,0,a)
    verify(b.velocity.x<0,"astern")
    b.wh = 0
    b.tick(dt,0,1,a)
    verify(b.motor==0 and b.wh>=0 and b.wh<.01,"flat battery")
    b.position = Vector2(-240,22)
    b.tick(dt,0,0,a)
    verify(b.grounded,"falling tide grounding")
    a.minutes = 760
    a.advance(0)
    b.tick(dt,0,0,a)
    verify(not b.grounded,"refloat on rising tide")
    var w := Water.new()
    var d := Drive.new()
    if "--a1" in OS.get_cmdline_user_args(): d.fit("solo",w)
    d.moored = false
    d.lever = .72
    var stage := 0
    var closest := 99.0
    for i in 60*900:
        var target: Vector2 = Trial.ROUTE[stage]
        var delta := target-d.position
        if delta.length()<(8 if stage<9 else 9):
            print("Reached ",stage+1," after ",int(i/60.0)," s")
            stage += 1
            if stage==10:
                d.lever = -.55
                # Same reverse input. Time the heavier hull until it can tie up.
                for j in (360 if d.a1 else 180):
                    d.tick(dt,0,0,w)
                    if d.can_moor():
                        print("Reverse approach seconds ",(j+1)*dt)
                        break
                verify(d.can_moor(),"approach slow enough to moor")
                d.berth(w)
                var arrived := d.wh
                d.tick(60,0,0,w)
                verify(d.wh>arrived and d.velocity==Vector2.ZERO,"return and recharge")
                break
        var aim := wrapf(delta.angle()-d.angle,-PI,PI)
        var steer := clampf(4*aim-5*d.yaw,-1,1)
        w.advance(dt)
        d.tick(dt,steer,0,w)
        closest = minf(closest,d.clearance)
        if d.grounded or d.contact!="":
            print(d.position," ",d.contact)
            break
    print("Minimum clearance ",closest," / remaining Wh ",d.wh)
    verify(stage==10,"round trip")
    quit(failures)
