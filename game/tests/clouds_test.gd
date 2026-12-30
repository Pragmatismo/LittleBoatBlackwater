extends SceneTree
const Clouds = preload("res://view/clouds.gd")
const Wx = preload("res://weather/atmosphere.gd")
const H = Wx.ORIGIN
var errors := 0

func check(ok: bool,reason: String):
    if not ok:
        push_error(reason)
        errors+=1

func _initialize():
    var view := {"sky_paint":ShaderMaterial.new(),"watch":{"paint":ShaderMaterial.new()}}
    view.sky_paint.shader=preload("res://view/sky.gdshader")
    view.watch.paint.shader=preload("res://almanac/night/stars.gdshader")
    var c := Clouds.new()
    c.install(view)
    var wx := Wx.new()
    var t := Wx.A.stamp(2026,6,14)+33300
    var clock := {"utc":t,"fraction":0.}
    var water := {"clock":clock,"regional":true,"wind":{"weather":wx}}
    wx.set_pattern(Wx.FAIR,308,t)
    c.update(water,H)
    check(c.no_deck and c.through(Vector3.UP)==1.,"Clear sky")
    check(c.at(Vector2.ZERO).r<.06,"Clear map")
    for mat in c.paints:
        check(mat.shader.get_shader_uniform_list().size()>0,"Shader compiles")
        check(mat.get_shader_parameter("weather_map")==c.atlas,"Shared weather")
        check(mat.get_shader_parameter("vapour")==Clouds.billows,"Shared volume")
    wx.set_pattern(Wx.WARM,308,t)
    c.update(water,H)
    var start := c.at(Vector2.ZERO)
    check(start.b>.5 and start.g<.1,"Ice before sheet")
    var shift := c.shift_low
    var first := c.current_map.get_data()
    c.update(water,H)
    check(c.shift_low==shift and first==c.current_map.get_data(),"Paused")
    clock.fraction=.75
    c.update(water,H)
    check(c.shift_low.distance_to(shift)>.001,"Subsecond drift")
    clock.fraction=0.
    clock.utc=t+10800
    c.update(water,H)
    check(c.at(Vector2.ZERO).g>.75 and c.current_map.get_pixel(10,31).b>.8,"Thickening veil")
    clock.utc=t+18000
    c.update(water,H)
    check(c.current_map.get_pixel(10,31).r>.15 and c.base<.6,"Lowering rain cloud")
    clock.utc=t
    c.update(water,H)
    check(c.shift_low==shift and c.current_map.get_data()==first,"Rewind reproduces the sky")
    wx.set_pattern(Wx.COLD,308,t)
    clock.utc=t+7200
    c.update(water,H)
    check(c.at(Vector2.ZERO).a>.7 and not c.no_deck,"Convective line")
    check(c.through(Vector3.UP)<.12,"Obscured sight line")
    var east := Vector2(7600.,3228.)
    var over_east := c.at((east-H)*.001)
    c.update(water,east)
    check(c.at(Vector2.ZERO).is_equal_approx(over_east),"Clouds stay over the same reach")
    for key in ["station","rise","bases","low_shift","mid_shift","high_shift"]:
        check(view.sky_paint.get_shader_parameter(key)==view.watch.paint.get_shader_parameter(key),"Night alignment "+key)
    var midnight := c.day+86400
    var end := c.offsets(midnight,H)
    clock.utc=midnight
    c.update(water,H)
    var after := c.offsets(midnight,H)
    for i in 3:
        var period: float=Clouds.TILES[i]
        var gap: Vector2=(after[i]-end[i]+Vector2.ONE*period*.5).posmod(period)-Vector2.ONE*period*.5
        check(gap.length()<.001,"Midnight drift layer "+str(i))
    check(c.frames.size()<=3,"Bounded weather cache")
    print("Cloud failures ",errors)
    quit(1 if errors else 0)
