## Listener time is always wall time. Sample fast contacts at physics rate,
## then let the audio driver play the resulting envelopes at normal speed.
extends AudioStreamPlayer

const Rigging = preload("res://audio/rigging.gd")
const GROUPS := ["Overall","Wind","Water","Motor","Rain","Rigging","Thunder"]
const PREFS := "user://sound.cfg"
const VOICES := 8

var levels := [85,100,100,100,100,100,90]
var flashes := 2
var thunder := preload("res://audio/thunder.gd").new()
var beds := {}
var bank := {}
var voices := []
var rig := Rigging.new()
var rng := RandomNumberGenerator.new()
var cabin := 0.
var contact := Vector2.ZERO
var spray := Vector2.ZERO
var last_flush := Vector2.ZERO
var rising := Vector2.ZERO
var armed := true
var knock_wait := 0.
var pane_wait := 0.
var listener := Vector2.ZERO
var right := Vector2.RIGHT
var mix: StringName
var outside: StringName
var cutoff := AudioEffectLowPassFilter.new()
var buses := []
var panners := {}
var paused := false
var hits := 0
var whistle := AudioStreamPlayer.new()

func add_bus(label: String,send_to: StringName,pan:=false) -> StringName:
    var index := AudioServer.bus_count
    var id := StringName("Aquarius %d %s"%[get_instance_id(),label])
    AudioServer.add_bus()
    AudioServer.set_bus_name(index,id)
    AudioServer.set_bus_send(index,send_to)
    buses.push_front(id)
    if pan:
        var effect := AudioEffectPanner.new()
        AudioServer.add_bus_effect(index,effect)
        panners[id]=effect
    return id

func _ready():
    rng.seed=491
    mix=add_bus("Sound",&"Master")
    var limiter := AudioEffectLimiter.new()
    limiter.ceiling_db=-1.5
    limiter.threshold_db=0.
    AudioServer.add_bus_effect(AudioServer.get_bus_index(mix),limiter)
    outside=add_bus("Outside",mix)
    cutoff.cutoff_hz=18000.
    cutoff.resonance=.25
    AudioServer.add_bus_effect(AudioServer.get_bus_index(outside),cutoff)
    var drive := add_bus("Stern",mix,true)
    var wind := add_bus("Windward",outside,true)
    var harbour := add_bus("Rigging",outside,true)
    var cfg := ConfigFile.new()
    if cfg.load(PREFS)==OK:
        flashes=clampi(int(cfg.get_value("effects","lightning",2)),0,2)
        for i in GROUPS.size():
            levels[i]=clampi(int(cfg.get_value("volume",GROUPS[i],levels[i])),0,100)
    thunder.install(self)
    apply_master()
    add_bed("wind",wind,preload("res://view/wind_sound.gd").air_stream(),self)
    for key in ["lap","rush","rain","drive","screw","gust","stays","bow0","bow1","pane","mast","wood"]:
        var clip := AudioStreamOggVorbis.load_from_buffer(FileAccess.get_file_as_bytes("res://audio/"+key+".vorbis"))
        if not clip:
            push_error("Cannot read audio clip "+key)
            continue
        match key:
            "bow0","bow1","pane","mast","wood": bank[key]=clip
            _:
                clip.loop=true
                var route := outside
                match key:
                    "drive","screw": route=drive
                    "gust": route=wind
                    "rain": route=mix
                    "stays": route=harbour
                add_bed(key,route,clip)
    # Separate the pane from the hull and keep rigging from stealing either.
    for i in VOICES:
        var player := AudioStreamPlayer.new()
        player.bus=add_bus("Contact %d"%i,mix if i<4 else outside,true)
        add_child(player)
        voices.append(player)

    whistle.bus = add_bus("Birds",outside,true)
    whistle.stream = preload("res://audio/kingfisher_call.gd").make()
    add_child(whistle)
    voices.append(whistle)

func flight_calls(wildlife):
    if not wildlife: return
    for bird in wildlife.fishers:
        if bird.pipe==Vector2.INF: continue
        var delta: Vector2 = bird.pipe-listener
        bird.pipe = Vector2.INF
        var distance := delta.length()
        if distance>105. or whistle.playing: continue
        panners[whistle.bus].pan = pan(delta)
        var gain := .047*(1.-smoothstep(60.,105.,distance))/(1.+.043*distance)
        whistle.volume_db = linear_to_db(maxf(.00001,gain))
        whistle.pitch_scale = 1.+.023*sin(bird.phase)
        whistle.play()

