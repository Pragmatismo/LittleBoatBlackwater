"""Bake representative saltmarsh colonies. Run after habitats.py from repo root."""
from pathlib import Path
import csv
import gzip
import json
import numpy as np
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parents[2]
out = root/'game/upper'
with (root/'book/data/flora.psv').open() as source:
    rows = list(csv.DictReader(source, delimiter='|'))[:6]
assert [r['plant'] for r in rows] == ['Annual glasswort','Common cord-grass',
    'Common saltmarsh-grass','Sea purslane','Common sea-lavender','Sea aster']
curves = {r['plant']:[r[k] for k in ('green','flower','seed_or_fruit','standing')] for r in rows}
assert all(len(c)==12 and set(c)<=set('0123') for row in curves.values() for c in row)
(root/'game/book/flora.json').write_text(json.dumps(curves,indent=2)+'\n')


def read(name):
    return gzip.decompress((out/(name+'.bin')).read_bytes())


access = np.asarray(Image.open(Path(__file__).with_name('wet.png')))/35040
bed = np.frombuffer(b''.join(read('bed%d'%i) for i in range(5)), '<f4').reshape(access.shape)
shore, banks = [json.loads(read(k)) for k in ('shore','banks')]
mask = Image.new('L',(3000,2000))
pen = ImageDraw.Draw(mask)
for line in banks['paths']+banks['walls']+banks['banks']:
    pen.line([(x/4,z/4) for x,z in line[-1]],1,width=2)
for line in shore['roads']+shore['piers']+[shore['prom']]:
    pen.line([(x/4,z/4) for x,z in line],1,width=3)
for loop in shore['lakes']:
    pen.polygon([(x/4,z/4) for x,z in loop],1)
for x,z,w,d,*_ in shore['buildings']:
    r = np.hypot(w,d)/2+2
    pen.rectangle(((x-r)/4,(z-r)/4,(x+r)/4,(z+r)/4),1)
# Code 0 leaves upland to the old scenery, 7 reserves open or built ground.
code = np.where((access>0)|(np.asarray(mask)>0),7,0).astype('u1')
dz,dx = np.gradient(bed,4.)
z,x = np.where((access>0)&(access<.315)&(bed>.72)&(np.hypot(dx,dz)<.18)&(np.asarray(mask)==0))
rng = np.random.default_rng(1066)


def field(scale):
    tiles = rng.random((2000//scale,3000//scale),dtype=np.float32)
    return np.asarray(Image.fromarray(tiles).resize(mask.size,Image.Resampling.BILINEAR))[z,x]


# Broad stands broken by smaller colonies, with open mud towards the toe.
wet = access[z,x]
cover = .64*field(6)+.36*field(2)
mix = field(5)
flowers = field(3)
edge = wet+.09*(field(4)-.5)
species = np.where(edge>.148,np.where(mix<.53,1,2),np.where(mix<.52,3,4))
species = np.where((edge<.125)&(flowers>.69),np.where(mix<.49,5,6),species)
density = np.clip((cover-.18-.50*(wet/.315)**2)*2.6,0,1)
# Low three bits are species. High five bits are cover.
code[z,x] = np.where(density>.08,species+8*np.rint(31*density),7)
assert np.all(code[access==0]%8==np.where(np.asarray(mask)[access==0],7,0))
print('4 m cells by species',np.bincount(code.ravel()%8))
# Four cover fractions for the distance material, averaged over 8 m.
kind = code%8
channels = []
for ids in ([1],[2,3],[4],[5,6]):
    channel = np.where(np.isin(kind,ids),code//8,0).reshape(1000,2,1500,2)
    channels.append(np.rint(channel.mean(axis=(1,3))*255/31))
for name,values in [('flora',code),('canopy',np.stack(channels,axis=2))]:
    (out/(name+'.bin')).write_bytes(gzip.compress(values.astype('u1').tobytes(),mtime=0))
