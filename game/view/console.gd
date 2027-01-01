extends Control

var trial
var large_chart := false
var help := false
var chart: ImageTexture
var coverage: ImageTexture
var show_survey := false
var wind_visible := false
const Wind = preload("res://wind.gd")


func toggle_survey():
    if not coverage:
        var data: PackedByteArray = trial.water.Region.unpack("coverage")
        var img := Image.create_from_data(3000,2000,false,Image.FORMAT_LA8,data)
        img.generate_mipmaps()
        coverage = ImageTexture.create_from_image(img)
    show_survey = not show_survey
    queue_redraw()

const NAVY = Color("102f38ee")
const INK = Color("fffae7")
const LIGHT = Color("afcfc8")
const MINT = Color("86e4bf")
const AMBER = Color("ffd283")
const CORAL = Color("ff9e73")
const MAP_ORIGIN = Vector2(-500,-330)
var font := ThemeDB.fallback_font

func create_chart():
    show_survey = false
    show_stream = false
    preview_minutes = 0
    arrow_key.clear()
    coverage = null
    if trial.water.regional:
        var img := Image.create_from_data(3000,2000,false,Image.FORMAT_RGB8,trial.water.Region.unpack("chart"))
        img.generate_mipmaps()
        chart = ImageTexture.create_from_image(img)
        return
    var im := Image.create(350,175,false,Image.FORMAT_RGB8)
    for y in 175:
        for x in 350:
            var h: float = trial.water.bottom(MAP_ORIGIN+Vector2(x,y)*4)
            im.set_pixel(x,y,Color("91a575") if h>1.2 else Color("c0ae84") if h>-.35 else Color("4c898c") if h>-1.3 else Color("215665"))
    chart = ImageTexture.create_from_image(im)

func card(x,y,w,h,col:=NAVY):
    var style := StyleBoxFlat.new()
    style.set_corner_radius_all(12)
    style.bg_color = col
    draw_style_box(style,Rect2(x,y,w,h))

func txt(x,y,s,pt:=16,col:=INK,align:=HORIZONTAL_ALIGNMENT_LEFT,w:=-1.0):
    draw_string(font,Vector2(x,y),s,align,w,pt,col)

func middle(y,s,pt:=16,col:=INK):
    txt(0,y,s,pt,col,HORIZONTAL_ALIGNMENT_CENTER,size.x)

