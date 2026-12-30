"""Finish the upper Blackwater after bake.py and detail.py, using survey.py inputs."""
import gzip
import json
from pathlib import Path
import sys
import numpy as np
import rasterio
from rasterio.features import shapes
import shapely as sh
from scipy import ndimage as nd
from PIL import Image, ImageDraw
from bake_io import write

out = Path(sys.argv[1])
def unpack(name):
    return gzip.decompress((out/(name+'.bin')).read_bytes())

db = json.loads(unpack('shore'))
raw = np.load('dtm.npy')
bed = np.frombuffer(b''.join(unpack('bed%d'%i) for i in range(5)), '<f4').reshape(raw.shape).copy()
sonar = np.load('sonar.npy')
osm = json.load(open('waterfront.json'))
aims = json.load(open('aims.json'))
assert len(aims['features']) == aims['numberMatched']
bounds = sh.box(280,80,10000,7400)


def lines(g):
    if g.geom_type=='LineString':
        if g.length>.3:
            yield [[round(x,1),round(z,1)] for x,z in g.coords]
    elif hasattr(g,'geoms'):
        for child in g.geoms:
            yield from lines(child)


def coastal_band():
    # Retain each whole segment inside a 120 m shoreline corridor. Include
    # the promenade, the lock and the entire FP 39, including inland links.
    wet = nd.binary_propagation(seed, mask=raw<2.64)
    band = nd.distance_transform_edt(~wet)<30
    band[570:657,425:641] = True
    band[496:558,748:829] = True
    transform = rasterio.Affine.scale(4,4)
    return sh.union_all([sh.geometry.shape(g) for g,k in shapes(band.astype('uint8'),mask=band,transform=transform)]).intersection(bounds)


seed = np.zeros(raw.shape, bool)
seed[625,2250] = True
band = coastal_band()
sh.prepare(band)
paths, walls, banks, objects, gates, arms, fences = [],[],[],[],[],[],[]
widths = {'path':1.1, 'footway':1.6, 'cycleway':2.4, 'pedestrian':4., 'bridleway':2.4, 'track':2.8, 'steps':1.4}
for ident,t,p in osm:
    if len(p)==1:
        if t.get('lock_name')=='Heybridge Sea Lock':
            gates.append(p[0])
        elif band.contains(sh.Point(p[0])):
            objects.append((ident,t,p[0]))
        continue
    way = sh.LineString(p)
    if t.get('waterway')=='canal' and t.get('name')=='Chelmer and Blackwater Navigation':
        mouth = p[-1]
    if not band.intersects(way): continue
    kind = t.get('highway')
    ref = t.get('prow_ref','')
    if t.get('man_made')=='breakwater':
        arms.append(p)
    if t.get('barrier') in ('wall','fence') and not t.get('building'):
        for q in lines(way.intersection(band)):
            fences.append([ident,t['barrier'],q])
    if t.get('man_made')=='pier' or t.get('name') in ('The Stumble','Northey Island Causeway'): continue
    if kind not in widths and t.get('designation') not in ('public_footpath','public_bridleway'): continue
    if t.get('area')=='yes' or t.get('tunnel')=='yes': continue
    width = widths.get(kind,2.5)
    try: width = float(t.get('width',width))
    except ValueError: pass
    material = t.get('surface','')
    paint = 'hard' if material in ('asphalt','concrete','paving_stones') or kind=='pedestrian' else 'earth'
    if material in ('grass','ground','dirt') or kind=='path': paint = 'grass'
    if kind=='steps': paint='steps'
    for q in lines(way if ref.endswith('FP 39') else way.intersection(band)):
        paths.append([ident,ref,paint,min(5,max(.6,width)),q])

# AIMS lines reference defence alignments. Do not turn a grass flood bank
# into a masonry wall or span the opening of the sea lock with a solid face.
gates.sort()
assert len(gates)==2 and 32 < sh.distance(*map(sh.Point,gates)) < 36
axis = np.array(mouth)-gates[0]
axis /= np.linalg.norm(axis)
outer = (np.array(gates[0])+axis*55).round(1).tolist()
gates.append(outer)
opening = sh.LineString([gates[0],mouth]).buffer(4.1)
for f in aims['features']:
    t=f['properties']
    if t['protection_type'] not in ('Tidal','Coastal','Fluvial/Tidal'): continue
    kind = t['asset_sub_type']
    if kind not in ('Wall','Embankment','Flood Gate'): continue
    geom = sh.affinity.affine_transform(sh.geometry.shape(f["geometry"]),[1,0,0,-1,-584000,209000]).intersection(bounds)
    if kind=='Wall': geom = geom.difference(opening)
    crest = [round(z or 0.,2) for z in (t['actual_ucl'],t['actual_dcl'])]
    for q in lines(geom):
        dest = banks if kind=='Embankment' else walls
        dest.append([t['asset_id'],kind,*crest,q])

# Seat orientation is an estimate unless surveyed. Fit to local path and
# face the lower side. Use real positions only, even on the promenade.
paths_index = sh.STRtree([sh.LineString(p[-1]) for p in paths])
benches, crossings = [], []
def tangent(point):
    line = paths_index.geometries[paths_index.nearest(point)]
    d = line.project(point)
    a,b = line.interpolate(max(0,d-1)),line.interpolate(d+1)
    return line.distance(point), np.arctan2(b.y-a.y,b.x-a.x)

for ident,t,p in objects:
    gap, angle = tangent(sh.Point(p))
    if t.get('amenity')=='bench':
        def side(sign):
            dx,dz = -np.sin(angle)*sign,np.cos(angle)*sign
            return sum(raw[int((p[1]+dz*n)/4),int((p[0]+dx*n)/4)] for n in (8,18,34))
        if side(1)>side(-1): angle += np.pi
        benches.append([ident,p,round(float(angle),4),t.get('backrest')!='no',t.get('seats')=='4'])
    elif gap<2 and t.get('barrier') in ('gate','kissing_gate','stile'):
        crossings.append([ident,p,round(float(angle),4),t['barrier']])

