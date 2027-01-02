## Sparse, deterministic territories in the regional trial. No per-bird scene trees.
extends RefCounted
const Bird = preload("res://birds/bird.gd")
const WORLD_SEED := 6
const CELL := 150.
const MAX_BIRDS := 64
const STEP := .1
const NONE := Vector2.INF
var species: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://book/june.json"))
var season = preload("res://birds/season.gd").new()
var assessed := {}
var water
var centre := Vector2.ZERO
var birds: Array[Bird] = []
var active := {}
var posts := {}
var line_of_sight: Callable
var occupied: Callable
var hunting_tick: Callable
var tile := Vector2i(-999,-999)
var fraction := 0.
var clock := 0.
var tide := INF
var last_time := INF # UTC seconds, continuous across local midnight
var revisit := 0
var territories := []

func _init(channel):
    water = channel

func cell(p: Vector2) -> Vector2i:
    return Vector2i((p/CELL).round())

func add_post(p: Vector3):
    var index := cell(Vector2(p.x,p.z))
    if not posts.has(index): posts[index] = []
    posts[index].append(p)

func depth(p: Vector2) -> float:
    return water.level-water.bottom(p)

func habitat(p: Vector2, data: Dictionary, d: float) -> bool:
    var ground: float = water.level-d
    if ground>data.get("floor_max",INF) or ground<data.get("floor_min",-INF): return false
    # Greylags use water and raised grazing ground. Exclude bare drying mud.
    if data.guild=="greylag" and d<=.191 and ground<=1.25: return false
    if data.guild=="mallard" and d<.12 and ground<.72: return false
    if (data.has("vigilance") or data.guild in ["swan","lapwing","mallard","shell","curlew"]) and occupied.is_valid() and occupied.call(p):
        return false
    return not water.margin.blocks(p)

func suitable(p: Vector2, data: Dictionary) -> bool:
    var d := depth(p)
    return d>=data.min_depth and d<=data.max_depth and habitat(p,data,d)

# A few samples locate open water. Bisect across a contour for a narrow
# feeding strip, even where the intertidal zone is only a few metres wide.
func site(rng: RandomNumberGenerator, origin: Vector2, span: float, data: Dictionary, avoid: float) -> Vector2:
    var low := NONE
    var high := NONE
    for i in 24:
        var p := origin+Vector2(rng.randf_range(-span,span),rng.randf_range(-span,span))
        if low!=NONE and high!=NONE: p = low.lerp(high,.5)
        var d := depth(p)
        if d<data.min_depth: low = p
        elif d>data.max_depth: high = p
        elif p.distance_to(centre)>avoid and habitat(p,data,d):
            return p
        else:
            low = NONE
            high = NONE
    return NONE

func populate(index: Vector2i, arriving:=false):
    var rng := RandomNumberGenerator.new()
    var origin := Vector2(index)*CELL
    var resident := {}
    if arriving:
        for i in range(birds.size()-1,-1,-1):
            var b := birds[i]
            if b.home!=index: continue
            if b.dormant and b.age>=b.duration: birds.remove_at(i)
            else:
                if not resident.has(b.key): resident[b.key] = []
                resident[b.key].append(b)
    for key in species:
        var data: Dictionary = species[key]
        if data.guild in ["raptor","bankside"]: continue # larger ranges, separate budget
        rng.seed = hash([index,key,WORLD_SEED])
        var perch := Vector3.INF
        if key=="cormorant" and posts.has(index):
            for post in posts[index]:
                var q := Vector2(post.x,post.z)
                if q.distance_to(centre)>data.flush+1 and water.level<post.y-.25 and depth(q)>-.6:
                    perch = post
                    break
        var threshold := rng.randf()
        var wanted: bool = threshold<season.chance(key,data,origin) or perch!=Vector3.INF
        if resident.has(key):
            for bird in resident[key]:
                if bird.dormant: continue
                if not wanted:
                    bird.retiring = true
                else:
                    bird.plumage = season.form(key,bird.identity)
            continue
        if not wanted or birds.size()>=MAX_BIRDS: continue
        var at := site(rng,origin,CELL*.47,data,data.flush+2.)
        if at==NONE and perch==Vector3.INF: continue
        var lead: Bird
        var count := int(data.company)
        if key=="lapwing" and water.clock.date.month in [3,4,5,6]: count = 2
        if count>2: count = rng.randi_range(count/2,count)
        var placed := PackedVector2Array()
        for n in count:
            if birds.size()>=MAX_BIRDS: break
            var p := at
            if n>0:
                p = site(rng,at,5. if count>2 else 3.,data,data.flush+2.)
                if p==NONE: continue
                var crowded := false
                for other in placed:
                    if p.distance_to(other)<.85: crowded = true
                if crowded: continue
            placed.append(p)
            var b := Bird.new()
            b.home = index
            b.identity = "%d/%d/%s/%d"%[index.x,index.y,key,n]
            b.start(self,key,p,perch)
            if arriving: b.arrive(self)
            b.leader = lead
            if n==0: lead = b
            birds.append(b)
    active[index] = water.level
    assessed[index] = season.revision

func refresh_cells():
    tile = cell(centre)
    for key in active.keys():
        if maxi(absi(key.x-tile.x),absi(key.y-tile.y))>2:
            active.erase(key)
            assessed.erase(key)
    for i in range(birds.size()-1,-1,-1):
        if not active.has(birds[i].home): birds.remove_at(i)
    for r in 3:
        for x in range(-r,r+1):
            for y in range(-r,r+1):
                var key := tile+Vector2i(x,y)
                if not active.has(key): populate(key)
    territories = active.keys()

func advance(elapsed: float, observer: Vector2):
    centre = observer
    season.sample(species,water.clock.date,water.clock.sun.altitude)
    # Waiting at anchor or changing berth invalidates interpolated surfaces.
    if absf(water.level-tide)>.1 or absf(water.clock.utc-last_time)>60.:
        active.clear()
        assessed.clear()
        birds.clear()
        tile = Vector2i(-999,-999)
        fraction = 0.
    tide = water.level
    last_time = water.clock.utc
    if cell(centre)!=tile: refresh_cells()
    # Bound catch-up after a long stall, including at 12x.
    fraction += minf(elapsed,1.2)
    while fraction>=STEP:
        fraction -= STEP
        clock += STEP
        for b in birds: b.think(self,STEP)
        if hunting_tick.is_valid(): hunting_tick.call(STEP)
        # Check one territory each tick, a full sweep in 2.5 simulated seconds.
        # Resample at 12 cm of tidal change or on a new seasonal sample.
        var key: Vector2i = territories[revisit]
        revisit = (revisit+1)%territories.size()
        if assessed[key]!=season.revision or absf(water.level-active[key])>.12: populate(key,true)
