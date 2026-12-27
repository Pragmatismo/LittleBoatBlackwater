## Waterfront architecture in local metres. The long elevation faces +Z.
## One surface per neighbourhood, including roofs, so whole streets can
## drop out of both the main view and the reflection together.
extends RefCounted

# Keep these in step with buildings.gdshader.
enum {RENDER, BRICK, BOARD, SHED, VAN, HUT, INN, CLUB, TILE, METAL, TRIM, LOFT, MANOR}
const PLASTER = ["c0b49c","d6c69e","abafa2","decdb6","c69477","c8bdab"]
const MASONRY = ["935743","844f40","9e6752","ad7957","825849"]
const WOOD = ["354143","475356","d7cdbc","44433e","6d7870"]
const ROOFS = ["394349","534b49","42484d","6f4838","804738","564440","625c56"]
const SHEDS = ["39494a","546566","626e68","64615a","403f39","767b72"]
const PARK = ["bcb69e","a3b2a7","c2bfaf","94a69a","bdc4b6"]
const IVORY = "e3d6b9"
const COAL = "2a3235"

var blocks := {}
var counts := {}
var cell: Vector2i
var mesh: SurfaceTool
var frame: Transform3D
var view
var dice := RandomNumberGenerator.new()

func _init(scene):
    view = scene

func finish():
    var paint := ShaderMaterial.new()
    paint.shader = preload("res://view/buildings.gdshader")
    view.materials.append(paint)
    for key in blocks:
        var group := MeshInstance3D.new()
        group.name = "Buildings_%d_%d" % [key.x,key.y]
        group.mesh = blocks[key].commit()
        group.material_override = paint
        view.add_child(group)
    blocks.clear()
    counts.clear()
    mesh = null

func site(base: Vector3, yaw: float):
    frame = Transform3D(Basis(Vector3.UP,yaw),base)
    cell = Vector2i(floori(base.x/400.),floori(base.z/400.))
    if not blocks.has(cell):
        var batch := SurfaceTool.new()
        batch.begin(Mesh.PRIMITIVE_TRIANGLES)
        blocks[cell] = batch
        counts[cell] = 0
    mesh = blocks[cell]

# A rectangle, trapezium or triangle. UV carries metres along the surface,
# UV2 the full facade dimensions, even above the eaves on a gable.
# A negative eave height marks an elevation without a door.
func panel(foot: Vector3, across: Vector3, up: Vector3, span: float, top: float,
        paint: String, style: int, sill:=0., eaves:=0.):
    var a := foot-across*span*.5
    var b := foot+across*span*.5
    var c := foot+up+across*top*.5
    var d := foot+up-across*top*.5
    var colour := Color(paint)
    colour.a = style/16.
    mesh.set_color(colour)
    mesh.set_normal(frame.basis*across.cross(up).normalized())
    mesh.set_uv2(Vector2(span,eaves))
    var y := sill+up.length()
    var first: int = counts[cell]
    counts[cell] += 4 if top>0. else 3
    mesh.set_uv(Vector2(-span*.5,sill))
    mesh.add_vertex(frame*a)
    mesh.set_uv(Vector2(span*.5,sill))
    mesh.add_vertex(frame*b)
    mesh.set_uv(Vector2(top*.5,y))
    mesh.add_vertex(frame*c)
    mesh.add_index(first)
    mesh.add_index(first+2)
    mesh.add_index(first+1)
    if top>0.:
        mesh.set_uv(Vector2(-top*.5,y))
        mesh.add_vertex(frame*d)
        mesh.add_index(first)
        mesh.add_index(first+3)
        mesh.add_index(first+2)

func part(p: Vector3, size: Vector3, colour: String, roll:=0., pitch:=0.):
    var turn := frame.basis*Basis.from_euler(Vector3(pitch,0,roll))
    view.prop(frame*p,size,colour,turn.get_euler())

