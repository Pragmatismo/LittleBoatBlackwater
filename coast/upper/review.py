"""Draw a survey coverage and field-check sheet from the shipped layers."""
import gzip
import json
from pathlib import Path
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont

root = Path(sys.argv[1])
def unpack(name):
    return gzip.decompress((root/(name+'.bin')).read_bytes())

data = json.loads(unpack('banks'))
bed = np.frombuffer(b''.join(unpack('bed%d'%i) for i in range(5)),'<f4').reshape(2000,3000)
fine = np.frombuffer(b''.join(unpack('maldon%d'%i) for i in range(6)),'<f4').reshape(1281,2241)
mask = np.unpackbits(np.frombuffer(unpack('sounding_mask'),np.uint8),bitorder='little').reshape(bed.shape)
paper, ink, red, mint, gold = '#faf6e8','#103c42','#b84426','#53e4c6','#ffbf42'
sheet = Image.new('RGB',(1920,1860),paper)
pen = ImageDraw.Draw(sheet)

def text(x,y,t,sz=24,c=ink,style='Sans',anchor='lm',canvas=pen):
    font=ImageFont.truetype('DejaVu'+style+'.ttf',sz)
    canvas.text((x,y),t,c,font,anchor=anchor)

def label(canvas,x,y,t,sz=20):
    f=ImageFont.truetype('DejaVuSans-Bold.ttf',sz)
    r=f.getlength(t)/2+10
    canvas.rounded_rectangle((x-r,y-17,x+r,y+17),radius=5,fill=ink)
    canvas.text((x,y),t,paper,f,anchor='mm')

def colour(h):
    bands=['103149','164259','25627a','4f9099','9bada4','c4b697','dfcda9','acb684','849e75','a6b78c','c4c6a3']
    rgb=np.array([list(bytes.fromhex(c)) for c in bands])[np.digitize(h,[-5,-3,-1.7,-.8,-.1,.8,1.9,2.7,4.5,9.])]
    dy,dx=np.gradient(h)
    return Image.fromarray(np.clip(rgb*(1+.25*np.clip(dx+dy,-1,1))[:,:,None],0,255).astype(np.uint8))

def pin(d,p,r):
    x,y=p
    d.ellipse((x-r,y-r,x+r,y+r),gold,ink,width=3)

def scale(d,x,y,length,t):
    d.rectangle((x-10,y-28,x+length+10,y+10),ink)
    d.line((x,y,x+length,y),paper,3)
    text(x+length/2,y-14,t,16,paper,'Sans-Bold','mm',d)

text(52,48,'L I T T L E   B O A T    /    F I E L D   S H E E T     0 1',21,red,'Sans-Bold')
text(50,111,'The bed of the Blackwater',55,ink,'Serif-Bold')
text(1864,57,'UPPER ESTUARY     /     GRID NORTH ↑',22,ink,'Sans-Bold','rm')
text(1864,108,'Mint marks the 2012–13 multibeam survey',28,ink,'Sans','rm')
# Local E 400..10,000 and S 0..4,800. Use the sounding mask, never the tile bounds.
overview=colour(bed[:1200,100:2500])
survey=Image.fromarray(mask[:1200,100:2500]*169)
overview.paste(mint,(0,0,2400,1200),survey)
overview=overview.resize((1800,900),Image.Resampling.LANCZOS)
d=ImageDraw.Draw(overview)
def xy(p):return ((p[0]-400)*.1875,p[1]*.1875)
for line in data['banks']+data['walls']:
    d.line([xy(p) for p in line[-1]],'#855739',2)
d.line([xy(p) for p in [(460,4800),(460,260),(9750,260),(9750,4800)]],paper,3)
d.rectangle([xy((1442,1442)),xy((3682,2722))],outline=red,width=4)
for t,x,y in [('Maldon',1320,2490),('Heybridge',2840,1250),('Northey',3970,2920),('Osea',7440,2660),
              ('Goldhanger Creek',6830,720),('Marconi SC',9280,3370),('Lawling Creek',6410,4460),('Osea Leisure Park',4690,850)]:
    label(d,*xy((x,y)),t)
for road in json.loads(unpack('shore'))['roads']:
    d.line([xy(p) for p in road],paper,3)
scale(d,50,850,188,'1 km')
sheet.paste(overview,(60,165))
text(60,1104,'White   Sailing limit & tidal roads       /       Brown   Defences       /       Red frame   1 m terrain',22,ink,'Sans-Bold')
text(1860,1104,'4 m grid elsewhere',23,ink,'Sans','rm')
text(60,1183,'The walk opposite Maldon',36,ink,'Serif-Bold')
text(1205,1183,'Heybridge Sea Lock',36,ink,'Serif-Bold')

def detail(x,z,w,h,width,lock=False):
    height=round(width*h/w)
    # Below the southern seam, sample the 4 m bed just as the boat does.
    from scipy.ndimage import map_coordinates
    row,col=np.mgrid[z:z+h,x:x+w]
    terrain=map_coordinates(bed,[(row-2)/4,(col-2)/4],order=1)
    count=min(h,2723-z)
    terrain[:count]=fine[z-1442:z-1442+count,x-1442:x-1442+w]
    panel=colour(terrain).resize((width,height),Image.Resampling.BICUBIC)
    d=ImageDraw.Draw(panel)
    def pt(p):return ((p[0]-x)*width/w,(p[1]-z)*height/h)
    def trace(points,c,n):
        d.line([pt(p) for p in points],c,n,joint='curve')
    for feat in data['banks']+data['walls']:
        trace(feat[-1],'#835238',7 if lock else 4)
    for path in data['paths']: trace(path[-1],paper,5 if lock else 2)
    for path in data['paths']:
        if path[1].endswith('FP 39'): trace(path[-1],red,6 if lock else 5)
    for arm in data['arms']: trace(arm,ink,7)
    a,b,c=np.array(data['lock'])
    delta=c-a
    edge=np.array([-delta[1],delta[0]])/np.linalg.norm(delta)
    if lock:
        trace([a,c],ink,47)
        trace([a,c],'#498591',40)
        for gate in (a,b,c):
            trace([gate+edge*4,gate-edge*4],gold if gate is c else paper,5)
        label(d,150,90,'Basin',18)
        label(d,557,139,'River',18)
        scale(d,42,455,round(width*20/w),'20 m')
    else:
        label(d,*pt((1740,2150)),'Hythe',17)
        label(d,*pt((2060,2610)),'Promenade Park',17)
        label(d,*pt((3210,2055)),'Sea lock',17)
        label(d,*pt((2750,2420)),'FP 39',17)
        scale(d,36,455,round(width*200/w),'200 m')
    for seat in data['benches']:pin(d,pt(seat[1]),10 if lock else 8)
    return panel

sheet.paste(detail(1445,1840,2220,944,1100),(60,1225))
sheet.paste(detail(3150,2126,112,80,655,True),(1205,1225))
text(60,1738,'Red   Footpath 39      /      Cream   Other paths      /      Gold dots   Mapped benches',21,ink,'Sans-Bold')
text(1205,1738,'Gold bar   Estimated outer gate',21,ink,'Sans-Bold')
pen.line((60,1780,1860,1780),'#afbdaf',2)
text(60,1820,'© OpenStreetMap contributors   ·   openstreetmap.org/copyright   ·   ODbL     /     © Environment Agency   ·   OGL v3',19)
text(1860,1820,'GAME ONLY    /    NOT FOR NAVIGATION',18,red,'Sans-Bold','rm')
sheet.quantize(240,dither=Image.Dither.NONE).save(sys.argv[2],optimize=True)