func chart_draw(x: float,y: float,w: float):
    if trial.water.regional:
        regional_chart(Vector2(x,y),w)
        return
    var factor := w/1400.0
    var origin := Vector2(x,y)
    card(x-8,y-8,w+16,w/2+16)
    draw_texture_rect(chart,Rect2(x,y,w,w*.5),false)
    var last := Vector2.ZERO
    for dot in trial.track:
        var p: Vector2 = origin+(dot-MAP_ORIGIN)*factor
        if last!=Vector2.ZERO: draw_line(last,p,Color("bbe8dc"),1.7)
        last = p
    for i in trial.route.size():
        if i>=5 and i<9 and i!=trial.gate: continue
        var p: Vector2 = origin+(trial.route[i]-MAP_ORIGIN)*factor
        draw_circle(p,5 if large_chart else 3,AMBER if i==trial.gate else LIGHT)
        if i==trial.gate: draw_arc(p,9,0,TAU,24,AMBER,1.5)
        if large_chart: txt(p.x-8,p.y-14,"Home" if i==9 else str(1+mini(i,8-i)),15)
    if large_chart and trial.water.maldon:
        for site in [[-367,-120,"Hythe Quay"],[-354,-36,"St Mary’s"],[-165,82,"Marine Lake"],[48,76,"Promenade Park"],[237,130,"Yacht club"],[250,69,"Byrhtnoth"]]:
            var at := origin+(Vector2(site[0],site[1])-MAP_ORIGIN)*factor
            var span := font.get_string_size(site[2],HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+18
            card(at.x-span*.5,at.y-11,span,23)
            txt(at.x-82,at.y+5,site[2],14,INK,HORIZONTAL_ALIGNMENT_CENTER,164)
    var pos: Vector2 = origin+(trial.craft.position-MAP_ORIGIN)*factor
    var v: Vector2 = trial.craft.bow()
    draw_circle(pos,10,NAVY)
    draw_colored_polygon(PackedVector2Array([pos+v*10,pos-v*6+v.orthogonal()*5,pos-v*6-v.orthogonal()*5]),INK)
    txt(x+8,y+20,"N ↑",13)
    if large_chart: txt(x+15,y+w/2-13,("MALDON" if trial.water.maldon else "TOLLESBURY FLEET")+"      /      Bed relief     •     1.4 km across     •     Simulation only",15)

func deck_notes():
    var cam: Camera3D = trial.view.camera
    var hull: Node3D = trial.view.boat
    card(24,23,231,68)
    txt(43,51,"A Q U A R I U S",18,AMBER)
    txt(43,74,"Deck plan    /    Bow up",15)
    for item in [
        [-.28,1.03,-2.86,"Foredeck solar"],
        [-.61,.26,-.89,"Sofa bed  ·  locker"],
        [.705,.56,.01,"Cupboards"],
        [.78,.97,-.56,"Screen  ·  book"],
        [-.08,.56,-1.84,"Electronics bay"],
        [.62,.52,-1.335,"Chart + laptop"],
        [.71,1.41,1.13,"Helm"],
        [-.77,.74,1.53,"Lounger  ·  locker"],
        [.47,.79,2.98,"Aft seat  ·  boathook" if trial.kit and not trial.errand.hook else "Aft seat  ·  locker"]
    ]:
        var p := cam.unproject_position(hull.global_transform*Vector3(item[0],item[1],item[2]))
        var left: bool = item[0]<0
        var x := size.x*.5+(-319 if left else 146)
        var end := Vector2(x+(173 if left else 0),p.y)
        draw_line(p,end,NAVY,3.,true)
        draw_line(p,end,AMBER,1.4,true)
        draw_circle(p,4.,NAVY)
        draw_circle(p,2.4,AMBER)
        card(x,p.y-16,173,32)
        txt(x,p.y+5,item[3],15,INK,HORIZONTAL_ALIGNMENT_CENTER,173)
    card(24,size.y-102,240,78)
    txt(42,size.y-76,"L   Outside     Tab   Helm",16,MINT)
    txt(42,size.y-47,"P   Pause     X   Cut power",15)

func onboard():
    var crew = trial.view.aboard
    var b = trial.craft
    var centre := size*.5
    var spot: String = trial.water.margin.area(b.position) if trial.water.regional else ("Maldon" if trial.water.maldon else "Fleet")
    var interaction: String = trial.errand.action(trial.view,trial.water) if trial.kit else ""
    if trial.binder.in_view(crew): interaction = "Read Guide to Aquarius"
    if trial.companion.in_view(crew): interaction = "Read the Blackwater companion"
    if trial.pad and trial.pad.in_view(crew): interaction = "Read the daily calendar"
    var status := "Helm" if crew.driving() else "Aboard"
    if crew.binoculars:
        # Binocular field stop with a thin central reticle.
        var radius := size.y*.457
        draw_arc(centre,radius+size.x*.5,0,TAU,144,Color("081719f8"),size.x,true)
        draw_arc(centre,radius,0,TAU,144,Color("425455"),3.,true)
        var ray: Vector3 = -trial.view.camera.global_basis.z
        var bearing := posmod(roundi(rad_to_deg(atan2(ray.x,-ray.z))),360)
        var high := ray.y>.06
        var half := 78 if high else 37
        card(centre.x-half,size.y*.13-21,half*2,27)
        var elevation := "   /   %+.1f°"%rad_to_deg(asin(clampf(ray.y,-1.,1.))) if high else ""
        middle(size.y*.13,"%03d°"%bearing+elevation,18,INK)
        for side in [-1,1]:
            draw_line(centre+Vector2(side*5,0),centre+Vector2(side*31,0),NAVY,1.)
        var birds = trial.view.wildlife
        if birds and not birds.sighting.is_empty():
            var note: Dictionary = birds.sighting
            var caption := "%s   ·   %s" % [note.name,note.caption]
            var detail := "%s    /    Companion p. %d" % [note.place,note.page]
            if note.dress!="Adult": detail = note.dress+"    /    "+detail
            var w := maxf(font.get_string_size(caption,0,-1,18).x,font.get_string_size(detail,0,-1,14).x)+46.
            var y := minf(size.y*.76,size.y-135.)
            card(centre.x-w*.5,y,w,60)
            middle(y+24,caption,18,INK)
            middle(y+46,detail,14,MINT)
        elif birds and not birds.surface_hint.is_empty():
            var y := minf(size.y*.79,size.y-118.)
            card(centre.x-154,y-24,308,36)
            middle(y, birds.surface_hint,17,MINT)
        elif crew.topside or crew.eye().z>.95:
            var sky_name: String = trial.view.watch.identify(ray,crew.power)
            if not sky_name.is_empty():
                var width := font.get_string_size(sky_name,0,-1,18).x+48.
                var baseline := minf(size.y*.79,size.y-118.)
                card(centre.x-width*.5,baseline-24,width,36)
                middle(baseline,sky_name,18,INK)
    elif not crew.driving():
        draw_circle(centre,4,NAVY)
        draw_circle(centre,2.3,MINT if crew.focus()!="" or interaction!="" else INK)
    var warning := ""
    if b.grounded: warning = "Grounded"
    elif b.contact!="": warning = b.contact
    elif not b.moored and b.clearance<.35: warning = "Shallows"
    elif not b.moored and b.wh<1.: warning = "Battery empty"
    var line := "Moored" if b.moored else "%.1f kn    %03d°    %+.0f%%" % [b.velocity.length()*b.KNOTS,roundi(rad_to_deg(b.angle)+450)%360,b.lever*100]
    card(20,18,324,69)
    txt(37,45,spot,16)
    txt(37,70,"%s    •    %s    •    %d×"%[status,line,trial.time_scale],14,MINT)
    card(size.x-239,18,219,69)
    txt(size.x-222,45,"%.2f m under %s"%[b.clearance,b.point_name()],16,CORAL if warning!="" else INK)
    txt(size.x-222,70,warning if warning!="" else "Battery   %.0f%%"%(100.*b.wh/b.capacity),15,AMBER if warning!="" else MINT)
    var controls := "Q   Helm     X   Cut power" if not crew.driving() else ("Space   Cast off" if b.moored else "WASD   Drive     X   Cut power")
    if crew.driving() and not b.moored and trial.nearby_berth()>=0: controls = "Space   Tie up"
    var message: String = crew.prompt()+"      /      "+controls+"      /      Tab   Outside"
    if crew.mode==crew.WALK and not crew.binoculars:
        message = crew.prompt()
        if interaction!="":
            message = "E   "+interaction
            if trial.errand.locker_in_view(crew): message += "    F   Close locker"
            if interaction=="Hook hat": draw_arc(centre,14,0,TAU,32,MINT,2.,true)
        if crew.can_climb() and interaction=="": message += "    /    Space   "+("Climb down" if crew.topside else "Climb roof")
        if crew.climb_time==0.: message += "    /    Ctrl   "+("Stand" if crew.crouched else "Crouch")
        message += "    /    "+controls
    elif not crew.binoculars: message+="      /      Hold RMB   Binoculars"
    if trial.kit:
        var hint: String = trial.errand.advice(crew)
        if hint!="":
            var width := font.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+38.
            var hint_y := 94 if centre.x-width*.5<352 else 20
            card(centre.x-width*.5,hint_y,width,38)
            middle(hint_y+25,hint,15,AMBER)
    var span := font.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,15).x+44.
    card(centre.x-span*.5,size.y-61,span,39)
    middle(size.y-35,message,15,INK)