func _exit_tree():
    thunder.reset()
    for player in voices: player.stop()
    for player in beds.values(): player.stop()
    for id in buses:
        var index := AudioServer.get_bus_index(id)
        if index>0: AudioServer.remove_bus(index)

func apply_master():
    var index := AudioServer.get_bus_index(mix)
    AudioServer.set_bus_mute(index,levels[0]==0)
    AudioServer.set_bus_volume_db(index,linear_to_db(maxf(.0001,levels[0]*.01)))

func save_levels():
    var cfg := ConfigFile.new()
    for i in GROUPS.size(): cfg.set_value("volume",GROUPS[i],levels[i])
    cfg.set_value("effects","lightning",flashes)
    if cfg.save(PREFS)!=OK: push_warning("Could not save sound levels")

func add_bed(key: String,route: StringName,clip: AudioStream,player: AudioStreamPlayer=null):
    if not player:
        player=AudioStreamPlayer.new()
        add_child(player)
    player.bus=route
    player.stream=clip
    player.volume_db=-80.
    beds[key]=player
    player.play()

func bed(key: String,group: int,gain: float,pitch: float,ease: float):
    if not beds.has(key): return
    var player: AudioStreamPlayer=beds[key]
    var amplitude := lerpf(db_to_linear(player.volume_db),gain*levels[group]*.01,ease)
    player.volume_db=linear_to_db(maxf(.00001,amplitude))
    player.pitch_scale=lerpf(player.pitch_scale,pitch,ease)
    # Let a silent decoder sleep, and wake it during the next fade-in.
    if player.stream_paused!=(amplitude<.00002): player.stream_paused=(amplitude<.00002)

func pan(delta: Vector2) -> float:
    # A small spherical source keeps the pan stable close to the listener.
    return .84*delta.dot(right)/sqrt(1.6+delta.length_squared())

func strike(key: String,delta: Vector2,gain: float,speed: float):
    if not bank.has(key): return
    var spar := key in ["mast","wood"]
    var group := 5 if spar else 2
    gain*=levels[group]*.01
    if gain<.001: return
    for i in range(4 if spar else 0,VOICES if spar else 4):
        var player: AudioStreamPlayer=voices[i]
        if player.playing: continue
        panners[player.bus].pan=pan(delta)
        player.stream=bank[key]
        player.pitch_scale=speed
        player.volume_db=linear_to_db(gain)
        player.play()
        hits+=1
        return

func reset():
    rig.clear()
    thunder.reset()
    contact=Vector2.ZERO
    spray=Vector2.ZERO
    last_flush=Vector2.ZERO
    rising=Vector2.ZERO
    armed=true
    knock_wait=0.
    pane_wait=0.
    for player in voices: player.stop()
    for player in beds.values(): player.volume_db=-80.

func sample(b,flush: Vector2):
    if b.clearance>=0.:
        for side in 2:
            var wet := smoothstep(-.18,-.015,b.hull.last_bow[side])
            contact[side]=maxf(contact[side],wet*b.hull.entry[side])
        spray=spray.max(flush-last_flush)
    last_flush=flush

func impacts(b,dt: float):
    knock_wait-=dt
    pane_wait-=dt
    var forward: Vector2=b.bow()
    var starboard := Vector2(-forward.y,forward.x)
    var bow: Vector2=b.position-listener+forward*2.52
    # Wait for the local maximum, or sound a large hit as it crosses
    # the hard-entry threshold. A single long rise gets one knock.
    var now := maxf(contact.x,contact.y)
    var last := maxf(rising.x,rising.y)
    if now<.14: armed=true
    if armed and knock_wait<=0. and (now>=.77 or (last>=.23 and last>now)):
        var peak := contact if now>last else rising
        var force := smoothstep(.21,.93,maxf(now,last))
        var side := (peak.y-peak.x)/maxf(now,last)
        var pitch := rng.randf_range(.89,1.13)-.15*force-.12*cabin
        strike("bow%d"%rng.randi_range(0,1),bow+starboard*side,(.044+.52*sqrt(force))*(1.-.15*cabin),pitch)
        knock_wait=rng.randf_range(.31,.49)
        armed=now<.14
    rising=contact
    var hit := maxf(spray.x,spray.y)
    if hit>.004 and pane_wait<=0.:
        var pane := bow-forward*1.48+starboard*(.69 if spray.y>spray.x else -.69)
        strike("pane",pane,(.13+.31*smoothstep(.005,.21,hit))*(.7+.55*cabin),rng.randf_range(.86,1.22))
        pane_wait=.29
    contact=Vector2.ZERO
    spray=Vector2.ZERO

