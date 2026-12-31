extends "res://binder/plates.gd"

const NAMES := {
    "original":"Original", "strip_500":"Light shell","solo":"A1 solo",
    "party":"Bags aft","party_bags_forward":"Bags fwd","starboard":"All to stbd",
    "party_plus_500":"Party + 500","low_500":"Low centre","high_500":"High centre",
    "aft_500":"Low aft","second_pack":"Twin bank"}
const L := 87.
const R := 745.
var records: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://binder/records.json"))
var current := "original"
var comparison := 0
var pointer := Vector2(-1,-1)
var targets := []
var trial

func link(rect:Rect2,action:int) -> bool:
    targets.append([rect,action])
    return rect.has_point(pointer)

func group() -> Array:
    match comparison:
        1: return ["low_500","aft_500","high_500"]
        2: return ["party","party_bags_forward","starboard"]
        3: return ["original","solo","second_pack"]
    var keys := ["strip_500",current,"party_plus_500"]
    if current in ["strip_500","party_plus_500"]: keys[1]="solo"
    return keys

func selector(x):
    var over := link(Rect2(x,480,W,50),-1)
    box(x,480,W,50,SEA if over else BLUE)
    text(x+14,511,"C   /   "+["Load extremes","500 kg moved","Birdwatchers","Conversion"][comparison],18,CREAM,310)
    mono(x+347,511,"NEXT SET   ›",16,BRASS,160)

func turns():
    paper(L,"Hard to starboard","TR–01")
    paper(R,"What to measure","TR–02")
    var ids := group()
    var o := Vector2(L+87,465)
    var k := 19.
    box(L,154,W,443,BLUE)
    for j in range(-1,5):
        var x := o.x+j*5*k
        if x>L:
            rule(x,154,x,597,Color("517080"))
            mono(x-8,585,str(j*5),13,LIGHT)
    for j in range(-1,4):
        var y := o.y-j*5*k
        rule(L,y,L+W,y,Color("517080"))
        mono(L+6,y-4,str(j*5),13,LIGHT)
    mono(L+12,585,"E / m",14,CREAM)
    mono(L+451,182,"N",18,CREAM)
    rule(L+456,194,L+456,253,CREAM,2.)
    rule(L+456,194,L+450,210,CREAM,2.)
    rule(L+456,194,L+462,210,CREAM,2.)
    # The 5 s interval dots and the line styles expose overlapping runs.
    for i in ids.size():
        var route: Array=records.runs[ids[i]].cm
        var last := o
        for j in range(1,route.size()):
            var q := o+Vector2(route[j][0],-route[j][1])*k*.01
            if i==0 or (i==1 and j%5<3) or (i==2 and j%2==0):
                draw_line(last,q,SWATCH[i],5.-i*1.5,true)
            if j%10==0 and j<route.size()-1:
                draw_circle(q,5.-i,SWATCH[i],true,-1,true)
            last=q
    draw_circle(o,6.,CREAM)
    mono(o.x+57,o.y-8,"START",15,CREAM)
    mono(L+18,624,"BASIN GRID  /  5 m squares  /  dots every 5 s",16)
    text(L+18,652,"Centre track with skipper at helm. Hull width excluded.",16,INK,W-22)
    para(R,172,"North at 2.00 m/s. Set 72% ahead and order full right helm together. Plot the centre every half second until the heading comes round. Five metres of water, calm air, no stream or waves.",W,18,INK,257)
    box(R,269,W,142,BLUE)
    mono(R+12,295,"TRIAL             90° m     180° m    360° s",16,CREAM,W-20)
    for i in ids.size():
        var r:Dictionary=records.runs[ids[i]]
        var y := 326+33*i
        var col:Color=SWATCH[i]
        mono(R+12,y,NAMES[ids[i]],16,col,148)
        for j in 3:
            mono(R+182+110*j,y,"%.2f"%[r.advance,r.diameter,r.seconds][j],17,col,92)
    text(R,438,"90°    Advance north.      180°    Offset east (tactical diameter).",17)
    text(R,462,"360°    Elapsed seconds, even if the ends of the line miss.",17)
    selector(R)
    note(R,[
        "The heavy one keeps going north for longer, yet cuts a slightly narrower circle. I had drawn it the other way round, rather firmly, in ink.",
        "Two tracks coincide. Raising a central weight changes the roll response. Our flat-water steering calculation cannot see that height.",
        "Look at the stern instead. Moving the bags forward buys about 24 mm at the skeg. I had to put the pencil down to see the change on this plot.",
        "The extra battery makes a minute difference here. Turn to the endurance sheet and you’ll see why I still made a second cradle."][comparison])