# Optional repeater. The chart and existing helm show grid bearings.
# This panel compares everything in true bearings on a bow-up dial.
func wind_panel(b,w):
    var site: Vector2 = Wind.SkyTime.lat_lon(b.position) if w.regional else Wind.SkyTime.MALDON
    var y := 149. if trial.view.aboard.first_person() else 123.
    var centre := Vector2(83,y+68)
    card(22,y,332,321 if b.a1 else 260)
    if b.a1:
        draw_line(Vector2(39,y+260),Vector2(337,y+260),LIGHT,1.)
        txt(44,y+281,"A1    ·    %.0f kg    ·    %.3f m draught"%[b.mass,b.a1.draught],14,MINT)
        txt(44,y+304,"Still water    ·    %+.2f° trim    ·    %+.2f° heel"%[
            rad_to_deg(b.hull.rest.y),-rad_to_deg(b.hull.rest.z)],13,LIGHT)
    draw_arc(centre,46,0,TAU,60,LIGHT,1.3,true)
    for i in 12:
        var unit := Vector2.from_angle(i*TAU/12.)
        draw_line(centre+unit*39,centre+unit*45,LIGHT,1.5,true)
    draw_colored_polygon(PackedVector2Array([centre+Vector2(0,-21),centre+Vector2(7,15),centre+Vector2(-7,15)]),INK)
    var heading: Vector2 = b.bow()
    for i in 2:
        var air: Vector2 = b.air if i==0 else b.apparent
        if air.length()<.05: continue
        var d := Vector2.UP.rotated(heading.angle_to(-air))
        var ink := AMBER if i==0 else MINT
        var edge := centre+d*(52. if i==0 else 37.)
        draw_colored_polygon(PackedVector2Array([edge+d.orthogonal()*5.,edge-d.orthogonal()*5.,edge-d*11.]),ink)
    txt(146,y+24,"WIND FROM   /   TRUE",12,INK)
    txt(146,y+48,"Local",14,AMBER)
    txt(146,y+72,"Aboard",14,MINT)
    txt(206,y+48,Wind.reading(b.air,site),14,AMBER)
    txt(206,y+72,Wind.reading(b.apparent,site),14,MINT)
    var cog := "%03d°T"%Wind.bearing(b.velocity,site) if b.velocity.length()>.05 else "—"
    txt(146,y+97,"Bow %03d°T   Track %s"%[Wind.bearing(heading,site),cog],14,INK)
    var slip = b.leeway()
    var drift := "—" if slip==null else ("%.1f°"%absf(slip))+(" port" if slip<-.05 else " starboard" if slip>.05 else "")
    txt(44,y+136,"I   Hide",13,LIGHT)
    txt(146,y+126,"Leeway   "+drift,15,LIGHT)
    var sea: Dictionary=trial.view.wind_sea.state
    draw_line(Vector2(39,y+149),Vector2(337,y+149),LIGHT,1.)
    # The dial uses travel direction. Name the side the waves arrive from.
    var encounter := "Calm"
    if sea.hs>=.005:
        var sector := roundi(heading.angle_to(-sea.towards)*4./PI)
        encounter=["Head sea","Starboard bow","Starboard beam","Starboard quarter",
            "Following sea","Port quarter","Port beam","Port bow"][posmod(sector,8)]
    if b.grounded or b.clearance<0.: encounter="On the bed"
    draw_line(Vector2(39,y+223),Vector2(337,y+223),LIGHT,1.)
    txt(44,y+246,encounter,13,AMBER)
    var pitch := roundi(rad_to_deg(b.hull.pose.y))
    var roll := roundi(rad_to_deg(b.hull.pose.z))
    txt(177,y+246,"Pitch %s°"%("%+d"%pitch if pitch else "0"),13,INK)
    var lower := " P" if roll>0 else (" S" if roll<0 else "")
    txt(261,y+246,"Heel %d°%s"%[absi(roll),lower],13,INK)
    if sea.hs<.005:
        txt(44,y+178,"WIND SEA    /    "+("Exposed bed" if sea.depth<=.05 else "Below 1 cm"),14,LIGHT)
        return
    txt(44,y+170,"WAVES TO   %03d°T       Fetch %.2f km"%[Wind.bearing(sea.towards,site),sea.fetch*.001],14,MINT)
    txt(44,y+192,"Hs %.2f m     Period %.1f s     Length %.1f m"%[sea.hs,sea.period,sea.length],14,INK)
    var relation := "Weak along-wave stream"
    if absf(sea.along)>.06:
        relation="Opposing stream" if sea.along<0. else "Following stream"
    txt(44,y+213,"%s   %.2f kn"%[relation,absf(sea.along)*Wind.KNOTS],13,LIGHT)