func shell(w: float, d: float, h: float, rise: float, wall: String, roof: String,
        kind: int, hip:=0., foundation:=2.5):
    var metal := kind in [VAN,SHED,CLUB]
    var lip := .19 if kind==VAN else .31
    var pitch := rise/(d*.5)
    var drop := lip*pitch
    for i in 4:
        var end := i%2==1
        var across: Vector3 = [Vector3.RIGHT,Vector3.FORWARD,Vector3.LEFT,Vector3.BACK][i]
        var out := across.cross(Vector3.UP)
        var span := d if end else w
        var depth := w if end else d
        var base := out*depth*.5
        var edge := base+Vector3.UP*h
        var style := kind
        if i!=0 and kind in [INN,CLUB]: style = BOARD
        if i!=3 and kind==HUT: style = LOFT
        var entrance := i==0
        if kind==HUT: entrance = i==3
        if kind==MANOR: entrance = i==3 and d>7.
        panel(base-Vector3.UP*foundation,across,Vector3.UP*(foundation+h),span,span,wall,style,-foundation,h if entrance else -h)
        if end and hip==0.:
            panel(edge,across,Vector3.UP*rise,span,0.,wall,style,h,h)
            continue
        var gutter := edge+out*lip-Vector3.UP*drop
        var ridge := 0. if end else w+2.*lip-2.*hip
        var run := hip if end else d*.5+lip
        panel(gutter,across,Vector3.UP*(rise+drop)-out*run,span+lip*2.,ridge,roof,METAL if metal else TILE)
        panel(gutter-Vector3.UP*.16,across,Vector3.UP*.16,span+lip*2.,span+lip*2.,IVORY if kind in [HUT,VAN,CLUB] else COAL,TRIM)

func stack(x: float, y: float, pots: bool):
    part(Vector3(x,y-.29,0),Vector3(1.,2.54,.77),"814e3b")
    part(Vector3(x,y+.94,0),Vector3(1.17,.22,.91),"603e33")
    if pots:
        for dx in [-.26,.26]:
            part(Vector3(x+dx,y+1.32,0),Vector3(.31,.56,.32),"9b5233")
            part(Vector3(x+dx,y+1.61,0),Vector3(.36,.09,.36),"66372b")

func pick(palette: Array) -> String:
    return palette[dice.randi()%palette.size()]

func caravan(p: Vector3, yaw: float, w: float, d: float):
    dice.seed = hash(Vector2i(p.x,p.z))
    site(p,yaw)
    shell(w,d,2.98,.39,pick(PARK),"737973",VAN)

func mapped(b: Array):
    var point := Vector2(b[0],b[1])
    var p := Vector3(point.x,view.water.bottom(point),point.y)
    var w := maxf(b[2],b[3])
    var d := minf(b[2],b[3])
    var yaw: float = b[5]+(PI/2 if b[2]<b[3] else 0.)
    # Style belongs to the address. Changing one footprint doesn't repaint
    # the neighbouring streets or consume the scenery random stream.
    dice.seed = hash(Vector2i(point))
    if b[6]:
        caravan(p,yaw,w,d)
        return
    if landmark(Vector2i(point),p,w,d,yaw): return
    site(p,yaw)
    var h: float = b[4]
    if h>=8. or (w>22. and w>d*2.2):
        yard(w,d,h)
        return
    if h<4. and (d<4. or w*d<34.):
        shell(w,d,2.43,d*.21,pick(WOOD),pick(ROOFS),LOFT)
        return
    var kind := dice.randi_range(0,2)
    var wall := pick([PLASTER,MASONRY,WOOD][kind])
    var roof := pick(ROOFS)
    var rise := minf(4.9,d*dice.randf_range(.26,.43))
    var hip := minf(w*.37,d*.44) if dice.randf()<.31 else 0.
    h += dice.randf_range(-.44,.38)
    shell(w,d,h,rise,wall,roof,kind,hip,clampf(w*.25,2.,5.))
    if dice.randf()<.69 and w>5.:
        var x := (w*.5-hip-.96)*(-1 if dice.randi()%2 else 1)
        stack(x,h+rise,point.x<1800 or point.distance_to(Vector2(3195,2137))<100)
    if rise>2.6 and w>8 and dice.randf()<.26:
        dormers(w,d,h,rise,2,roof)

