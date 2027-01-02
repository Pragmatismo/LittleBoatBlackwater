## Exercise the whole year on the regional bed and isolate tick-level transitions.
extends SceneTree
const Reach = preload("res://birds/reach.gd")
const SkyTime = preload("res://almanac/sky.gd")
const Bird = preload("res://birds/bird.gd")
var failures := 0
var observations := {}

func check(ok: bool,reason: String):
    if ok: return
    failures += 1
    if failures<10: push_error(reason)

func _initialize():
    var patch := Patch.new()
    var r := Reach.new(patch)
    r.centre = Vector2(100,100)
    r.season.sample(r.species,patch.clock.date,25.)
    for row in [
        ["curlew",-.1,0,["walk","probe","peck"]],
        ["curlew",.06,0,["wade","probe","peck"]],
        ["oystercatcher",-.1,0,["walk","hammer"]],
        ["oystercatcher",.02,1,["walk","pry"]],
        ["oystercatcher",-.1,2,["walk","probe"]],
        ["lapwing",-1.,0,["walk","run","peck","display"]],
        ["mallard",-.4,0,["walk","graze"]],
        ["mallard",.23,0,["swim","dabble"]],
        ["mallard",.46,0,["swim","upend"]]]:
        patch.d = row[1]
        var b := Bird.new()
        b.identity = row[0]+"/0"
        b.start(r,row[0],Vector2.ZERO,Vector3.INF)
        b.feeding_style = row[2]
        observations.clear()
        for i in 900:
            var old := b.pos
            b.think(r,.1)
            observations[b.action] = true
            if b.action in ["hammer","pry","probe"] and b.age>0.: check(b.pos==old,"Planted bill")
            if b.action=="display" and b.pos.y>7.: observations.high = true
        for act in row[3]: check(observations.has(act),str(row," missed ",act," ",observations))
        if b.key=="oystercatcher":
            check(observations.has("hammer")==bool(row[2]==0),"Hammer preference")
            check(observations.has("pry")==bool(row[2]==1),"Prising preference")
        if b.key=="mallard": check(observations.has("upend")==bool(patch.d>.37),"Feeding depth")
        if b.key=="lapwing": check(observations.has("high"),"Spring climb")
    patch.d = -1.
    patch.clock.date = SkyTime.civil(SkyTime.stamp(2026,12,15))
    r.season.sample(r.species,patch.clock.date,25.)
    var winter := Bird.new()
    winter.identity = "lapwing/0"
    winter.start(r,"lapwing",Vector2.ZERO,Vector3.INF)
    for i in 600:
        winter.think(r,.1)
        check(winter.action!="display","Winter display")
    patch.d = .5
    winter.think(r,.1)
    check(winter.action=="bank","Flooded feeding ground")
    var forms := {}
    for month in [1,4,7,12]:
        r.season.sample(r.species,SkyTime.civil(SkyTime.stamp(2026,month,15)),25.)
        for key in ["oystercatcher","lapwing","mallard","curlew"]:
            for n in 60: forms[r.season.form(key,key+str(n))] = true
    for form in ["curlew","lapwing","lapwing_winter","mallard","mallard_hen","mallard_eclipse","oystercatcher","oystercatcher_winter"]:
        check(forms.has(form),form)
    print("Shorebird failures ",failures)
    quit(failures)

class Patch:
    var d := 0.
    var clock := {"date":SkyTime.civil(SkyTime.stamp(2026,4,11)),"sun":{"altitude":25.}}
    var level := 1.
    var margin = self
    func bottom(_p): return level-d
    func blocks(_p): return false
    func flow(_p): return Vector2.ZERO
