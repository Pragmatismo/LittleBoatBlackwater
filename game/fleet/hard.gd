## Same tapered concrete footprint as view/marsh.gdshader. East along the hard,
## south up the slip. Keep scattered stones, verge and marsh plants off it.
extends RefCounted
static func contains(p:Vector2) -> bool:
    if p.x<9146. or p.x>9230. or p.y<3060. or p.y>3136.: return false
    var d:=p-Vector2(9187,3100)
    var u:=.958*d.x-.287*d.y
    var v:=.287*d.x+.958*d.y
    return v>=-20. and v<=31. and absf(u-2.)<=32.-clampf((v-9.)/22.,0.,1.)*25.
