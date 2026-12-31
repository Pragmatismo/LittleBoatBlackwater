extends SceneTree
const Water = preload("res://waterway.gd")
const Craft = preload("res://drive.gd")
const Surge = preload("res://almanac/surge.gd")
const A = preload("res://almanac/sky.gd")
var errors := 0

func check(ok: bool,message: String):
    if not ok:
        errors+=1
        push_error(message)

func _initialize():
    var w := Water.new(false,true)
    var c := w.clock
    var t := c.utc
    var day: int=c.date.midnight
    var wind=w.wind
    var wx=wind.weather
    var boat := Craft.new()
    boat.moored=false
    check(absf(Surge.equilibrium(1003.25,0.,0.).x-.09945)<.0001,"Inverse barometer scale")
    check(Surge.equilibrium(1030.,0.,0.).x<0.,"Pressure sign")
    var spring := c.tide.turns(A.from_wall(day),A.from_wall(day+86400))
    var high: int=spring[1].utc
    wind.configure(0.,0.,false)
    w.advance(0.)
    check(c.turns(day)==spring and w.level==c.tide.sample(t),"Calm reference")
    # Find a marginal contour close to Osea. Use the actual bed and craft gap.
    for x in range(6200,8500,5):
        var p := Vector2(x,2550)
        if absf(boat.gap(w,p))<.07:
            boat.position=p
            break
    check(boat.position!=boat.HOME,"Mapped contour")
    var previous := 0.
    for bearing in [45.,225.]:
        wind.configure(bearing,12.,false)
        w.advance(0.)
        var height:=c.surge.height(high)
        var reading:=w.state_at(t,boat.position)
        boat.tick(0.,0.,0.,w)
        print("Wind from ",bearing," · HW ",c.sample(high)," · change ",height," · ",boat.position," clearance ",boat.clearance)
        check(reading.level==w.level and reading.current==w.flow(boat.position),"Preview equals river")
        check(absf(reading.weather_adjustment-height)<.0001 and reading.residual==null,"Contribution versus residual")
        check(boat.grounded==(bearing==225.) and absf(boat.clearance)>.08,"Opens and closes the same water")
        check(absf(c.turns(day)[1].level-spring[1].level-height)<.00001,"Calendar reset on change")
        if bearing==45.: previous=height
        else: check(previous>.18 and absf(previous+height)<.0001,"Reversing wind")
    wind.configure(45.,12.,false,t)
    check(c.surge.height(t)<0. and c.surge.height(t+36000)>0.,"Wind memory")
    wx.set_pattern(wx.GALE,308,t-10800)
    var forecast:=c.turns(day)
    print("Gale at spring HW · ",c.surge.parts(high)," · shift in seconds ",forecast[1].utc-high)
    check(c.surge.parts(t).x>.2 and forecast[1].utc!=high,"Deep low and moving crest")
    for event in forecast:
        check(absf(c.slope(event.utc))<.000001 and c.sample(event.utc)==event.level,"Extrema of combined water")
    var expected := c.sample(t+8000)
    for i in range(0,30): c.sample(t+86400*i)
    c.advance(8000.)
    check(c.sample(c.utc)==expected,"Cache eviction and fast forward")
    c.restore(t,0,0.)
    w.advance(0.)
    check(c.sample(t+8000)==expected,"Rewind")
    wx.set_pattern(wx.SURGE,308,t)
    var crest: Dictionary=c.turns(day)[1]
    print("Northerly · high water ",crest.level," · ",A.turn_time(crest.utc)," · excess ",c.surge.height(crest.utc))
    check(crest.level>spring[1].level+.4,"Sustained northerly raises high water")
    check(c.surge.height(t+14*3600)<.15,"Surge subsides")
    wx.set_pattern(wx.SURGE,308,t+10*A.DAY)
    var neap: Array=c.turns(day+10*A.DAY)
    check(neap[1].level-neap[0].level<spring[1].level-spring[0].level,"Neap distinct from spring")
    for change in [A.stamp(2026,3,29),A.stamp(2026,10,25)]:
        var last:=0
        for n in [-1,0,1]:
            var local: int=change+n*A.DAY
            for event in c.turns(local):
                check(A.civil(event.utc).midnight==local and event.utc>last,"UK day and unique turn")
                last=event.utc
    c.replay_gauge()
    var recorded:=c.state_at(c.utc,A.MALDON)
    check(recorded.weather_adjustment==null and recorded.level==c.gauge(c.utc),"No double counting")
    print("Surge failures ",errors)
    quit(errors)
