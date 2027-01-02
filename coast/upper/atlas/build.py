"""Build the self-contained planning map with Python, Pillow and NumPy."""
from pathlib import Path
import json, gzip, base64, io, math
import numpy as np
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parent
game = root.parents[2] / 'game'
def read(name):
    return gzip.decompress((game/'upper'/(name+'.bin')).read_bytes())

data = json.loads((root/'sites.json').read_text())
# Cuts run between two points on the perimeter of the remaining patch.
polys = {}
rest = [(460,260),(9750,260),(9750,7160),(460,7160)]
def cut(key,*line):
    global rest
    for x,y in (line[0],line[-1]):
        if (x,y) in rest:
            continue
        for i,(a,b) in enumerate(rest):
            c,d = rest[(i+1)%len(rest)]
            if min(a,c)<=x<=max(a,c) and min(b,d)<=y<=max(b,d) and (x-a)*(d-b)==(y-b)*(c-a):
                rest.insert(i+1,(x,y))
                break
    j = rest.index(line[0])
    r = rest[j:]+rest[:j]
    k = r.index(line[-1])
    polys[key] = r[:k]+list(line[:0:-1])
    rest = list(line[:-1])+r[k:]

# River centre to fields behind the Hythe, then around the park.
cut('02',(1790,7160),(2060,3680),(1680,2570),(1780,2290),(1820,2100),(1580,1830),(1180,1680),(860,1560),(460,1450))
cut('03',(2790,7160),(2730,3800),(2770,3020),(2830,2750),(2640,2390),(2330,2310),(2010,2320),(1820,2100))
cut('01',(2330,2310),(2450,1760),(2300,1230),(2240,260))
cut('04',(2830,2750),(3370,2430),(3560,1740),(3680,1340),(3520,970),(3540,260))
cut('05',(3560,1740),(3880,1550),(4270,1720),(4930,2240),(5050,1710),(5010,1080),(4930,260))
cut('06',(5050,1710),(5350,1850),(5700,1700),(6410,1310),(7230,1100),(7940,840),(8240,260))
cut('07',(2790,7160),(4380,7160),(4720,4890),(4790,3710),(5200,3200),(4930,2240))
cut('08',(5200,3200),(5700,3020),(6260,3250),(7170,3530),(7940,3550),(8750,3130),(9100,2860),(9750,2820))
cut('11',(7940,3550),(8410,4050),(8950,3940),(9750,4090))
cut('13',(7940,3550),(7590,4320),(7280,4670),(7460,5110),(7390,6120),(7510,7160))
cut('15',(7280,4670),(6800,5200),(6660,5630),(6230,6180),(6150,6450),(5980,6630),(5900,7160))
cut('14',(6800,5200),(6390,5270),(5710,5000),(4720,4890))
polys['12'] = rest
def inside(poly,x,y):
    return sum((b>y)!=(d>y) and x<a+(y-b)*(c-a)/(d-b)
               for (a,b),(c,d) in zip(poly,poly[1:]+poly[:1]))%2
area = 0
for key,p in polys.items():
    cross = sum(a*d-b*c for (a,b),(c,d) in zip(p,p[1:]+p[:1]))
    assert cross>0,key
    area += cross/2
    for name,x,y,*_ in data[key]['sites']:
        assert inside(p,x,y), (key,name)
assert area == 9290*6900
bed = np.frombuffer(b''.join(read('bed%d'%i) for i in range(5)), '<f4').reshape(2000,3000)
wet = np.asarray(Image.open(root.parent/'wet.png'))
idx = np.select([wet==0,wet<980,wet<4400,bed>0.7,bed>-.4,bed>-1.6],[0,1,2,3,4,5],6)
colors = ['efe9d7','c8ce9c','9eb999','d7c7a8','b1caca','77adb5','438597']
im = Image.fromarray(np.array([list(bytes.fromhex(c)) for c in colors],np.uint8)[idx])
d = ImageDraw.Draw(im)
s,b = [json.loads(read(n)) for n in ['shore','banks']]
def points(p):
    return [(x/4,y/4) for x,y in p]
for _,p in s['parks']:
    d.polygon(points(p),'#c8d4ac','#859f80')
for p in s['lakes']:
    d.polygon(points(p),'#84b9c1')
for x,y in s['trees']:
    d.ellipse((x/4-1,y/4-1,x/4+1,y/4+1),'#acb68a')
for x,y,w,h,_,r,_ in s['buildings']:
    u,v = math.cos(r),math.sin(r)
    d.polygon(points([(x+i*u-j*v,y+i*v+j*u) for i,j in [(-w/2,-h/2),(w/2,-h/2),(w/2,h/2),(-w/2,h/2)]]),'#bb9c84')
for line in b['paths']:
    d.line(points(line[-1]),'#b6986f')
for line in b['banks']+b['walls']:
    d.line(points(line[-1]),'#637c65',2)
for p in s['roads']+s['piers']:
    d.line(points(p),'#735942',2)
buf = io.BytesIO()
im.crop((115,65,2438,1790)).save(buf,'WEBP',quality=84)
html = (root/'template.html').read_text().replace('@IMAGE@',base64.b64encode(buf.getvalue()).decode())
html = html.replace('@POLYS@',json.dumps(polys)).replace('@DATA@',json.dumps(data,ensure_ascii=False).replace('<','\\u003c'))
html = html.replace('@NOTICE@',(game/'NOTICE.txt').read_text().split('Ship’s library')[0])
(root/'Blackwater.html').write_text(html)