func listen(scene,dt: float):
    if paused!=(dt<=0.):
        paused=dt<=0.
        if paused:
            for player in beds.values(): player.stream_paused=true
        for player in voices: player.stream_paused=paused
        for player in thunder.players: player.stream_paused=paused
    if paused: return
    var real_dt := dt
    dt=minf(dt,.2)
    var crew=scene.aboard
    var b=scene.launch
    var cam: Camera3D=scene.camera
    var axis := cam.global_basis.x
    right=Vector2(axis.x,axis.z).normalized()
    listener=b.position
    var shelter := 0.
    if crew.first_person():
        listener=Vector2(cam.global_position.x,cam.global_position.z)
        if not crew.topside and crew.climb_time==0.:
            shelter=1.-smoothstep(.32,1.06,crew.eye().z)
    var ease := 1.-exp(-dt*5.)
    cabin=lerpf(cabin,shelter,ease)
    cutoff.cutoff_hz=18000.*pow(.065,cabin)
    var air: Vector2=b.apparent
    var speed := air.length()
    var breeze := clampf(speed/15.,0.,1.)
    var gale := smoothstep(6.,25.,speed)
    var exposure := 1.-.74*cabin
    panners[bus].pan=.37*pan(-air)
    bed("wind",1,exposure*(.016*breeze+.25*pow(breeze,1.45)+.11*gale),.76+.48*breeze+.22*gale,ease)
    bed("gust",1,(1.-.47*cabin)*.52*gale,.82+.4*gale,ease)

    # A tied boat still hears water rushing past. A drifting one can have
    # considerable ground speed but almost no flow across the hull.
    var flow: Vector2=b.velocity-b.current
    var wet := smoothstep(-.32,-.02,b.clearance)
    var chop := smoothstep(0.,.74,scene.wind_sea.state.hs)
    var run := smoothstep(.07,2.7,flow.length())
    var water_gain := wet*(1.-.51*cabin)
    bed("lap",2,water_gain*(.14+.09*chop)*(1.-.60*run),.93+.085*chop,ease)
    bed("rush",2,water_gain*(.32*run+.23*chop),.79+.31*run+.09*chop,ease)
    impacts(b,dt)
    flight_calls(scene.wildlife)

    var stern: Vector2=b.position-listener-b.bow()*2.94
    var demand := clampf(b.motor/b.MAX_W,0.,1.)
    var revs := pow(demand,.35)
    var advance := clampf(flow.dot(b.bow())*signf(b.lever)/2.5,-1.,1.)
    var slip := clampf(revs-advance,0.,1.)
    var rpm := .43+.83*revs-.095*slip
    var near := 1.2/(1.+.12*stern.length())
    if beds.has("drive"): panners[beds.drive.bus].pan=.57*pan(stern)
    bed("drive",3,near*sqrt(demand)*(.23+.065*slip),rpm,ease)
    bed("screw",3,near*revs*(.14+.17*slip)*(1.-.28*cabin),rpm,ease)
    var rain: float=scene.squalls.rain
    bed("rain",4,rain*(.22+.15*cabin+.07*gale),1.12-.24*cabin,ease)

    thunder.tick(self,scene.storm.last,real_dt)
    rig.update(scene,self,dt)
    if beds.has("stays"):
        var wires: AudioEffectPanner=panners[beds.stays.bus]
        wires.pan=lerpf(wires.pan,rig.balance,ease)
    bed("stays",5,rig.hum*(1.-.52*cabin),.72+.53*rig.tension,ease)