func loading_trial():
    var b = trial.craft
    var choices: Dictionary=b.A1.PRESETS
    var h := minf(526.,size.y-24.)
    var y := (size.y-h)*.5
    var x := size.x*.5-284.
    var row := (h-168.)/choices.size()
    draw_rect(Rect2(Vector2.ZERO,size),Color("091b2288"))
    card(x-24,y,616,h)
    txt(x,y+33,"AQUARIUS     /     Loading trials",21,INK)
    txt(x+369,y+32,"DRAUGHT       MASS",13,MINT)
    txt(x,y+60,"Now    ·    %.2f m under %s    ·    %+.1f° trim    ·    %+.1f° heel"%[
        b.clearance,b.point_name(),rad_to_deg(b.hull.pose.y),-rad_to_deg(b.hull.pose.z)],15,MINT)
    for i in choices.size():
        var key: String=choices.keys()[i]
        var weight: float=b.MASS if key=="original" else b.A1.Data.CASES[key].mass
        var selected: bool=i==trial.selection
        var line := y+81.+row*i
        if selected: draw_rect(Rect2(x-7,line-4.,580,row),Color("295457"))
        var ink := AMBER if selected else INK
        txt(x,line+row*.55,("›   " if selected else "    ")+choices[key],16,ink)
        var draft: float=b.DRAUGHT if key=="original" else b.A1.Data.CASES[key].draft
        txt(x+377,line+row*.55,"%.3f"%draft,15,ink)
        if key==b.profile: draw_circle(Vector2(x+552,line+row*.55-5.),4.,MINT)
        txt(x+461,line+row*.55,"%.1f"%weight,15,ink)
    middle(y+h-60,"Metres and kg at the helm in still water. Guests are test weights.",14,MINT)
    middle(y+h-27,"↑  ↓   Choose        Enter   Apply        Esc   Keep sailing",16,INK)