func yard(w: float, d: float, h: float):
    # Broad boat sheds are made of repeated bays under parallel ridges.
    var origin := frame
    var bays := ceili(d/17.)
    var span := d/bays
    var wall := pick(SHEDS)
    var roof := pick(["6e7777","4b5559","805344","515b58"])
    for i in bays:
        frame = origin.translated_local(Vector3(0,0,span*(i+.5)-d*.5))
        shell(w,span,h,minf(3.,span*.18),wall,roof,SHED,0.,4.)
    frame = origin

func dormers(w: float,d: float,h: float,rise: float,count: int,roof: String):
    for i in count:
        var x := w*((i+.5)/count-.5)*.8
        var p := Vector3(x,h+rise*.24+.49,d*.38)
        part(p-Vector3(0,.33,.78),Vector3(1.72,1.95,1.58),IVORY)
        part(p,Vector3(1.24,1.05,.12),"293b42")
        part(p+Vector3(0,0,.08),Vector3(.075,1.09,.07),IVORY)
        part(p+Vector3(0,-.53,.07),Vector3(1.55,.1,.21),IVORY)
        part(p+Vector3(0,.76,-1.19),Vector3(2.03,.19,2.82),roof,0.,-.11)

# These are the existing local grid centres, independent of record order.
func landmark(key: Vector2i,p: Vector3,w: float,d: float,yaw: float) -> bool:
    site(p,yaw)
    match key:
        Vector2i(7668,3048):
            manor()
        Vector2i(7519,3099):
            # Low, spreading west house and glazed, gabled garden room.
            var home := frame
            frame = home.translated_local(Vector3(6.,0,0))
            shell(19.,16.,5.,4.65,"cfc8b6","4f4640",BOARD,6.4)
            dormers(19,16,5.,4.65,1,"514945")
            for side in [-1,1]: stack(side*3.,9.65,true)
            frame = home.translated_local(Vector3(-9.,0,0)).rotated_local(Vector3.UP,PI/2.)
            shell(18.4,11.4,4.,4.2,"c9c3b3","4c5051",BOARD)
            part(Vector3(-9.24,2.15,0),Vector3(.18,3.89,7.2),"334449")
            for i in range(-3,4):
                part(Vector3(-9.36,2.15,i*1.09),Vector3(.14,4.,.12),IVORY)
            part(Vector3(-9.37,2.94,0),Vector3(.14,.12,7.4),IVORY)
        Vector2i(3195,2137):
            old_ship()
        Vector2i(3229,2096):
            shell(w,d,6.3,3.8,"8c523f","424347",BRICK)
            for side in [-1,1]: stack(side*7.,10.1,true)
        Vector2i(9173,3150):
            club(w,d)
        Vector2i(9218,3133), Vector2i(9299,3154):
            yard(w,d,4.3)
        Vector2i(6426,6519):
            yard(w,d,8.4)
            # Split the broad marina frontage with painted bargeboards.
            for j in 3:
                var bay := (j-1)*d/3.
                for side in [-1,1]:
                    part(Vector3(-w*.5-.34,9.68,bay+side*d/12.),Vector3(.28,.33,d*.18),
                        IVORY,0.,side*.346)
                    part(Vector3(-w*.5-.13,4.14,bay+side*(d/6.-.16)),Vector3(.33,8.4,.32),"30464a")
        Vector2i(6386,6538):
            club(w,d)
        Vector2i(3820,2692), Vector2i(3850,2698):
            shell(w,d,6.1,3.2,"ad7758" if w<20 else "d9cdb4","734739",BRICK if w<20 else RENDER)
            for side in [-1,1]: stack(side*(w*.5-1.1),9.3,true)
        _:
            return false
    return true

