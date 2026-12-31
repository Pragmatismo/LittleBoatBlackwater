"""Generate the reference plate using the same offsets and equilibria as the tank."""
import json
import math
from tank import DEFAULT, HERE, evaluate, lines

s = json.loads(DEFAULT.read_text())
h = s["hull"]
stations = lines(h)
solo = evaluate(s,"solo")
crew = evaluate(s,"party")
crowd = evaluate(s,"starboard")
ink,grey,red,sea,gold = "#153d42","#486769","#a94126","#00777b","#ffbd55"
out = ['''<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="940" viewBox="0 0 1200 940">
<title>Aquarius A1 • trial waterlines and weight transfer</title>
<desc>Side profile with solo and laden waterlines. Two views from astern compare the same four passengers seated and standing to starboard.</desc>
<rect width="1200" height="940" fill="#faf5e8"/>''']


def text(x,y,t,size=18,c=ink,font="DejaVu Sans",anchor="start"):
    out.append(f'<text x="{x}" y="{y}" font-family="{font}" font-size="{size}" text-anchor="{anchor}" fill="{c}">{t}</text>')


def path(points, fill="none", stroke=ink, width=2, dash=""):
    attr = f' stroke-dasharray="{dash}"' if dash else ""
    pairs = " ".join(f"{x:.1f},{y:.1f}" for x,y in points)
    tag = "polyline" if fill=="none" else "polygon"
    out.append(f'<{tag} points="{pairs}" fill="{fill}" stroke="{stroke}" stroke-width="{width}" stroke-linejoin="round"{attr}/>')


def dot(x,y,r,fill):
    out.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="{fill}" stroke="{ink}" stroke-width="1.5"/>')


def profile(z,y):
    return (615+132*z,380-132*y)


def draw(p, *a):
    path([profile(*point) for point in p],*a)


text(54,46,"LITTLE BOAT IN THE BLACKWATER     /     ENGINEERING STUDY",16,grey)
text(1146,46,"07 A   •   PLATE 01",16,grey,anchor="end")
path([(54,65),(1146,65)],stroke=grey,width=1)
text(54,120,"Aquarius  /  Where she floats",43,ink,"DejaVu Serif")
for y,c,label,style in [(98,sea,"Solo", ""),(127,red,"Four guests and bags","10 6")]:
    path([(844,y-6),(914,y-6)],stroke=c,width=3,dash=style)
    text(931,y,label,17,c)
# Outline in old body coordinates. Show actual keel and rail, simplified topsides.
draw([(a[-1][2],a[-1][1]) for a in stations]+[(a[0][2],a[0][1]) for a in reversed(stations)],"#e1deca")
draw([(a[-2][2],a[-2][1]) for a in stations]+[(a[-4][2],a[-4][1]) for a in reversed(stations)],ink)
draw([(-2.37,.90),(-1.52,1.50),(.55,1.58),(.60,.715)],"#e1deca")
draw([(-2.22,.93),(-1.49,1.42),(-.87,1.44),(-1.19,.895)],"#8fbcb9")
draw([(-1.10,.89),(-.78,1.445),(-.20,1.473),(-.08,.81)],"#8fbcb9")
dot(*profile(.228,1.16),19,"#8fbcb9")
draw([(-1.57,1.53),(.61,1.61)],"none",ink,7)
draw([(-1.46,1.585),(.45,1.66)],"none",sea,4)
draw([(-3.61,1.14),(-3.88,1.72),(-3.05,1.53),(-3,1.02)],"none",grey,3)
draw([(2.59,.7),(2.63,1.01),(3.30,1.01),(3.30,.68)],"none",grey,3)
draw([(1.37,.72),(1.83,.72),(2.10,1.58),(1.94,1.58),(1.74,.97),(1.37,.97)],"#c47b52")
draw([(.70,.74),(.73,1.28),(1.05,1.26),(1.12,.72)],"#71908d")
draw([(1.16,-.24),(1.48,-.24),(1.48,0),(1.16,0)],gold)
draw([(2.39,-.50),(2.46,-.75),(2.47,-.93),(2.53,-.93),(2.54,-.50)],ink)
draw([(2.205,-.756),(2.60,-.756)],"none",ink,13)
draw([(2.62,-.625),(2.62,-.885)],"none",ink,4)
for r,c,dash in [(solo,sea,""),(crew,red,"10 6")]:
    draw([(z,r["line"]+math.tan(math.radians(r["trim"]))*z) for z in (-4.18,3.98)],"none",c,3,dash)
draw([(-3.97,0),(3.82,0)],"none",grey,1,"3 5")
text(66,366,"OLD PAINT LINE",14,grey)
draw([(1.32,.02),(1.32,.27),(.98,.27)],"none",grey,1.5)
text(733,350,"E100",16,ink,anchor="end")
text(54,480,"Side view   /   Centreline cuts through the water surface",18)
text(54,511,"Deepest point at the drive",18,grey)
text(323,511,f'{solo["deepest"]:.3f} m solo',18,sea)
text(478,511,f'{crew["deepest"]:.3f} m with guests',18,red)
path([(54,541),(1146,541)],stroke=grey,width=1)
for centre,r,name in [(321,crew,"Seated"),(873,crowd,"Standing to starboard")]:
    text(centre,586,name,26,ink,"DejaVu Serif","middle")
    slope = math.tan(math.radians(r["heel"]))
    scale = 146/math.hypot(1,slope)
    def xy(x,y):
        return centre+scale*(x+slope*y), 744-scale*(y-slope*x)
    section = stations[6]
    cross = [xy(-x,y) for x,y,z in reversed(section)] + [xy(x,y) for x,y,z in section]
    path(cross,"#e1deca",ink,2.6)
    water = 744-scale*(r["line"]+.64*math.tan(math.radians(r["trim"])))
    path([(centre-230,water),(centre+230,water)],"none",sea,3)
    # B and G are projected from the entire vessel.
    g = xy(r["gx"],r["gy"])
    b = xy(r["bx"],r["by"])
    path([g,b],"none",ink,1.4,"4 3")
    for (x,y),c,k in [(g,gold,"G"),(b,"#66c7c0","B")]:
        dot(x,y,6.5,c)
        text(x+13,y+6,k,17)
    side = "port" if r["heel"]<0 else "starboard"
    text(centre,855,f'{abs(r["heel"]):.2f}° to {side}    /    {r["kg"]:,.0f} kg',19,red,anchor="middle")
text(600,898,"From astern   •   G  centre of gravity    /    B  centre of buoyancy    /    section near the companionway",16,grey,anchor="middle")
text(600,924,"A1 study geometry with schematic fittings. Static game model only.",15,grey,anchor="middle")
out.append("</svg>")
(HERE / "waterlines.svg").write_text("\n".join(out)+"\n")
