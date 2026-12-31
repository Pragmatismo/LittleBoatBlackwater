## Aquarius offsets, shared by the shell and the moving waterline.
## Model coordinates, metres. Bow -Z, starboard +X, up +Y.
extends RefCounted

# Z, half beam at the gunwale, height, longitudinal setback under the bow.
const STATIONS = [
    [-3.78,.055,1.16,1.02],[-3.49,.43,1.1,.76],[-3.04,.76,1.02,.49],
    [-2.37,1.04,.92,.26],[-1.58,1.19,.84,.11],[-.55,1.265,.77,.03],
    [.64,1.28,.72,0.],[2.18,1.235,.68,0.],[3.23,1.135,.67,-.08],[3.50,.98,.69,-.16]
]

static func chine(st: Array,side: float) -> PackedVector3Array:
    var z: float = st[0]
    var w: float = side*st[1]
    var h: float = st[2]
    var rake: float = st[3]
    return PackedVector3Array([
        Vector3(w*.84,h,z),Vector3(w,h-.025,z),Vector3(w*1.006,h-.068,z+.036*rake),
        Vector3(w*.99,h-.166,z+.13*rake),Vector3(w*.985,h-.181,z+.14*rake),
        Vector3(w*.903,.105,z+.82*rake),Vector3(w*.874,.032,z+.90*rake),
        Vector3(w*.89,-.27,z+rake*.65),Vector3(w*.845,-.425,z+rake*.52),
        Vector3(0,-.66,z+rake*.52)])
