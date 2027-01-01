## CPU solar sight line. Shares the rendered deck's volume, drift, march and
## atlas lattice, but only reconstructs texels touched by this ray. No GPU
## readback or live clock mutation for a forecast or a wait.
extends "res://view/clouds.gd"
const A = preload("res://almanac/sky.gd")
var atmosphere
var bucket := 0
var blend := 0.
var tiles := {}
var texels := {}
var previous := []
var sample := {}

func corner(x: int,y: int) -> Color:
    var index := x+y*SIDE
    if texels.has(index): return texels[index]
    var p := CENTRE+Vector2(x-10,y-10)*SPACING
    var pair: Array[Color]=[]
    for t in [bucket,bucket+INTERVAL]:
        var key := Vector2i(index,t)
        if not tiles.has(key):
            if tiles.size()>=512: tiles.clear()
            var v: Dictionary=atmosphere.field(t,p)
            tiles[key]=Color(v.cover.x,v.cover.y,v.ice,v.squall)
        pair.append(tiles[key])
    # Match the displayed atlas's RGBA8 quantisation.
    var col := Color.hex(pair[0].lerp(pair[1],blend).to_rgba32())
    texels[index]=col
    return col

func at(km: Vector2) -> Color:
    var q := ((km+origin)*(1000./SPACING)+Vector2.ONE*10.).clampf(.025,SIDE-1.025)
    var i := Vector2i(q)
    var f := q-q.floor()
    return corner(i.x,i.y).lerp(corner(i.x+1,i.y),f.x).lerp(
        corner(i.x,i.y+1).lerp(corner(i.x+1,i.y+1),f.x),f.y)

func read(wx,utc: int,p: Vector2) -> Dictionary:
    var settings: Array=wx.settings()
    if settings!=signature:
        signature=settings
        day=-1
        tiles.clear()
        previous.clear()
    var key := [utc,p]
    if key==previous: return sample
    previous=key
    var sun := A.sun(utc,A.lat_lon(p))
    var ray: Vector3=sun.direction
    var air: Dictionary=wx.field(utc,p)
    sample={"ray":ray,"beam":0.,"diffuse":0.,"horizontal":0.,"transmission":0.,
        "temperature":air.temperature,"low":1.,"veil":1.,"clear":0.}
    if ray.y<=0.: return sample
    var midnight := utc-utc%86400
    if day!=midnight: integrate(wx,midnight)
    atmosphere=wx
    bucket=utc-utc%INTERVAL
    blend=float(utc-bucket)/INTERVAL
    texels.clear()
    base=maxf(.32,air.base.x*.001)
    origin=(p-CENTRE)*.001
    shift_low=offsets(utc,p)[0]
    rise=(utc%3600)/3600.
    if wx.mode not in [Wx.FAIR,Wx.MANUAL]:
        ensure_volume()
        sample.low=through(ray)
    # Upper layers are sheet estimates. Do not multiply low cover into an
    # already attenuated ray. Fog/rain scatter and absorb in the air below.
    var slope := Vector2(ray.x,ray.z)/maxf(.09,ray.y)
    var mid := at(slope*air.base.y*.001).g
    var high := at(slope*air.base.z*.001).b
    sample.veil=(1.-.78*mid)*(1.-.32*high)*(1.-.90*air.fog)/(1.+.75*air.rain)
    sample.transmission=sample.low*sample.veil
    var mu := ray.y
    var mass := 1./sqrt(mu*mu+.0008)
    var normal := 1353.*pow(.7,pow(mass,.678))
    var scattered := 112.*pow(mu,.65)
    sample.clear=normal*mu+scattered
    sample.beam=normal*sample.transmission
    # Some intercepted beam returns as skylight. Deep rain/fog absorbs more.
    var return_fraction: float=.24*(1.-.62*air.fog)/(1.+.45*air.rain)
    sample.diffuse=scattered*(.55+.45*sample.veil)+normal*mu*(1.-sample.transmission)*return_fraction
    sample.horizontal=sample.beam*mu+sample.diffuse
    return sample
