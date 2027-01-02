"""Make a sparse 4 m verge and field-edge plan from the regional game layers."""
import csv
import gzip
import json
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parents[2]
out = root/'game/upper'
with (root/'book/data/flora.psv').open() as source:
    plants = {row['plant']:row for row in csv.DictReader(source, delimiter='|')}
names = ['Pedunculate oak','Willow','Blackthorn','Hawthorn','Red fescue','Cock’s-foot','Wild carrot','Common reed']
calendar = {name:[plants[name][ch] for ch in ['green','flower','seed_or_fruit','standing']] for name in names}
assert all(len(s)==12 and set(s)<=set('0123') for row in calendar.values() for s in row)
(root/'game/book/inland.json').write_text(json.dumps(calendar,indent=2,ensure_ascii=False)+'\n')


def read(name):
    return gzip.decompress((out/(name+'.bin')).read_bytes())


shore, banks = [json.loads(read(k)) for k in ('shore','banks')]
bed = np.frombuffer(b''.join(read('bed%d'%i) for i in range(5)), '<f4').reshape(2000,3000)
wet = np.asarray(Image.open(Path(__file__).with_name('wet.png')))
size = (3000,2000)
plan = Image.new('L',size)
pen = ImageDraw.Draw(plan)


def grid(line):
    return [(x/4,z/4) for x,z in line]


# The crest is often a footpath. Take the shoulders and adjacent margins.
for path in banks['paths']:
    pen.line(grid(path[-1]),1,width=4)
for bank in banks['banks']:
    pen.line(grid(bank[-1]),2,width=7)
for fence in banks['fences']:
    pen.line(grid(fence[-1]),3,width=3)
# Omit managed pitches, hard edges and crossing surfaces.
for name,poly in shore['parks']:
    pen.polygon(grid(poly),0)
for poly in shore['lakes']:
    pen.polygon(grid(poly),0)
for x,z,rx,rz in [(1863,2409,61,44),(2300,2479,46,11)]:
    pen.ellipse(((x-rx-6)/4,(z-rz-6)/4,(x+rx+6)/4,(z+rz+6)/4),0)
for line in shore['roads']+shore['piers']+[shore['prom']]:
    pen.line(grid(line),0,width=4)
for path in banks['paths']:
    pen.line(grid(path[-1]),0,width=max(2,int(path[3]/4)+2))
for wall in banks['walls']:
    pen.line(grid(wall[-1]),0,width=3)
for x,z,w,d,*_ in shore['buildings']:
    r = np.hypot(w,d)*.5+4
    pen.rectangle(((x-r)/4,(z-r)/4,(x+r)/4,(z+r)/4),0)
for _,(x,z),*_ in banks['benches']:
    pen.ellipse((x/4-1,z/4-1,x/4+1,z/4+1),0)
rng = np.random.default_rng(933)
source = np.asarray(plan)
z,x = np.where((source>0)&(wet==0)&(bed>0)&(bed<12))


def noise(n):
    field = Image.fromarray(rng.random((2000//n,3000//n),dtype=np.float32))
    return np.asarray(field.resize(size,Image.Resampling.BILINEAR))[z,x]


# Unconnected low hollows behind embankments are potential reed sites.
# Do not interpret the resulting groups as mapped botanical records.
band = source[z,x]
height = bed[z,x]
a,b = noise(7),noise(3)
kind = np.where((band==1)|(a<.45),5,6)
kind[(b>.72)&(height>2.4)] = 7
hedge = (band==3)&(height>2.6)&(a>.4)
kind[hedge] = np.where(b[hedge]>.5,3,4)
kind[(band==2)&(height<2.71)&(a>.75)] = 8
kind[(height<2.57)&(kind!=8)] = 0
kind[b<.21] = 0
codes = np.zeros_like(wet,dtype=np.uint8)
codes[z,x] = kind
assert not np.any(codes[wet>0])
print(dict(zip(names,np.bincount(codes.ravel(),minlength=9)[1:].tolist())))
(out/'inland.bin').write_bytes(gzip.compress(codes.tobytes(),mtime=0))