func _draw():
    if not chart: return
    if trial.choosing:
        loading_trial()
        return
    var b = trial.craft
    var a = trial.water
    if trial.pad and trial.pad.reading:
        var width := minf(size.x-68,(size.y-108)*660./840.)
        var page := Vector2(width,width*840./660.)
        draw_rect(Rect2(Vector2.ZERO,size),Color("0a1f27da"))
        draw_texture_rect(trial.pad.page.get_texture(),Rect2((size-page)*.5,page),false)
        middle(size.y-24,"E   Put down     /     Q   Helm     /     X   Cut power",16,INK)
        return
    if trial.kit and trial.errand.reading:
        var width := minf(size.x-90,(size.y-116)*1200./830.)
        var sheet := Vector2(width,width*830./1200.)
        draw_rect(Rect2(Vector2.ZERO,size),Color("0c242bd9"))
        draw_texture_rect(trial.kit.page.get_texture(),Rect2((size-sheet)*.5,sheet),false)
        middle(36,"E    Put down       /       M    Check the chart       /       Q    Helm       /       X    Cut power",16,INK)
        if trial.errand.finish:
            middle(size.y-25,"Both hats safely aboard    /    Enter   Play again",16,AMBER)
            return
        middle(size.y-25,"Take the boathook from the aft bench. Aim from the bow and press E. Stow each hat, then the hook.",16,AMBER)
        return
    if not (large_chart or help or trial.paused):
        if trial.view.aboard.mode==trial.view.aboard.PLAN:
            deck_notes()
            return
        if wind_visible and not trial.view.aboard.binoculars:
            wind_panel(b,a)
        if trial.view.aboard.first_person():
            onboard()
            return
    if large_chart and a.regional and not help and not trial.paused:
        var span := minf(size.x-84,(size.y-108)*1.34)
        draw_rect(Rect2(Vector2.ZERO,size),Color("0b283db0"))
        var layer := "Mint   EA sonar 2012–13    •    G   Hide" if show_survey else "G   Show sonar coverage"
        if show_stream:
            var stamp: int = a.clock.utc+preview_minutes*60
            var civil: Dictionary = a.clock.SkyTime.civil(stamp)
            var mode := "LIVE" if preview_minutes==0 else "PREVIEW  %+.1f h"%(preview_minutes/60.)
            middle(30,"%s    %d %s   %02d:%02d %s    /    [  ]   Half hour     •     0   Now     •     J   Hide streams     •     M   Close"%[mode,civil.day,a.clock.SkyTime.MONTHS[civil.month-1].left(3),civil.hour,civil.minute,civil.zone],16,AMBER)
        else:
            middle(30,"%s     •     %s     •     J   Tidal streams     •     M   Close"%[a.margin.area(b.position),layer],16)
        chart_draw((size.x-span)*.5,(size.y-span/1.34)*.5,span)
        return
    var left := 24
    var y := size.y-135
    var target: Vector2 = trial.route[trial.gate]
    var dir: Vector2 = target-b.position
    var label := "Home berth" if trial.gate==9 else ("Back via %d"%(9-trial.gate) if trial.gate>=5 else "Mark %d  /  5"%(trial.gate+1))
    if a.maldon and trial.gate<5: label = a.Town.NAMES[trial.gate]
    if a.regional: label = a.Region.NAMES[a.margin.berth] if b.moored else "Free cruise"
    elif b.moored: label = "Run complete" if trial.complete else "Home berth"
    card(left,22,330,92)
    txt(44,48,"B L A C K W A T E R" if a.regional else "M A L D O N" if a.maldon else "T O L L E S B U R Y    F L E E T",14,AMBER)
    txt(237,48,"B   Shore lock" if trial.view.land_lock else "B   Boat lock",13,LIGHT)
    txt(44,84,label,24)
    if not b.moored and not a.regional: txt(256,82,"%d m"%roundi(dir.length()),20,MINT)
    txt(44,103,"SHORE POWER CONNECTED" if b.moored else "M   Estuary map    /    Wheel   Zoom" if a.regional else "Return and tie up" if trial.gate==9 else "Cruise past the waterfront" if a.maldon else "Pass close to the buoy pair",13,LIGHT)
    card(size.x*.5-152,22,304,44)
    middle(50,"%02d:%02d     •     %s   %+.2f m     •     %d×"%[int(a.minutes/60),int(a.minutes)%60,"Rising" if a.rate>0 else "Falling",a.level,trial.time_scale],17)
    if not large_chart: chart_draw(size.x-284,30,252)
    if not b.moored and not large_chart and not a.regional:
        var world := Vector3(target.x,a.level+3,target.y)
        var cam: Camera3D = trial.view.camera
        var d := wrapf(dir.angle()-b.angle,-PI,PI)
        var on_screen := not cam.is_position_behind(world)
        var p := cam.unproject_position(world) if on_screen else Vector2.ZERO
        if on_screen and p.x>74 and p.x<size.x-74 and p.y>110 and p.y<y-30:
            draw_arc(p,9,0,TAU,28,NAVY,5)
            draw_arc(p,9,0,TAU,28,AMBER,2.6)
            draw_line(p+Vector2(0,10),p+Vector2(0,24),AMBER,2)
        elif not trial.view.overhead:
            card(size.x/2-108,78,216,34)
            middle(101,("Port " if d<0 else "Starboard ")+"%d°"%roundi(abs(rad_to_deg(d))),16,AMBER)
    var info := ""
    if b.moored: info = "SPACE   Cast off        F   Wait 30 min & charge"
    elif b.grounded: info = "Grounded    /    F   Wait for tide    •    R   Recover"
    elif b.contact!="": info = b.contact+"    /    Select reverse or press R"
    elif b.wh<1: info = "Battery empty    /    R   Return to shore power"
    elif trial.nearby_berth()>=0: info = "SPACE   Tie up & charge"
    elif trial.remaining>0: info = trial.message
    elif b.clearance<.35: info = "Shallow water    /    Reduce power"
    if trial.kit and not trial.errand.seen and b.moored and not trial.errand.finish:
        info = "Tab   Aboard    /    Two hats adrift • note in cabin"
    if info!="":
        card(size.x*.5-235,y-56,470,38)
        middle(y-30,info,16,AMBER)
    var x := (size.x-1000)*.5
    card(x,y,1000,89)
    var data := [
        ["OVER GROUND","%.2f kn"%(b.velocity.length()*b.KNOTS)],
        ["THRU WATER","%.2f kn"%(b.stw*b.KNOTS)],
        ["HEADING","%03d°"%(roundi(rad_to_deg(b.angle)+90+360)%360)],
        ["UNDER "+b.point_name().to_upper(),"%.2f m"%b.clearance],
        ["THROTTLE","%+d%%"%roundi(b.lever*100)],
        ["MOTOR","%.2f kW"%(b.motor*.001)],
        ["SOLAR","%d W"%roundi(b.solar)],
        ["BATTERY","%.1f%%"%(b.wh/b.capacity*100)]]
    for i in data.size():
        var xp := x+19+i*121
        var col := CORAL if (i==3 and b.clearance<.35) or (i==7 and b.wh<b.capacity*.1) else MINT if i==7 else INK
        txt(xp,y+25,data[i][0],12,LIGHT)
        txt(xp,y+55,data[i][1],21,col)
        if i==7:
            txt(xp,y+77,"%+d W net"%roundi(b.net),13,MINT)
        if i==4:
            draw_rect(Rect2(xp,y+68,90,4),Color("597c79"))
            draw_line(Vector2(xp+36,y+70),Vector2(xp+36+b.lever*54,y+70),AMBER,5)
        if i==0: txt(xp,y+76,"Flow  %.2f kn"%(b.current.length()*b.KNOTS),13,LIGHT)
        if i==1: txt(xp,y+76,"Set  %03d°"%(roundi(rad_to_deg(b.current.angle())+450)%360) if b.current.length()>=.025 else "Near slack",13,LIGHT)
        if i==2: txt(xp,y+76,"Helm  %+d°"%roundi(b.helm*b.HELM_DEGREES),13,LIGHT)
    card(x+50,y+95,900,32)
    if a.regional:
        txt(x+70,y+117,"NOW IN",12,AMBER)
        txt(x+137,y+117,a.margin.area(b.position),16,INK)
        txt(x+538,y+117,"Tab  Aboard    L  Plan    M  Chart    I  Wind    F3  Load    H  Help",15,LIGHT)
    else:
        middle(y+117,"Tab   Aboard    L   Layout    B   Camera    V   Overhead    M   Chart    T   Time    H   Controls",15)
    if large_chart and not a.regional: chart_draw(size.x/2-470,size.y/2-240,940)
    if help or trial.paused:
        card(size.x/2-309,size.y/2-275,618,550,Color("102f38fc"))
        middle(size.y/2-231,"Paused" if trial.paused else "Helm notes",28,AMBER)
        var lines := ["Space    Cast off or moor within 10 m below 1.25 kn","W / S    Set and hold throttle, through neutral into reverse","X    Cut power and coast     •     A / D    Turn under way","T    Cycle 1× / 4× / 12× / 24×     •     M    North-up chart","Right drag    Orbit     •     Wheel    Zoom     •     C    Centre","V    Overhead view     •     R    Recover to home berth","F    Wait up to 30 min when grounded or tied up","B    Switch between land height and the rolling boat",
            "1    Fleet trial     •     2    Maldon trial     •     3    Upper Blackwater",
            "3    Hythe     4    Osea     5    Maylandsea    /    Restart at berth",
            "Tab    Board or leave    •    L    Deck plan    •    Q    Return to helm",
            "E    Get up, sit or use cupboard    •    WASD    Walk after getting up",
            "F    Cushion locker while walking    •    Hold RMB + wheel    Binoculars",
            "Ctrl    Crouch / stand    •    Space    Climb from cockpit or aft roof",
            "E    Read note, take hook, catch hat at bow or stow aft"]
        for i in lines.size(): middle(size.y/2-194+i*28,lines[i],16)
        middle(size.y/2+242,("P   Resume" if trial.paused else "H   Close notes")+"     /     I   Instruments     /     F2   Weather     /     F3   Loading     /     F4   Sound",16,MINT)

