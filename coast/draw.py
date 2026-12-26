"""Build the design map from the Geofabrik Essex OSM extract. See README.md."""
from pathlib import Path
import json, sys
import shapely as sh
import cairosvg

# British National Grid coordinates throughout. For the overview only, close
# the extract inland and across the small break on the Bradwell shore.
features = json.load(open(sys.argv[1]))
lines = sorted(sh.line_merge(sh.MultiLineString([p for t,_,p in features if t=='c'])).geoms,key=lambda g:-g.length)
main = sh.Polygon(list(lines[1].coords)+list(lines[0].coords)+[(558000,238000),(558000,173000)]).buffer(0)
islands = [sh.Polygon(g).buffer(0) for g in lines[2:] if g.is_closed and g.length>360]
ink='#143b43'
paper='#faf6e9'
sea='#93c9cc'
land='#e9e4cb'
red='#ab422e'
green='#00625e'
s=['<svg xmlns="http://www.w3.org/2000/svg" width="1800" height="1130" viewBox="0 0 1800 1130"><title>Little Boat in the Blackwater • Essex game areas</title>']
def box(x,y,w,h,c,stroke='none',sw=0,other=''):
    s.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{c}" stroke="{stroke}" stroke-width="{sw}" {other}/>')
def text(x,y,label,size=18,col=ink,weight=400,anchor='start',serif=False):
    family='DejaVu Serif' if serif else 'DejaVu Sans'
    s.append(f'<text x="{x}" y="{y}" font-family="{family}" font-size="{size}" font-weight="{weight}" text-anchor="{anchor}" fill="{col}">{label}</text>')
def path(points,color,width,fill='none',extra=''):
    d='M'+' '.join('%.1f,%.1f'%p for p in points)
    s.append(f'<path d="{d}" fill="{fill}" stroke="{color}" stroke-width="{width}" stroke-linejoin="round" {extra}/>')
def plate(x,y,w,h,e,n,k,small=False):
    def project(a,b):return (x+(a-e)*k,y+(n-b)*k)
    clip=sh.box(e,n-h/k,e+w/k,n)
    box(x,y,w,h,sea)
    s.append(f'<clipPath id="c{x}"><rect x="{x}" y="{y}" width="{w}" height="{h}"/></clipPath><g clip-path="url(#c{x})">')
    polygons=[]
    for g in [main]+islands:
        if not g.intersects(clip):continue
        for f in sh.get_parts(g.intersection(clip)):
            if f.geom_type=='Polygon' and f.area*k*k>2:
                polygons.append([project(a,b) for a,b in f.simplify(.78/k).exterior.coords])
    if not small:
        for width,c in [(18,'#abd6d1'),(9,'#c2ded0')]:
            for p in polygons:path(p,c,width)
    for p in polygons:path(p,'#507f74',.85,land)
    for t,name,pts in features:
        if t!='r':continue
        for f in sh.get_parts(sh.LineString(pts).intersection(clip).intersection(main)):
            if f.geom_type=='LineString':path([project(a,b) for a,b in f.simplify(1/k).coords],'#589fa8',.88 if small else 2.5)
    if not small:
        for i in range(584000,611000,2000):
            a=project(i,n)[0]
            box(a,y,1,h,'#406366',other='opacity=".14"')
        for i in range(202000,218000,2000):
            b=project(e,i)[1]
            box(x,b,w,1,'#406366',other='opacity=".14"')
    s.append('</g>')
    box(x,y,w,h,'none',ink,1.6)
    return project

