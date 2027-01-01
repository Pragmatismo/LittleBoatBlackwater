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
    var w = load("res://waterway.gd").new(false,true)
    var r = Reach.new(w)
    # The three-year March median is 360. June is unknown, August measured zero.
    var table: Array = r.species.pintail.counts
    check(table[2]==360 and table[5]==null and table[7]==0,"Survey transcription")
    var seen := {}
    var forms := {}
    var stops: Array = w.Region.BERTHS.duplicate()
    stops.append_array([Vector2(3680,2220),Vector2(4470,2860),Vector2(7600,3600)])
    for m in range(1,13):
        var summary := {}
        for d in [5,15,25]:
            w.clock.set_date(SkyTime.from_wall(SkyTime.stamp(2026,m,d)+43200))
            w.advance(0.)
            for stop in stops:
                r.advance(0.,stop)
                check(r.birds.size()<=64,"Budget")
                var ids := {}
                for b in r.birds:
                    check(not ids.has(b.identity),"Duplicate")
                    ids[b.identity] = true
                    check(b.data.months[m-1]!="0","Out of season "+b.key)
                    check(b.data.forms.has(b.plumage),"Unknown dress")
                    check(b.post==Vector3.INF and r.suitable(b.flat(),b.data),"Wrong habitat")
                    summary[b.key] = summary.get(b.key,0)+1
                    forms[b.plumage] = true
                    if m==6 and d<=15 and b.key in ["grebe","blackhead"]: check(b.plumage==b.key,"June dress")
                    if m==12 and d<=15 and b.key in ["grebe","blackhead"]: check(b.plumage==b.key+"_winter","Winter dress")
        print(m," total across 18 samples ",summary)
        seen[m] = summary
    for id in ["brent","pintail","grebe"]:
        check(seen[1].get(id,0)>seen[6].get(id,0),id+" winter increase")
    check(seen[6].has("tern") and not seen[1].has("tern"),"Summer terns")
    check(forms.has("pintail_hen") and forms.has("pintail"),"Both pintail sexes")
    for id in ["brent","pintail","grebe","blackhead"]:
        for dress in r.species[id].forms: check(forms.has(dress),"Study reachable "+dress)
    # During the changeover, stable individual thresholds give a mixed flock.
    var partial := {}
    var identities := {}
    for month in [5,8,11]:
        var date := SkyTime.civil(SkyTime.stamp(2026,month,10)+43200)
        r.season.sample(r.species,date,32.)
        for n in 100:
            var id := str(n)
            var form: String = r.season.form("blackhead",id)
            check(r.season.form("blackhead",id)==form,"Stable appearance")
            if month==5: identities[id] = form
            if month==8: partial[form] = true
            if month==11: check(form!=identities[id],"Gull changed")
    check(partial.size()==2,"Mixed plumage in August")
    var june := SkyTime.civil(SkyTime.stamp(2026,6,17))
    r.season.sample(r.species,june,-12.)
    check(r.season.weights.tern==0. and r.season.weights.shelduck>0.,"Darkness")
    w.clock.set_date(SkyTime.from_wall(SkyTime.stamp(2028,2,29)+43200))
    w.advance(0.)
    r.advance(0.,stops[0])
    check(r.season.weights.brent>.5,"Leap day")
    # Use a level patch to isolate feeding limits from changing tide and terrain.
    var patch := Patch.new()
    var sim := Reach.new(patch)
    sim.centre = Vector2(100,100)
    sim.season.sample(sim.species,w.clock.date,25.)
    for trial in [["pintail",.23],["pintail",.49],["blackhead",-.1],["blackhead",.3],
            ["brent",-.1],["brent",.24],["grebe",2.5]]:
        patch.d = trial[1]
        var bird := Bird.new()
        bird.identity = trial[0]+str(patch.d)
        bird.start(sim,trial[0],Vector2.ZERO,Vector3.INF)
        var submerged := false
        for tick in 600:
            bird.think(sim,.1)
            observations[bird.key+"/"+bird.action] = true
            if bird.action=="upend": check(patch.d>=.38,"Tipping in thin water")
            if bird.action=="graze": check(patch.d<0.,"Grazing afloat")
            if bird.key=="grebe":
                if bird.pos.y<patch.level-.5: submerged = true
                if submerged and bird.action=="swim" and bird.since_surface<.15:
                    check(bird.ring_size>1.,"Grebe splash")
                    observations.returned = true
        if bird.key=="grebe":
            sim.centre = bird.flat()-Vector2(3,0)
            bird.change("swim",4.)
            bird.since_surface = 10.
            bird.think(sim,.1)
            check(bird.action=="dive" and bird.pos.x>bird.previous.x,"Grebe evasion")
            sim.centre = Vector2(100,100)
        else:
            sim.centre = bird.flat()
            bird.think(sim,.1)
            check(bird.action=="fly","Flushing "+bird.key)
            sim.centre = Vector2(100,100)
    # Test the alert passing from a disturbed brent to a nearby follower.
    patch.d = .3
    sim.centre = Vector2(-21,0)
    var lead := Bird.new()
    lead.identity = "party/0"
    lead.start(sim,"brent",Vector2.ZERO,Vector3.INF)
    var companion := Bird.new()
    companion.identity = "party/1"
    companion.start(sim,"brent",Vector2(4,0),Vector3.INF)
    companion.leader = lead
    for i in 6:
        lead.think(sim,.1)
        companion.think(sim,.1)
    check(lead.action=="fly" and companion.action=="fly","Brent party takes flight")
    for id in ["brent","pintail","grebe","blackhead"]:
        for action in sim.species[id].verbs:
            if action!="fly": check(observations.has(id+"/"+action),id+"/"+action)
    check(observations.has("returned"),"Grebe re-emerged")
    print("Season failures ",failures)
    quit(failures)

class Patch:
    var d := 0.
    var level := 1.
    var margin = self
    func bottom(_p): return level-d
    func blocks(_p): return false
    func flow(_p): return Vector2.ZERO