const OVERVIEW := Vector2(9600,7164)
const TOP_LEFT := Vector2(250,0)
var map_zoom := 1.
var map_start := TOP_LEFT
var sheet_rect := Rect2()

func pan_sheet(delta: Vector2):
    var extent := OVERVIEW/map_zoom
    map_start = (map_start-delta*extent.x/sheet_rect.size.x).clamp(TOP_LEFT,TOP_LEFT+OVERVIEW-extent)

func zoom_sheet(factor: float):
    var cursor := get_local_mouse_position()
    if not sheet_rect.has_point(cursor): return
    var uv := (cursor-sheet_rect.position)/sheet_rect.size
    var anchor := map_start+OVERVIEW*uv/map_zoom
    map_zoom = clampf(map_zoom*factor,1.,32.)
    map_start = anchor-OVERVIEW*uv/map_zoom
    pan_sheet(Vector2.ZERO)

# Time relative to the live clock. Only the chart preview uses the offset.
var show_stream := false
var preview_minutes := 0
var arrow_key := []
var arrow_points := PackedVector2Array()
var arrow_colours := PackedColorArray()

func stream_key(code: Key) -> bool:
    match code:
        KEY_J:
            show_stream=not show_stream
            preview_minutes=0
        KEY_BRACKETLEFT,KEY_BRACKETRIGHT,KEY_0:
            if not show_stream: return false
            var delta := -30 if code==KEY_BRACKETLEFT else 30
            preview_minutes=0 if code==KEY_0 else clampi(preview_minutes+delta,-720,720)
        _: return false
    queue_redraw()
    return true