def length(items):
    return round(sum(sh.LineString(i[-1]).length for i in items)/1000,2)

print('km of paths, walls/gates, banks, fences',*[length(items) for items in (paths,walls,banks,fences)])
print('benches, path barriers, lock, breakwaters',len(benches),len(crossings),gates,arms)
print('FP 39',length([p for p in paths if p[1].endswith('FP 39')]))
write(out,'banks',json.dumps(dict(paths=paths,banks=banks,walls=walls,benches=benches,
      barriers=crossings,fences=fences,lock=gates,arms=arms),separators=(',',':')).encode())

# Replace the old flat water returns wherever the EA actually sounded the bed.
# Feather only outside the survey, never across a bank or a causeway.
surveyed = np.isfinite(sonar)
dist, idx = nd.distance_transform_edt(~surveyed,return_indices=True)
delta = np.where(surveyed,sonar-bed,0)
blend = np.clip(1-dist/7,0,1)**2 * np.clip((-raw-1.25)/.8,0,1)
corrected = np.where(surveyed,sonar,bed+blend*delta[tuple(idx)])
roads = Image.new('L',(3000,2000))
def scaled(points):
    return [(x/4,y/4) for x,y in points]

for road in db['roads']:
    ImageDraw.Draw(roads).line(scaled(road),1,3)
keep = (np.asarray(roads)>0)|(raw>.35)
surveyed[keep] = False
corrected[keep] = bed[keep]
bed[:] = np.round(corrected*20)/20
write(out,'sounding_mask',np.packbits(surveyed,bitorder='little').tobytes())
# A translucent overlay for the expanded chart. Keep it separate from the
# normal plotter and load only on request. Show a strong rim inside the data.
coverage = np.full((*surveyed.shape,2),255,np.uint8)
coverage[:,:,1] = np.where(nd.binary_erosion(surveyed,iterations=2),86,np.where(surveyed,205,0))
write(out,'coverage',coverage.tobytes())
del coverage
print('4 m sonar cells',surveyed.sum(),'minimum',bed.min())
del idx, delta, blend, corrected

# Continue the channel only to the closed outer gate. Sill and floor are
# illustrative. The visible chamber is isolated from the tidal plane.
def mouth_patch(height,x,y):
    along = (x-outer[0])*axis[0]+(y-outer[1])*axis[1]
    cross = abs((y-outer[1])*axis[0]-(x-outer[0])*axis[1])
    cut = (along>0)&(along<16)&(cross<3.75)
    height[cut] = np.minimum(height[cut],-.85)
    lock = (along<=0)&(along>=-55)&(cross<3.75)
    height[lock] = 3.36

mouth_patch(bed[530:560,780:820],np.arange(3122,3282,4)[None,:],np.arange(2122,2242,4)[:,None])
for i,part in enumerate(np.split(bed,5)):
    write(out,'bed%d'%i,part.astype('<f4').tobytes())

# Extend the existing 1 m lattice over the counter-bank path and Heybridge.
source = np.empty((4000,4000),np.float32)
for i in range(2):
    for j in range(2):
        with rasterio.open(f'{584000+i*2000}-{207000-j*2000}.tif') as src:
            source[j*2000:j*2000+2000,i*2000:i*2000+2000]=src.read(1)
y,x=np.mgrid[1442:2723,1442:3683]
fine = nd.map_coordinates(source,[y-.5,x-.5],order=1)
coarse = nd.map_coordinates(bed,[(y-2)/4,(x-2)/4],order=1)
weight = np.clip(np.minimum.reduce([x-1442,3682-x,y-1442,2722-y])/20,0,1)
weight *= np.clip((coarse+1.2)/.9,0,1)
fine = np.where(coarse>=2.7,np.maximum(fine,2.65),fine)
fine = coarse+(fine-coarse)*weight
fine = np.where(weight==1,np.round(fine*20)/20,fine)
mouth_patch(fine,x,y)
for i,part in enumerate(np.array_split(fine,6)):
    write(out,'maldon%d'%i,part.astype('<f4').tobytes())

# Replace the former inferred brown bank marks. Keep individual mapped roofs
# and woods. Both the cabin plotter and the paper mission use this layer.
rgb=np.frombuffer(unpack('chart'),np.uint8).reshape(2000,3000,3).copy()
palette=['102d48','12364e','133e52','205e70','3e8591','78a8ab','b5ad94','d7c6a1','a6b285','729879','96ae88','aabc90','b9c89e']
col=np.array([list(bytes.fromhex(s)) for s in palette],np.uint8)
repaint=(dist<7)|(rgb[:,:,0]==112)
rgb[repaint]=col[np.digitize(bed[repaint],[-6,-4,-2.6,-1.7,-1.05,-.55,.15,.82,1.6,2.65,5,12])]
chart=Image.fromarray(rgb)
pen=ImageDraw.Draw(chart)
for items,colour,width in [(banks,'#926649',2),(paths,'#f1ddaf',1),(walls,'#623e30',2)]:
    for item in items:pen.line(scaled(item[-1]),colour,width)
for p in arms:pen.line(scaled(p),'#453e38',1)
pen.line(scaled(gates),'#234950',3)
for p in gates:
    side = np.array([-axis[1],axis[0]])*5
    pen.line(scaled([p-side,p+side]),'#f7e0b5',1)
write(out,'chart',chart.tobytes())
chart.save('waterfront.png')
