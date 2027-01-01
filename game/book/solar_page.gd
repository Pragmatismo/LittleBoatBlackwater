## A read-only view of the electrical log. No sampling or advancing the boat here.
extends RefCounted
const NIGHT := Color("193744")
const GREEN := Color("89d8bc")
const GOLD := Color("f7c97d")
const GRID := Color("42606b")

func observation(pv) -> String:
    if pv.air.ray.y<=0.:
        return "The Sun is below the horizon. Leave the cabin instruments on overnight and even a quiet boat will have spent some of her store by morning."
    if pv.air.transmission<.15:
        return "Look for the shadow of a rail on deck. It may have all but vanished. Light still comes from the rest of the sky, and the panels can use it."
    if pv.shade>.025:
        return "Some of the shade is sailing with us. Look where the cabin casts its shadow, then watch the figures as the bow swings round."
    if pv.air.ray.y<.35:
        return "The Sun is low. A long gleam on the water can be dazzling while a nearly level roof catches very little of the beam."
    if pv.air.transmission<.75:
        return "Look across the mud for a patch of silver. A bright interval on the far bank may reach us in a minute, or pass us by altogether."
    return "The Sun has a clear run to the deck. Watch the little bow panels as Aquarius pitches. They face the sky at a different angle from the roof."

func draw(r):
    r.label_at(86,138,"A roof full of sunshine",39,r.INK,548)
    if not r.trial or r.trial.craft.pv.air.is_empty():
        r.prose(90,211,535,"The log begins when the panels take their first reading. Press P to see how the figures add up.")
        return
    var b=r.trial.craft
    var pv=b.pv
    var a: Dictionary=pv.air
    r.small(87,173,"SUN   %+.1f°     /     LIGHT ON A LEVEL SURFACE   ·   W/m²"%rad_to_deg(asin(a.ray.y)),16,r.RUST,547)
    r.draw_rect(Rect2(87,192,547,152),NIGHT)
    for i in 3:
        var y:=224+43*i
        var power: float=[a.clear,a.beam*maxf(0.,a.ray.y),a.diffuse][i]
        var ink: Color=[r.PAPER,GOLD,GREEN][i]
        r.small(101,y,["Clear sky*","Direct Sun","Diffuse sky"][i],17,ink)
        r.draw_rect(Rect2(224,y-14,318,14),GRID)
        if power>0.: r.draw_rect(Rect2(224,y-14,318*minf(1.,power/1100.),14),ink)
        r.small(546,y,"%.0f"%power,18,ink,78)
    r.small(89,371,"* Both kinds of light together if the sky were clear.",16,r.TEAL,543)
    r.prose(94,414,530,observation(pv),23,508)
    r.line(91,532,630,532)
    for i in 3:
        var x:=89+i*181
        r.small(x,566,["ROOF","BOW","BATTERY"][i],16,r.RUST,180)
        r.label_at(x,608,["%.0f W"%pv.roof,"%.0f W"%pv.bow,"%+.0f W"%b.net][i],29,r.INK,180)
    r.small(90,640,"The bow pair helps with the 28 W we use just to keep house.",16,r.TEAL,539)
    graph(r,pv)
    r.label_at(724,476,"In the log   ·   %d h %02d min"%[floori(pv.total_seconds/3600.),floori(pv.total_seconds/60.)%60],27,r.TEAL,544)
    for i in 3:
        var x:=724+i*182
        r.small(x,515,["SUN AVAILABLE","SUN USED","BANK CHANGE"][i],15,r.RUST,180)
        r.label_at(x,549,["%.1f Wh"%pv.generated_wh,"%.1f Wh"%pv.used_wh,"%+.1f Wh"%pv.bank_wh][i],23,r.INK,180)
    var note: String="Shore power is connected. It can fill the bank even in the dark." if b.moored else "The motor and instruments take their share. Some energy is lost in charging."
    if pv.generated_wh-pv.used_wh>.1: note="When the bank fills up, the panels can idle. Only the sunlight we could put to work counts as used."
    r.prose(732,588,528,note+" Casting off starts a fresh log.",21,641)

func graph(r,pv):
    r.label_at(722,138,"An hour of light",38,r.INK,550)
    r.draw_rect(Rect2(723,164,547,270),NIGHT)
    for i in 5:
        var y:=370-i*38
        r.small(728,y+5,str(i*100),14,r.PAPER,47)
        r.line(779,y,1247,y,GRID)
        var x:=779+117*i
        r.line(x,218,x,370,GRID)
        r.small(x-21,398,["−60","−45","−30","−15","now"][i],14,GREEN,42)
    var bins: Array=pv.trace.duplicate()
    var seconds:=fmod(pv.total_seconds,60.)
    var partial:=seconds>.00001 and seconds<59.99999999
    if partial: bins.append(pv.minute_energy/seconds)
    var count:=mini(60,bins.size())
    var title:="Available solar power   ·   watts averaged each minute"
    for j in count:
        var x:=779.+(60-count+j)*7.8
        var watts: float=bins[j-count]
        var h:=maxf(1.5,watts*.38)
        var hover:=Rect2(x,215,7.8,159).has_point(r.pointer)
        var latest:=partial and j==count-1
        r.draw_rect(Rect2(x,370.-h,6.8,h),r.PAPER if hover else (GREEN if latest else GOLD))
        if hover:
            var age:=count-1-j+(0 if partial else 1)
            title=("Minute in progress" if latest else "%d min ago"%age)+"    ·    %.1f W"%watts
    r.small(735,193,title,17,r.PAPER,523)
    r.small(735,422,"Minutes before now   ·   green marks the unfinished minute",14,GREEN,523)
