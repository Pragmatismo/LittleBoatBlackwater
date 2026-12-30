## Run from the repo root with godot --headless --path game --script ../lab/weather/check.gd
extends SceneTree
const Wx = preload("res://weather/atmosphere.gd")

func _initialize():
    var wx := Wx.new()
    for sample in [[308,1,2,3,4],range(200,215)]:
        var average := Vector3.ZERO
        var months := []
        for m in 12: months.append(Vector4.ZERO)
        var year := 2026 if sample[0]==308 else 2032
        for k in sample:
            wx.set_pattern(Wx.SEASON,k,0)
            var start := Wx.A.stamp(year,1,1)
            var count := (Wx.A.stamp(year+1,1,1)-start)/900
            var month := 1
            var end := Wx.A.stamp(year,2,1)
            var wet := 0
            var today := 0.
            var total := 0.
            var speed := 0.
            for i in count:
                var utc := start+900*i
                if utc>=end:
                    month+=1
                    end=Wx.A.stamp(year,month+1,1) if month<12 else Wx.A.stamp(year+1,1,1)
                var a := wx.field(utc,Wx.ORIGIN)
                months[month-1]+=Vector4(a.rain*.25,a.temperature,a.wind_speed*Wx.KNOTS,1.)
                total+=a.rain*.25
                today+=a.rain*.25
                speed+=a.wind_speed*Wx.KNOTS
                if i%96==95:
                    if today>=1.: wet+=1
                    today=0.
            print("%d seed %04d    %.1f mm    %d wet days    %.2f kn"%[year,k,total,wet,speed/count])
            average+=Vector3(total,wet,speed/count)/sample.size()
            if year>2026: year+=1
        print("Mean    %.1f mm    %.1f wet days    %.2f kn"%[average.x,average.y,average.z])
        for i in 12:
            var m: Vector4=months[i]
            print("%02d   %.1f mm   %.1f C   %.2f kn"%[i+1,m.x/sample.size(),m.y/m.w,m.z/m.w])
    quit()