func stopping():
    paper(L,"How much room?","TR–03")
    paper(R,"Miles per charge","TR–04")
    grid(L,154,217)
    mono(L+15,178,"DISTANCE    /    2.00 down to 0.20 m/s",15,CREAM)
    var ids := group()
    for i in ids.size():
        var s:Dictionary=records.runs[ids[i]]
        var y := 202+i*51
        mono(L+14,y+10,NAMES[ids[i]],15,SWATCH[i],123)
        for j in 2:
            var d:float=[s.coast,s.reverse][j][0]
            box(L+144,y+17*j,d*6.9,10,SWATCH[i] if j==0 else CREAM)
            mono(L+151+d*6.9,y+17*j+10,"%.2f"%d,13,CREAM,61)
    mono(L+16,358,"COLOUR   Coast      WHITE   55% astern     m",14,ICE)
    para(L,396,"Same basin, same entry speed. Throw the lever straight to its test setting. Allow extra room at the controls aboard Aquarius. It takes time to pull through neutral.",W,18,INK,469)
    selector(L)
    note(L,"I marked where to cut the motor, then carried a mug aft. The mug was at the bench and I was halfway through the biscuit before she had finished coasting.")
    var r:Dictionary=records.runs[current]
    mono(R,172,"FITTED   /   "+NAMES[current].to_upper()+"    •    FULL TO 20%",16)
    mono(R,208,"INPUT W       kn       hours       n miles",16,RED)
    for i in r.power.size():
        var row:Array=r.power[i]
        var y: int=241+42*i
        box(R,y-22,W,34,Color("e7ece2"))
        box(R,y+9,clampf(row[3]/56.,0.,1.)*W,3,SEA)
        for j in 4:
            mono(R+10+124*j,y,("%d" if j==0 else "%.2f")%row[j],18,INK,109)
    para(R,487,"Speed after 60 s from rest × estimated hours at that input. Full bank, 28 W services, no sunlight or tide. The short green rules compare estimated distance.",W,17,INK,534)
    note(R,"The river can undo this calculation. At two knots through the water against two knots of stream I could spend all morning beside the same cow.")

func ledger():
    paper(L,"The weighing book","WT–01")
    paper(R,"Alteration slip","WT–02")
    var key := current if current!="original" else "solo"
    var items:Dictionary=records.inventory.duplicate()
    var delta:Dictionary=records.changes[key]
    if delta.has("include"): items.merge(records.changes[delta.include],true)
    items.merge(delta,true)
    items.erase("include")
    mono(L,160,"BASE INVENTORY   /   A1 SOLO    •    kg",16)
    var i := 0
    for name in records.inventory:
        var y := 186+21*i
        if i%2==0: box(L,y-16,W,21,Color("e7ece2"))
        text(L+8,y,name.capitalize(),15,INK,392)
        mono(L+435,y,"%.1f"%records.inventory[name][0],15,INK,85)
        i+=1
    var h=A1.new(key)
    mono(R,163,"A1   /   "+NAMES[key].to_upper()+"    •    HELM DATUM")
    table(R,201,[["Running mass","%.1f kg"%h.data.mass],["Displaced water","%.3f m³"%(h.data.mass/1020.)],
        ["Gravity centre • x, y, z","%+.2f  %+.2f  %+.2f m"%[h.cg.x,h.cg.y,h.cg.z]],["Still draught","%.3f m"%h.draught]])
    mono(R,346,"CHANGES TO BASE    /    kg      x      y      z",15,RED)
    var n := 0
    for name in items:
        if items[name]==records.inventory.get(name): continue
        var row:Array=items[name]
        text(R,375+n*26,name.capitalize(),15,INK,204)
        mono(R+211,375+n*26,"%5.1f  %+.2f  %+.2f  %+.2f"%row,15,INK,317)
        n+=1
    if n==0: text(R,380,"Base sheet applies. Skipper included once.",18)
    text(R,519,"Metres positive to starboard, up from the old paint line and aft.",16)
    note(R,"I weighed the chain, then found the anchor still attached. The figures here are design allowances. A proper weighing is outstanding. So is getting the chain out of the bath.")
