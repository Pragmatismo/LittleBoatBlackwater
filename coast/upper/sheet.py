"""Plot the actual game chart, with grid north up. Run with game/upper as argument."""
import base64,gzip,sys,io
from pathlib import Path
from PIL import Image
import cairosvg
data=Path(sys.argv[1])
buf=io.BytesIO()
Image.frombytes('RGB',(3000,2000),gzip.decompress((data/'chart.bin').read_bytes())).save(buf,'PNG')
png=base64.b64encode(buf.getvalue()).decode()
navy='#133d43'
paper='#fbf6e7'
warm='#ae492d'
s=['<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="2020" height="1680">']
def box(x,y,w,h,c,r=0):
    s.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{c}" rx="{r}"/>')
def text(x,y,t,size=22,color=navy,weight=400,anchor='start',family='Sans'):
    s.append(f'<text x="{x}" y="{y}" font-family="DejaVu {family}" font-size="{size}" fill="{color}" font-weight="{weight}" text-anchor="{anchor}">{t}</text>')
def line(x,y,a,b,col,width=2):
    s.append(f'<path d="M{x},{y} L{a},{b}" stroke="{col}" stroke-width="{width}" opacity="{.16 if width==1 else 1}"/>')
def dot(x,y,r,col):
    s.append(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{col}"/>')
box(0,0,2020,1680,paper)
text(56,48,'L I T T L E   B O A T   I N   T H E   B L A C K W A T E R',21,'#147167',700)
text(54,112,'The upper estuary',56,navy,700,'start','Serif')
text(1964,54,'MALDON    /    OSEA    /    LAWLING CREEK',22,navy,700,'end')
text(1964,105,'Continuous sailing area     •     9.29 × 6.90 km',26,navy,400,'end')
# Area spanned by the map E584100–594100 (local east 100..10100).
s.append('<clipPath id="frame"><rect x="50" y="145" width="1920" height="1382.4"/></clipPath>')
s.append(f'<g clip-path="url(#frame)"><image x="30.8" y="145" width="2304" height="1536" xlink:href="data:image/png;base64,{png}"/>')
def xy(x,y):return 30.8+.192*x,145+.192*y
for x in range(1000,10001,1000):
    a,b=xy(x,0)
    line(a,b,a,b+1382,'#102f38',1)
for y in range(1000,7200,1000):
    a,b=xy(100,y)
    line(a,b,a+1920,b,'#102f38',1)
def frame(x,y,w,h,color,sw=3):
    a,b=xy(x,y)
    s.append(f'<rect x="{a}" y="{b}" width="{w*.192}" height="{h*.192}" stroke="{color}" stroke-width="{sw}" fill="none" stroke-dasharray="10 7"/>')
frame(460,260,9290,6900,paper)
frame(1442,1442,2240,1280,warm,4)
def place(label,x,y,u,v,num=None):
    a,b=xy(x,y)
    c,d=xy(u,v)
    color=warm if num else navy
    w=sum(7.5 if l in 'i .lrjtI' else 20 if l in 'WwMm' else 14.7 for l in label)+27
    w+=34 if num else 0
    line(a,b,c,d,paper,5)
    line(a,b,c,d,color,2)
    dot(a,b,7,paper)
    dot(a,b,4.5,color)
    box(c-w/2,d-21,w,42,color,7)
    if num:
        dot(c-w/2+21,d,15,paper)
        text(c-w/2+21,d+7,str(num),20,color,700,'middle')
    text(c+(15 if num else 0),d+7,label,21,paper,700,'middle')
place('River Chelmer',1250,1680,1030,1160)
place('Hythe Quay',1788,2140,885,2420,3)
place('Promenade Park',2360,2456,2120,3070)
place('Heybridge Basin',3206,2163,2710,1030)
place('Osea Leisure Park',4530,1700,4240,630)
place('Goldhanger Creek',7260,1480,7210,630)
place('The Stumble',5900,2108,5440,1430)
place('Northey Island',3910,2720,3920,2660)
place('Southey Creek',4560,3740,4210,4210)
place('Osea Island',7600,3228,7470,2650,4)
place('Marconi SC',9210,3110,9080,3630)
place('Mundon Stone Point',7443,4317,6060,3920)
place('Lawling Creek',6630,5150,5660,4890)
place('Steeple Bay Holiday Park',7990,4850,8750,4390)
place('Mayland Creek',7800,5470,8680,5620)
place('Mundon Creek',5790,6340,5120,5780)
place('Blackwater Marina',6335,6340,4930,6830,5)
place('Maylandsea',6670,6450,7300,6850)
box(112,1066,648,393,paper,12)
text(148,1119,'Reading the coast',31,navy,700,'start','Serif')
for i,(color,label) in enumerate([('#926649','Defences'),('#d7c6a1','Tidal flat'),('#414b49','Buildings'),('#a6b285','Saltmarsh'),('#205e70','Channel'),('#fff0c0','Causeway')]):
    x=149+(i%3)*201
    y=1160+(i//3)*47
    box(x,y-19,28,22,color)
    text(x+38,y,label,21)
line(149,1238,721,1238,'#cacbb3')
text(149,1276,'Red frame    Maldon &amp; Heybridge, 1 m terrain',22,navy,700)
text(149,1316,'White frame    Sailing limit, 4 m regional terrain',21)
text(149,1356,'Keys 3, 4 and 5 start a trip at the marked berths.',21)
for i in range(4):box(150+i*96,1391,96,14,navy if i%2==0 else '#bfc3ad')
for i,n in enumerate(['0','1','2 km']):text(150+i*192,1431,n,19)
text(688,1397,'N',20,navy,700,'middle')
s.append(f'<path d="M688 1404 l-15 38 15 -10 15 10 z" fill="{navy}"/></g>')
text(54,1576,'Landmarks and sea banks are approximate. Depths include modelled channels. The chart shows terrain at all tides.',24)
text(54,1633,'© OpenStreetMap contributors  •  openstreetmap.org/copyright  •  ODbL     /     © Environment Agency  •  OGL v3',20)
text(1964,1633,'GAME USE ONLY',21,warm,700,'end')
s.append('</svg>')
for path,w in [('Blackwater-Chart.png',2020),('proof.png',1100)]:
    cairosvg.svg2png(bytestring=''.join(s).encode(),write_to=path,output_width=w,output_height=round(w*1680/2020))
