## Fictional drainage and saltmarsh relief superimposed on the lab grid.
## The same samples feed the boat, the shore mesh and shallow-water shading.
extends RefCounted

const START = Vector2(-400,-120)
const SIZE = Vector2(800,240)
const STEP = .625
const COLS = 1281
const ROWS = 385
var heights := PackedFloat32Array()
var rng := RandomNumberGenerator.new()

func _init(channel):
    rng.seed = 3817
    heights.resize(COLS*ROWS)
    heights.fill(INF)
    # Stamp the lowest invert at each confluence, working inland from the Fleet.
    for side in [-1,1]:
        var mouths := [-343,-288,-221,-197,-152,-88,-37,13,65,112,178,244,298,361]
        for x in mouths:
            var p := Vector2(x if side>0 else x+16,side*13)
            var direction := Vector2(rng.randf_range(-.45,.45),side).normalized()
            creek(p,direction,rng.randf_range(57,87),rng.randf_range(2.5,5.2),-1.02,2)
    var noise := FastNoiseLite.new()
    noise.seed = 265
    noise.frequency = .092
    noise.fractal_octaves = 3
    for j in ROWS:
        var z := START.y+j*STEP
        for i in COLS:
            var x := START.x+i*STEP
            var k := i+j*COLS
            var base: float = channel.grid_bottom(Vector2(x,z))
            # Blend out on the last 12 m. Leave the dredged fairway alone.
            var margin := minf(SIZE.x*.5-absf(x),SIZE.y*.5-absf(z))
            var weight := smoothstep(0,12,margin)*smoothstep(-1.16,-.52,base)
            if weight==0 or base>3.2:
                heights[k]=base
                continue
            var fold := noise.get_noise_2d(x*.43,z*.57)
            var ripple := noise.get_noise_2d(x*2.7,z*3.3)
            var ledge := smoothstep(.09,.24,base+.43*fold+.16*ripple)
            var h := base+.24*fold+.14*ripple+ledge*.48
            h = minf(h,heights[k]+.10*ripple)
            heights[k]=lerpf(base,h,weight*(1.-smoothstep(2.2,3.2,base)))

func creek(start: Vector2, heading: Vector2, length_m: float, width: float, bed: float, forks: int):
    var p := start
    var turn := 0.
    var side := -1 if rng.randf()<.5 else 1
    var count := ceili(length_m/STEP)
    var next := rng.randf_range(.185,.30)
    var phase := rng.randf()*TAU
    for i in count:
        var t := float(i)/count
        turn = .86*turn + rng.randf_range(-.26,.26)
        var bend := .62*sin(phase+t*length_m*.27)+turn
        var tangent := heading.rotated(bend)
        var radius := lerpf(width,.46,t)*(.97+.14*cos(t*19.+phase))
        var floor_y := bed+t*length_m*.013
        floor_y += 1.8*smoothstep(.87,1,t)
        var q := (p-START)/STEP
        var reach := ceili((radius+1.6)/STEP)
        for j in range(maxi(0,roundi(q.y)-reach),mini(ROWS,roundi(q.y)+reach+1)):
            for u in range(maxi(0,roundi(q.x)-reach),mini(COLS,roundi(q.x)+reach+1)):
                var r := Vector2(u,j).distance_to(q)*STEP
                var bank := .13*r/radius+maxf(0,r-radius)*.84
                var k := j*COLS+u
                heights[k] = minf(heights[k],floor_y+bank)
        if forks and t>=next:
            var branch := heading.rotated(side*rng.randf_range(.67,1.17))
            creek(p,branch,length_m*rng.randf_range(.32,.54),radius*.68,floor_y,forks-1)
            next += rng.randf_range(.21,.34)
            side = -side
        p += tangent*STEP

func sample(pos: Vector2) -> float:
    var q := (pos-START)/STEP
    # A coordinate just inside the east/south border can round up to the last sample.
    var cell := q.floor().min(Vector2(COLS-2,ROWS-2))
    var k := int(cell.y)*COLS+int(cell.x)
    var f := q-cell
    return lerpf(lerpf(heights[k],heights[k+1],f.x),lerpf(heights[k+COLS],heights[k+COLS+1],f.x),f.y)