func arrows(sheet: Rect2,start: Vector2,k: float,level: float,rate: float,when: int):
    var key := [sheet,start,map_zoom,when]
    if arrow_key!=key:
        arrow_key=key
        arrow_points.clear()
        arrow_colours.clear()
        var gap := 400./map_zoom
        var first := (start/gap).ceil()*gap
        var bounds := sheet.grow_individual(-18,-18,-18,-46)
        for j in 18:
            for i in 24:
                var p := first+Vector2(i,j)*gap
                var at := sheet.position+(p-start)*k
                if not bounds.has_point(at) or not trial.water.limits.has_point(p): continue
                var v: Vector2 = trial.water.regional_flow(p,level,rate)
                var speed := v.length()
                if speed<.025: continue
                var dir := v/speed
                var arm := dir*minf(15.,4.+speed*10.)
                var tip := at+arm
                var shoulder := tip-dir*minf(7.,arm.length()*.82)
                var across := dir.orthogonal()*3.8
                var ink := INK.lerp(AMBER,smoothstep(.28,.87,speed))
                for point in [at-arm,tip,tip,shoulder-across,tip,shoulder+across]:
                    arrow_points.append(point)
                for j_arm in 3: arrow_colours.append(ink)
    if not arrow_points.is_empty():
        draw_multiline(arrow_points,NAVY,4.,true)
        draw_multiline_colors(arrow_points,arrow_colours,1.8,true)

