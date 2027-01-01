## Water-facing tip and direction in regional metres. Each fishing beat has
## alternatives along the same bank. These are scenery, not surveyed objects.
extends RefCounted

const BEATS := {
    "Hythe": [[Vector3(1817,2.82,2126),Vector2(-.42,1.)],
        [Vector3(1818,2.52,2149),Vector2(-.78,-.6)],
        [Vector3(1816,2.94,2101),Vector2(-.68,1.),true]],
    "Chelmer": [[Vector3(1620,2.36,1804),Vector2(-.3,1.)],
        [Vector3(1646,2.71,1821),Vector2(-.4,1.)],
        [Vector3(1666,2.95,1835),Vector2(-1.,.3)]],
    "Heybridge": [[Vector3(3263,2.56,2144),Vector2(.64,1.),true],
        [Vector3(3289,2.84,2138),Vector2(.44,1.)],
        [Vector3(3313,2.41,2135),Vector2(-.55,1.),true]],
    "Prom": [[Vector3(2511,3.23,2545),Vector2(1.,.62)],
        [Vector3(2518,3.05,2574),Vector2(1.,-.33),true]],
    "Mayland": [[Vector3(6399,2.22,6335),Vector2(-.75,1.),true],
        [Vector3(6410,2.64,6358),Vector2(-1.,-.6)],
        [Vector3(6421,2.83,6384),Vector2(-1.,-.12)]]
}

static func build(front):
    for name in BEATS:
        var tips := []
        for entry in BEATS[name]:
            var p: Vector3 = entry[0]
            var d: Vector2 = entry[1].normalized()
            var out := Vector3(d.x,0.,d.y)
            var crossbar := out.cross(Vector3.UP)
            var base := p-out*1.34
            base.y = front.v.water.bottom(Vector2(base.x,base.z))-.32
            var elbow := p-out*.40-Vector3.UP*.15
            if entry.size()>2:
                # A broken post and a short remnant of rail.
                base = p-out*.18
                base.y = front.v.water.bottom(Vector2(base.x,base.z))-.31
                front.rod(base,p-out*.16-Vector3.UP*.02,.12,"493e32")
                front.rod(p-out*.24-Vector3.UP*.046,p-Vector3.UP*.046,.071,"807361")
            else:
                # A snag. Keep the landing and dive side of the fork clear.
                var joint := base.lerp(elbow,.64)+crossbar*.21
                front.rod(base,joint,.114,"493e32")
                front.rod(joint,elbow,.069,"706351")
                front.rod(elbow,p-Vector3.UP*.02,.035,"94856e")
                var fork := joint+crossbar*.38+Vector3.UP*.44
                front.rod(joint,fork,.043,"706351")
                front.rod(fork,fork-out*.18+Vector3.UP*.24,.019,"94856e")
                front.rod(fork,fork+out*.22+crossbar*.21,.016,"94856e")
            front.rod(p-crossbar*.14-Vector3.UP*.013,p+crossbar*.13-Vector3.UP*.013,.026,"94856e")
            tips.append({"tip":p,"out":out})
        front.v.wildlife.add_beat(name,tips)