func manor():
    # Osea's red roof, paired corner turrets and projecting central gable.
    var home := frame
    frame = home.translated_local(Vector3(0,0,-1.7))
    shell(22.8,15.,7.6,5.2,"8d988e","883e2c",MANOR,4.)
    for side in [-1,1]: stack(side*4.3,13.65,true)
    dormers(22.8,15.,7.6,5.2,2,"813b2d")
    frame = home.translated_local(Vector3(0,0,4.1)).rotated_local(Vector3.UP,PI/2.)
    shell(10.4,7.6,7.6,3.93,"a5ada0","934631",MANOR)
    frame = home
    part(Vector3(0,9.05,9.35),Vector3(2.52,1.99,.2),IVORY)
    for side in [-1,1]:
        part(Vector3(side*.58,9.06,9.48),Vector3(.97,1.63,.13),"2c3d45")
        part(Vector3(side*1.98,9.55,9.68),Vector3(5.85,.25,.2),IVORY,-side*.802)
    part(Vector3(0,3.76,9.86),Vector3(8.14,.32,1.62),IVORY)
    for i in [-3,-1,1,3]: part(Vector3(i*1.21,1.7,10.44),Vector3(.23,4.1,.23),IVORY)
    for side in [-1,1]:
        frame = home.translated_local(Vector3(9.*side,0,6.4))
        shell(5.28,5.54,7.64,4.26,"909b90","8b3d29",MANOR,2.89)
        part(Vector3(0,12.,0),Vector3(.15,1.46,.15),COAL)
        part(Vector3(0,12.71,0),Vector3(.32,.32,.32),"b9924f")

func old_ship():
    # Double slate ridge with a chimney at each end, beside the lock.
    var home := frame
    for side in [-1,1]:
        frame = home.translated_local(Vector3(6.65,0,side*3.69))
        shell(15.,7.38,6.65,2.24,"dfd5bb","384047",INN)
        for sign_x in [-1,1]: stack(sign_x*6.17,9.,true)
    name_board("THE OLD SHIP",Vector3(0,3.33,3.84),8.6,.96)
    part(Vector3(0,2.68,4.26),Vector3(2.36,.21,1.67),"435257",0.,.13)
    frame = home.translated_local(Vector3(-7.54,0,0))
    shell(13.36,14.4,3.18,2.56,"dbd1b8","404849",CLUB,4.2)
    frame = home.translated_local(Vector3(14.7,0,0)).rotated_local(Vector3.UP,PI/2)
    shell(13.8,2.74,3.,1.11,"e7dcbe","424749",CLUB,1.21)

func name_board(words: String, p: Vector3, length_m: float, height: float):
    part(p,Vector3(length_m,.98*height,.24),"203836")
    for side in [-1,1]:
        part(p+Vector3(0,side*height*.47,.125),Vector3(length_m,.05,.04),"d4ab66")
    var letters := Label3D.new()
    letters.text = words
    letters.font_size = 64
    letters.pixel_size = height*.012
    letters.modulate = Color("ffdda1")
    letters.transform = frame.translated_local(p+Vector3(0,0,.16))
    view.add_child(letters)

func club(w: float,d: float):
    var deck := d*.5+1.95
    shell(w,d,6.32,1.28,"855443","374348",CLUB)
    part(Vector3(0,3.1,deck-1.),Vector3(w+.62,.31,2.36),IVORY)
    part(Vector3(0,6.18,deck-.94),Vector3(w+.67,.22,2.63),COAL)
    var posts := ceili(w/3.)
    for i in posts+1:
        part(Vector3(w*(float(i)/posts-.5),2.55,deck),Vector3(.17,7.28,.17),IVORY)
    for y in [3.62,4.24]:
        part(Vector3(0,y,deck),Vector3(w,.1,.1),IVORY)
    part(Vector3(-w*.34,9.5,0),Vector3(.12,7.1,.12),IVORY)
    panel(Vector3(-w*.34+1.15,12.,0),Vector3.RIGHT,Vector3.UP*.97,2.3,2.3,"9d3927",TRIM)

