"""Offline habitat screening. From repo root run python3 coast/upper/habitats.py."""
import gzip
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

import numpy as np
from PIL import Image, ImageDraw, ImageFont

here = Path(__file__).resolve().parent
game = here.parents[1] / 'game'


def read(name):
    return gzip.decompress((game / 'upper' / (name + '.bin')).read_bytes())


with TemporaryDirectory() as tmp:
    path = Path(tmp) / 'levels'
    subprocess.run(['godot', '--headless', '--path', game, '--script',
                    here / 'habitat_tide.gd', '--', path], check=True)
    levels = np.sort(np.fromfile(path, '<f8'))
assert levels.size == 35040 and np.isfinite(levels).all()
bed = np.frombuffer(b''.join(read('bed%d' % i) for i in range(5)), '<f4').reshape(2000, 3000)
sill = np.frombuffer(read('spill'), 'u1').reshape(bed.shape)
threshold = np.maximum(bed, (sill.astype(float) - 52) * .05)
wet = levels.size - np.searchsorted(levels, threshold, side='right')
wet[sill == 255] = 0
assert np.all(wet[bed > levels[-1]] == 0)
# Save exact connected wet samples, independently of the display breaks.
Image.fromarray(wet.astype('uint16')).save(here / 'wet.png')
assert np.array_equal(np.array(Image.open(here / 'wet.png')), wet)
ink, paper = '#173b42', '#faf6e9'
labels = ['No wet sample', 'Up to 2%', '2–10%', '10–25%', '25–90%', 'Over 90%']
palette = ['ede8d8','a6b477','53886b','83c2ab','bba895','477d91']
idx = np.searchsorted([0,.02,.10,.25,.90], wet / levels.size)
base = Image.fromarray(np.array([list(bytes.fromhex(c)) for c in palette], np.uint8)[idx])
banks, shore = json.loads(read('banks')), json.loads(read('shore'))
draw = ImageDraw.Draw(base)
for line in banks['banks'] + banks['walls']:
    draw.line([(x/4,z/4) for x,z in line[-1]], fill=ink, width=3)
for x,z,*_ in shore['buildings']:
    draw.rectangle((x/4-1,z/4-1,x/4+1,z/4+1),fill='#ad9d83')
for x,z in shore['trees']:
    draw.ellipse((x/4-2,z/4-2,x/4+2,z/4+2),fill='#657245')
sheet = Image.new('RGB',(1800,1360),paper)
sheet.paste(base.crop((0,0,2500,1850)).resize((1500,1110), Image.Resampling.LANCZOS),(40,120))
pen = ImageDraw.Draw(sheet)


def write(x,y,label,sz=20,font='Sans',color=ink,anchor='lm'):
    pen.text((x,y), label, font=ImageFont.truetype('DejaVu'+font+'.ttf',sz),
             fill=color,anchor=anchor)


write(40,46,'Upper Blackwater   /   The reach of the tide',40,'Serif')
write(40,92,'2026    •    Share of quarter-hours with tidal access    /    Astronomical model    /    Habitat screening only',23)
write(1740,50,'N  ↑',26,'Sans-Bold')
pen.rectangle((109,159,1502,1194),outline='#897965',width=2)
names = ['Chelmer','Hythe','Prom','Heybridge','Leisure Park','Goldhanger','Northey','North channel','Osea south','East point','Marconi','Lawling','Steeple Bay','Mundon','Maylandsea']
spots = [(1170,1620),(1750,2130),(2250,2530),(3190,2110),(4600,1380),(7110,950),(3720,3100),(6480,1880),(7440,3170),(8480,2420),(9120,3230),(6820,4470),(8200,4800),(5750,6210),(6450,6510)]
for i,(name,(x,z)) in enumerate(zip(names,spots),1):
    u,v = 40+x*.15,120+z*.15
    pen.ellipse((u-18,v-18,u+18,v+18),fill=ink,outline=paper,width=2)
    write(u,v,str(i),17,'Sans-Bold',paper,'mm')
    write(1560,165+42*i,'%02d   %s' % (i,name),19)
write(1560,151,'Field stops',24,'Serif-Bold')
for i,(label,c) in enumerate(zip(labels,palette)):
    y=885+41*i
    pen.rectangle((1560,y-11,1590,y+11),fill='#'+c,outline=ink)
    write(1601,y,label,18)
pen.line((1560,1160,1710,1160),fill=ink,width=4)
write(1560,1190,'1 km   •   grid north',17)
write(40,1264,'Dark lines   defences      /      Olive dots   trees      /      Tan dots   buildings      /      Outline   sailing limits',21)
write(40,1311,'© Environment Agency 2022 (OGL)  ·  © OpenStreetMap contributors (ODbL)  ·  See mapping notes for sources.   Not for navigation.',18)
sheet.save(here / 'habitats.png')
print(dict(zip(labels, np.bincount(idx.ravel()).tolist())))