box(0,0,1800,1130,paper)
text(48,47,'L I T T L E   B O A T   I N   T H E   B L A C K W A T E R',16,green,700)
text(44,111,'The Blackwater estuary',55,ink,700,serif=True)
text(1754,57,'ESSEX   /   WORLD DESIGN',18,green,700,'end')
text(1754,101,'Playable reaches and potential landmark areas',23,ink,400,'end')
P=plate(46,148,1254,756,582000,217200,.044)
I=plate(1336,148,418,391,571000,233000,.007,True)
u,v=I(582000,217200)
box(u,v,199.5,120.27,'none',red,3)
text(1350,174,'ESSEX COAST',15,ink,700)
text(1381,229,'Colchester',14)
text(1644,202,'Harwich',13)
text(1638,317,'Clacton',14)
text(1480,494,'Southend',14)
text(1716,409,'NORTH',14,ink,700,'end')
text(1716,430,'SEA',14,ink,700,'end')
box(1340,497,260,36,paper)
text(1350,522,'Red frame shows the main map',14)
# The dotted outline is a design suggestion. The two locations load separately.
box(173,292,963,520,'none',ink,2.4,'stroke-dasharray="12 7"')
box(187,277,287,30,ink)
text(198,298,'PROPOSED PLAY AREA',16,paper,700)
def area(e,n,a,b,name,num,dx,dy,built=False):
    x,y=P(e,n)
    w,h=a*.044,b*.044
    c=red if built else green
    box(x-w/2,y-h/2,w,h,c,other='opacity=".13"')
    box(x-w/2,y-h/2,w,h,'none',c,4 if built else 3,'' if built else 'stroke-dasharray="6 4"')
    px,py=x+dx,y+dy
    path([(x+w*.45*(1 if dx>=0 else -1),y+h*.45*(1 if dy>=0 else -1)),(px,py)],c,2)
    length=round(11.7*len(name)+49)
    left=px-16 if dx>=0 else px-length+16
    box(left,py-17,length,35,c,other='rx="5"')
    text(left+10,py+6,num,15,'#fff1cc',700)
    text(left+37,py+6,name,17,'white',700)
area(586030,206680,1750,1100,'Maldon','2',-21,66,True)
area(597285,211392,1360,675,'Tollesbury Fleet','1',-38,-56,True)
area(587040,207050,910,850,'Heybridge Basin','A',51,-69)
area(591620,207000,2100,1590,'Osea Island','B',71,70)
area(599605,208220,1920,2140,'Bradwell','C',46,77)
area(600990,212680,2100,1330,'West Mersea','D',62,-72)
area(603130,208130,1050,1200,'St Peter’s','E',58,6)
text(699,572,'B L A C K W A T E R',21,ink,700,'middle',True)
text(577,229,'Salcott',16)
text(472,462,'Goldhanger',17,ink,400,'middle')
text(254,391,'Tolleshunt D’Arcy',16)
text(73,427,'Langford',15)
text(420,771,'Maylandsea',16)
text(733,722,'St Lawrence',16)
text(942,230,'M E R S E A   I S L A N D',15,ink,700)
text(1192,455,'Colne',19,ink,400,'middle',True)
text(880,857,'D E N G I E',20,ink,400,'middle',True)
for i in range(4):box(81+44*i,854,44,9,ink if i%2==0 else paper,ink,1)
for i in (0,2,4):text(81+i*44,883,str(i)+(' km' if i==4 else ''),14,ink,700,'middle')
text(1241,202,'N',20,ink,700,'middle')
path([(1241,212),(1226,262),(1241,251),(1256,262),(1241,212)],ink,1,ink)
text(1337,598,'Reading the boxes',25,ink,700,serif=True)
for i,(c,t,desc) in enumerate([(red,'Playable now','Separate reaches. Switch with 1 or 2.'),(green,'Suggested landmarks','Places to build in more detail later.'),(ink,'Proposed play area','Marsh, mud and open water between.')]):
    y=640+i*91
    box(1339,y-15,34,23,'none',c,3,'' if i==0 else 'stroke-dasharray="7 4"')
    text(1390,y+4,t,19,c,700)
    text(1338,y+37,desc,17)
box(46,935,1708,2,'#9caea2')
text(47,981,'1   Tollesbury Fleet',24,red,700)
text(47,1019,'Follow the buoy pairs past the old timbers and the saltmarsh creeks.',19)
text(910,981,'2   Maldon',24,red,700)
text(910,1019,'Round the prom at Byrhtnoth and head up to the barges at the Hythe.',19)
text(48,1085,'© OpenStreetMap contributors   •   openstreetmap.org/copyright   •   ODbL   /   Geofabrik Essex   /   British National Grid',15)
text(1752,1085,'Approximate zones   •   Game use only',16,ink,700,'end')
s.append('</svg>')
out=Path('Essex-Coast.svg')
out.write_text('\n'.join(s))
cairosvg.svg2png(url=str(out),write_to='Essex-Coast.png')
cairosvg.svg2png(url=str(out),write_to='preview.png',output_width=1120,output_height=703)
