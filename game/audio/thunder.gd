## Sound travels for listener seconds even when the sky clock is accelerated.
## Keep the oldest rumbles when a second event is seen on the horizon.
extends RefCounted
const GROUP := 6
const CAP := 10
var samples := {}
var players := []
var pending := []
var active := []
var seen := {}
var time := 0.
var heard := 0

func install(mixer):
    for key in ["clap","rumble","echo"]:
        samples[key]=AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes("res://audio/"+key+".vorbis"))
    for i in CAP:
        var player := AudioStreamPlayer.new()
        player.bus=mixer.add_bus("Thunder %d"%i,mixer.outside,true)
        mixer.add_child(player)
        players.append(player)

func reset():
    for player in players: player.stop()
    active.clear()
    pending.clear()
    seen={}
    time=0.

func schedule(event: Dictionary):
    seen=event
    for i in event.arrivals.size():
        var a: Dictionary=event.arrivals[i]
        var d: float=a.metres
        var near := 1.-smoothstep(800.,4600.,d)
        var attack: bool= i==0 and near>.15
        var clip := "clap" if attack else ("rumble" if i%2==0 else "echo")
        var gain := (.62+.36*near if i==0 else .47)/(1.+d/3200.)
        var pitch := .74+.25*near+.063*sin(float(event.utc)+i*8.3)
        if attack: pitch+=.05
        pending.append({"at":time+a.delay,"point":a.point,"key":clip,
            "gain":gain*event.energy,"pitch":pitch})
    # In fast time, multiple wavefronts can be in flight together.
    pending.sort_custom(func(a,b): return a.at<b.at)

func tick(mixer,event: Dictionary,dt: float):
    time+=dt
    if not event.is_empty() and not is_same(event,seen): schedule(event)
    for i in range(active.size()-1,-1,-1):
        if not active[i].player.playing: active.remove_at(i)
    while not pending.is_empty() and pending[0].at<=time:
        var a: Dictionary=pending.pop_front()
        for player in players:
            if player.playing: continue
            player.stream=samples[a.key]
            player.pitch_scale=a.pitch
            a.player=player
            position(mixer,a)
            player.play()
            active.append(a)
            heard+=1
            break
    for a in active: position(mixer,a)

func position(mixer,a: Dictionary):
    var offset: Vector2=Vector2(a.point.x,a.point.z)-mixer.listener
    var pan: float=mixer.pan(offset)*(.82 if a.key=="clap" else .54)
    mixer.panners[a.player.bus].pan=pan
    var level: float=a.gain*(1.-.34*mixer.cabin)*mixer.levels[GROUP]*.01
    a.player.volume_db=linear_to_db(maxf(.000001,level))