# Full coverage when open, a moving local window otherwise. Draw the
# track in the same metre frame as the terrain, independent of zoom.
func regional_chart(origin: Vector2, w: float):
    var boat = trial.craft
    var extent := OVERVIEW/map_zoom if large_chart else Vector2(1470,798)
    if map_zoom==1.: map_start=TOP_LEFT
    var start: Vector2 = map_start if large_chart else (boat.position-extent*.5).max(Vector2.ZERO)
    var k := w/extent.x
    var sheet := Rect2(origin,extent*k)
    card(origin.x-7,origin.y-7,w+14,sheet.size.y+14)
    draw_texture_rect_region(chart,sheet,Rect2(start/4.,extent/4.))
    if large_chart:
        if show_survey:
            draw_texture_rect_region(coverage,sheet,Rect2(start/4.,extent/4.),Color("54ffdc"))
        sheet_rect = sheet
        var limits: Rect2 = trial.water.limits
        var edges := Rect2(origin+(limits.position-start)*k,limits.size*k)
        for x in [edges.position.x,edges.end.x]:
            if x>=origin.x and x<=sheet.end.x:
                draw_line(Vector2(x,maxf(origin.y,edges.position.y)),Vector2(x,minf(sheet.end.y,edges.end.y)),INK,1.2)
        for y in [edges.position.y,edges.end.y]:
            if y>=origin.y and y<=sheet.end.y:
                draw_line(Vector2(maxf(origin.x,edges.position.x),y),Vector2(minf(sheet.end.x,edges.end.x),y),INK,1.2)
        var clock = trial.water.clock
        var when: int = clock.utc+preview_minutes*60
        var available: bool = not clock.replay_start or (when>=clock.start and when<=clock.start+clock.SPAN)
        var height: float = trial.water.level
        var rate: float = trial.water.rate
        if show_stream and available:
            if preview_minutes!=0:
                height=clock.sample(when)
                rate=clock.slope(when)
            arrows(sheet,start,k,height,rate,when)
        var labels := [[1130,1200,"Chelmer"],[1180,2480,"Maldon"],[2680,1460,"Heybridge Basin"],
                [4390,930,"Osea Leisure Park"],[3920,2670,"Northey"],[7100,610,"Goldhanger Creek"],
                [5820,1750,"The Stumble"],[7430,2660,"Osea Island"],[8810,3250,"Marconi SC"],
                [4380,3950,"Southey Creek"],[5720,4590,"Lawling Creek"],[8520,4510,"Steeple Bay"],
                [8480,5470,"Mayland Creek"],[5200,5760,"Mundon Creek"],[5290,6610,"Blackwater Marina"],[7360,6580,"Maylandsea"]]
        if map_zoom>=2.:
            labels.append_array([[2080,2870,"Promenade Park"],[3040,3580,"Northey causeway"],
                [7140,4070,"Mundon Stone Point"],[4590,1430,"Beach huts"]])
        if map_zoom>=4.:
            labels.append_array([[3223,2075,"Heybridge Sea Lock"],[1570,2060,"Hythe Quay"],[1870,2540,"Marine Lake"],
                [2590,2320,"Byrhtnoth"],[2440,2660,"Maldon Yacht Club"]])
        var nearest := 9.
        var seat_id := ""
        var seat_point := Vector2.ZERO
        var cursor := get_local_mouse_position()
        if map_zoom>=8. and not show_stream:
            for bench in trial.water.margin.banks.benches:
                var pin := origin+(Vector2(bench[1][0],bench[1][1])-start)*k
                if sheet.grow_individual(-5,-5,-5,-32).has_point(pin):
                    draw_circle(pin,4.5,NAVY)
                    draw_circle(pin,2.8,AMBER)
                    var gap := pin.distance_to(cursor)
                    if gap<nearest:
                        nearest=gap
                        seat_id=bench[0]
                        seat_point=Vector2(bench[1][0],bench[1][1])
        for l in labels:
            var t := origin+(Vector2(l[0],l[1])-start)*k
            var width := font.get_string_size(l[2],HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+15
            if not sheet.grow_individual(-width*.5,-12,-width*.5,-40).has_point(t): continue
            card(t.x-width*.5,t.y-11,width,22)
            txt(t.x-90,t.y+5,l[2],14,INK,HORIZONTAL_ALIGNMENT_CENTER,180)
        card(sheet.position.x,sheet.end.y-27,w,30)
        var legend := "%d×    Brown  Defences   •   Cream  Paths   •   Gold  Benches (8×+)     /     Wheel  Zoom   •   Right drag  Pan"%int(map_zoom)
        if show_stream:
            var trend := "Rising" if rate>0. else "Falling"
            if absf(rate)<.000008: trend="Near turn"
            legend="Outside the measured fortnight"
            if available:
                var contribution: String="Harwich gauge" if clock.replay_start else "Weather %+.0f cm"%(clock.surge.height(when)*100.)
                legend="%s   %+.2f m AOD    •    %s    •    Longer arrows = faster stream"%[trend,height,contribution]
        txt(origin.x+14,sheet.end.y-7,legend,13)
        txt(origin.x+10,sheet.end.y+31,"© OpenStreetMap contributors   •   Environment Agency   •   Game only",13)
        var scale_m := 1000./map_zoom if map_zoom<=8. else 800./map_zoom
        draw_line(sheet.end+Vector2(-k*scale_m-20,-12),sheet.end+Vector2(-20,-12),INK,3)
        txt(sheet.end.x-k*scale_m-72,sheet.end.y-7,"%d m"%scale_m,13)
        if sheet.has_point(cursor):
            var spot := start+(cursor-origin)/k
            var depth: float = height-trial.water.bottom(spot)
            var probe := "E %d    N %d     •     "%[roundi(584000+spot.x),roundi(209000-spot.y)]
            probe += "Depth %.2f m"%depth if depth>0 else "Exposed"
            probe += "   •   EA sonar 2012–13" if trial.water.margin.sounded(spot) else "   •   LiDAR / model"
            if show_stream:
                var v: Vector2 = trial.water.regional_flow(spot,height,rate)
                probe="Depth %.2f m    •    %s"%[depth,trial.water.Region.Stream.describe(v)] if depth>0 else "Exposed"
                if not available: probe="No stream prediction"
            if seat_id:
                probe="Bench   •   OSM %s   •   E %d   N %d"%[seat_id,roundi(584000+seat_point.x),roundi(209000-seat_point.y)]
            txt(sheet.end.x-460,sheet.end.y+31,probe,13,AMBER,HORIZONTAL_ALIGNMENT_RIGHT,455)
    var trail := PackedVector2Array()
    for spot in trial.track:
        var q: Vector2 = origin+(spot-start)*k
        if sheet.has_point(q):
            trail.append(q)
        elif not trail.is_empty():
            if trail.size()>1: draw_polyline(trail,MINT,2.)
            trail.clear()
    if trail.size()>1: draw_polyline(trail,MINT,2.)
    for i in 3:
        var p: Vector2 = origin+(trial.water.Region.BERTHS[i]-start)*k
        if sheet.has_point(p):
            draw_circle(p,6,AMBER)
            if large_chart and p.y<sheet.end.y-54:
                draw_circle(p+Vector2(0,17),11,NAVY)
                txt(p.x-5,p.y+22,str(i+3),14,AMBER)
    var pos: Vector2 = origin+(boat.position-start)*k
    var v: Vector2 = boat.bow()
    if not sheet.has_point(pos): return
    draw_circle(pos,10,NAVY)
    draw_colored_polygon(PackedVector2Array([pos+v*10,pos-v*6+v.orthogonal()*5,pos-v*6-v.orthogonal()*5]),INK)
    card(origin.x,origin.y,50,23)
    txt(origin.x+10,origin.y+17,"N ↑",14)