func queens_head(p: Vector3):
    site(p,PI/2)
    shell(17.,12.,7.18,4.15,"dec489","644337",INN,3.4)
    dormers(17.,12.,7.18,4.15,2,"684436")
    for side in [-1,1]:
        # Tall end stacks are visible broadside on the approach.
        part(Vector3(side*8.23,8.96,0),Vector3(.86,6.,1.81),"754432")
        part(Vector3(side*8.23,11.97,0),Vector3(1.04,.26,2.),"573d33")
        for j in [-1,0,1]:
            part(Vector3(side*8.23,12.37,j*.53),Vector3(.38,.66,.37),"9d5738")
        part(Vector3(side*8.37,3.6,6.06),Vector3(.17,7.32,.19),COAL)
        part(Vector3(side*1.08,1.44,6.49),Vector3(.21,2.98,.21),IVORY)
        part(Vector3(side*1.58,2.46,6.35),Vector3(.32,.56,.41),COAL)
        part(Vector3(side*1.58,2.46,6.42),Vector3(.34,.36,.35),"ffcb77")
    part(Vector3(0,2.89,6.59),Vector3(2.73,.2,1.55),COAL,0.,.18)
    name_board("THE QUEEN’S HEAD",Vector3(0,3.58,6.18),13.2,1.14)
    part(Vector3(0,-.39,8.66),Vector3(17.55,.88,5.62),"978872")
    for i in 3:
        part(Vector3(0,-.58-i*.16,11.6+i*.36),Vector3(4.6,.94,.4),"9a907b")
    for side in [-1,1]:
        for i in 4:
            part(Vector3(side*(2.69+i*1.95),.51,11.37),Vector3(.12,1.03,.12),COAL)
        for y in [.45,.98]:
            part(Vector3(side*5.64,y,11.37),Vector3(6.,.077,.075),COAL)
    for x in [-6.8,-3.4,3.4,6.8]:
        part(Vector3(x,.97,6.24),Vector3(2.71,.28,.53),"6f422f")
        for i in range(-3,4):
            part(Vector3(x+.37*i,1.14+.055*cos(i+x),6.25),Vector3(.38,.22,.48),
                "647035" if i%2 else "b14136")
        part(Vector3(x,.83,9.),Vector3(2.14,.13,.91),"795033")
        for side in [-1,1]:
            part(Vector3(x,.48,9.+side*.83),Vector3(2.18,.12,.37),"805638")
            part(Vector3(x+side*.77,.43,9.),Vector3(.18,.8,1.72),"574538")
    # Striped canvas over two of the tables.
    for x in [-6.8,3.4]:
        part(Vector3(x,1.43,9.),Vector3(.076,2.77,.076),COAL)
        for i in 8:
            var a := Vector3.RIGHT.rotated(Vector3.UP,TAU*(i+.5)/8.)
            panel(Vector3(x,2.38,9.)+a*1.44,Vector3.UP.cross(a),Vector3.UP*.52-a*1.44,
                1.2,0.,IVORY if i%2 else "994136",TRIM)

func hut(p: Vector3, i: int):
    var colours := ["699993","e5d2aa","738fa9","b86851","a1afa0","41646b","d8aa65"]
    var roof := "44494a" if i%4 else "743e32"
    site(p,-.82)
    var home := frame
    # Front gable faces the channel. Cladding, corner boards and rake trim
    # continue above the deck. Piles sink through the sloping bank.
    frame = home.rotated_local(Vector3.UP,PI/2.)
    shell(5.1,4.8,2.69,1.48,colours[i%colours.size()],roof,HUT,0.,0.)
    frame = home
    part(Vector3(0,-.13,.81),Vector3(5.28,.27,7.28),"735337")
    for side in [-1,1]:
        part(Vector3(side*1.37,3.31,2.88),Vector3(3.28,.19,.17),IVORY,-side*.553)
        part(Vector3(side*2.42,.93,3.46),Vector3(.11,.1,2.),IVORY)
        for z in [-2.,2.54,4.28]:
            part(Vector3(side*2.42,-2.06,z),Vector3(.22,4.17,.22),"4b3a2b")
        for j in 4:
            part(Vector3(side*2.42,.49,2.67+j*.55),Vector3(.1,1.,.1),IVORY)
        part(Vector3(side*1.19,-1.12,4.24),Vector3(3.13,.18,.18),"654c39",side*.59)
    for j in range(-4,5):
        part(Vector3(j*.59,.49,4.28),Vector3(.09,1.,.09),IVORY)
    part(Vector3(0,.98,4.28),Vector3(5.02,.12,.13),IVORY)
    part(Vector3(0,.17,4.28),Vector3(4.96,.11,.13),IVORY)
    part(Vector3(0,3.24,2.6),Vector3(.73,.4,.12),IVORY)
    for j in [-1,0,1]:
        part(Vector3(0,3.24+j*.1,2.68),Vector3(.55,.055,.03),COAL)
