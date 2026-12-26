"""Bake the upper estuary on a 4 m grid. All local positions are metres east
and south from British National Grid 584000,209000. Run from the data cache."""
import json, sys
from bake_io import write
from pathlib import Path
from math import atan2
import numpy as np
from PIL import Image,ImageDraw
import shapely as sh
from scipy import ndimage as nd
from grid import relief

out=Path(sys.argv[1])
out.mkdir(exist_ok=True)
raw=np.load('dtm.npy') if Path('dtm.npy').exists() else relief()
size=(3000,2000)
features=json.load(open('ways.json'))
def local(points):
    return [(x-584000,209000-y) for x,y in points]
def scaled(points):
    return [(x/4,y/4) for x,y in points]
def mask():return Image.new('L',size)

# Flood from the open channel. Do not put a blanket of sea over low fields.
seed=np.zeros_like(raw,bool)
seed[625,2250]=True
tidal=nd.binary_propagation(seed,mask=raw<2.64)
h=np.where(tidal,raw,np.maximum(raw,2.7))
near=nd.distance_transform_edt(~tidal)*4
roads=mask()
shore=mask()
forests=mask()
build_map=mask()
town=[]
routes={}
crossings=[]
piers=[]
parks=[]
lakes=[]
for tags,points in features:
    p=local(points)
    if len(p)<2:continue
    name=tags.get('name','')
    q=scaled(p)
    if tags.get('waterway')=='river' and name in ('Goldhanger Creek','Lawling Creek','Southey Creek','Mayland Creek','Mundon Creek','River Blackwater','River Chelmer'):
        if name=='River Blackwater' and not tags.get('tidal'):continue
        if name=='River Chelmer' and (1607,1835) not in p:continue
        routes[name]=[pt for pt in p if 450<pt[0]<9760 and 0<pt[1]<7300]
    if name in ('Steeple Bay Holiday Park','Marconi Sailing Club') and len(p)>=8:parks.append([name,p])
    if name in ('The Stumble','Northey Island Causeway'):crossings.append(p)
    if name in ('Maldon Marine Lake','Model Boating & Crabbing Lake'):lakes.append(p[:-1])
    if tags.get('embankment')=='yes' or tags.get('man_made')=='embankment':
        ImageDraw.Draw(shore).line(q,255,3)
    if tags.get('highway') in ('path','footway','track','service','bridleway','cycleway'):
        ImageDraw.Draw(roads).line(q,255,5)
    if tags.get('natural')=='wood' or tags.get('landuse')=='forest':
        if len(q)>=3:ImageDraw.Draw(forests).polygon(q,255)
    if tags.get('man_made')=='pier' and len(p)<=15 and p[0]!=p[-1]:
        piers.append(p)
    if 'building' not in tags or len(p)<4 or p[0]!=p[-1]:continue
    poly=sh.Polygon(p)
    x,y=map(round,poly.centroid.coords[0])
    if not (0<x<11100 and 0<y<7470) or poly.area<7:continue
    if near[y//4,x//4]>700 and not (720<x<1800 and 1400<y<2500):continue
    ImageDraw.Draw(build_map).polygon(q,255)
    if any((x-i)**2+(y-j)**2<r*r for i,j,r in [(1688,2249,26),(1719,2150,14),(935,1934,30),(2420,2560,46),(2521,2516,8)]):continue
    rect=np.array(poly.minimum_rotated_rectangle.exterior.coords)
    u,v=np.diff(rect,axis=0)[:2]
    w,d=np.linalg.norm(u),np.linalg.norm(v)
    if min(w,d)<1.5:continue
    kind=tags['building']
    height=3.1 if kind in ('garage','shed','bungalow','static_caravan','garages') or poly.area<48 else 6 if poly.area<340 else 8
    town.append([x,y,round(w,1),round(d,1),height,round(-atan2(u[1],u[0]),3),int(kind=='static_caravan')])

# Raised linear defences on the seaward side. Map paths help identify the
# crowns, while a shoulder test separates embankments from rising hills.
high=(raw>=2.8)&(raw<7.5)
ridge=raw-nd.minimum_filter(raw,11)>1.4
inside=nd.minimum_filter(np.where(near>=12,raw,99),13)
wall=high&(near<24)&ridge&(((raw-inside>.55)&(np.asarray(roads)>0))|(np.asarray(shore)>0)|((raw-inside>1.)&(raw>3.4)))
wall=nd.binary_closing(wall,iterations=1)
# Remove isolated spikes and keep short runs at quays.
labels,count=nd.label(wall,np.ones((3,3)))
wall &= np.bincount(labels.ravel())[labels]>=5
wall[500:579,430:442] |= high[500:579,430:442] & (near[500:579,430:442]<9)
# WCS returns water surfaces. Give the upper fairway a modest illustrative
# cut where the existing channel is visible. Never cut the tidal roads.
print({k:len(v) for k,v in routes.items()},flush=True)
river=routes['River Blackwater']
cuts=mask()
for key in ('River Chelmer','River Blackwater'):
    ImageDraw.Draw(cuts).line(scaled(routes[key]),255,2)
dist=nd.distance_transform_edt(np.asarray(cuts)==0)*4
h=np.where((raw<.5)&tidal,np.minimum(h,-1.98+dist*.071),h)
# Represent uncertain depths in the wider channel by smoothly extending
# submerged returns. Exposed flats and island crossing heights stay intact.
h-=np.clip((-h-1.6)*1.3,0,1)**2*1.1
for pts in crossings:
    road=mask()
    ImageDraw.Draw(road).line(scaled(pts),255,2)
    h=np.where(np.asarray(road)>0,np.maximum(raw,h),h)
# Decimetres on dry ground and 5 cm intervals on flats.
h=np.where(h>3,np.round(h*10)/10,np.round(h*20)/20)
for i,strip in enumerate(np.split(h,5)):
    write(out,'bed%d'%i,strip.astype('<f4').tobytes())

# Anchor the local chart, channel guides and tide direction field to the
# same curves. Avoid extending OSM beyond the closing line offshore.
routes['Basin approach']=[(3239,2156),(3270,2151),(3300,2147),(3320,2149),(3350,2168),(3370,2192),(3419,2226)]
routes['Marina approach']=[(6537,5949),(6475,6022),(6400,6100),(6370,6170),(6340,6240),(6336,6300)]
routes['Marconi']=[(8998,2801),(9110,2810),(9195,2850)]
# Orient branches outwards at ebb.
for name,pts in routes.items():
    if name in ['Lawling Creek','Mundon Creek','Mayland Creek','Marina approach'] and pts[0][1]<pts[-1][1]:pts.reverse()
    if name=='Marconi':pts.reverse()
flow=np.zeros((400,600,2),np.float32)
for name,pts in routes.items():
    for a,b in zip(pts,pts[1:]):
        u=np.array(b)-a
        length=np.linalg.norm(u)
        if length<1:continue
        for x,y in (np.linspace(a,b,2+int(length/8))/20).astype(int):
            flow[y,x]=u/length
idx=nd.distance_transform_edt(~flow.any(axis=2),return_distances=False,return_indices=True)
flow=nd.gaussian_filter(flow[tuple(idx)],(1.35,1.35,0))
write(out,'flow',(np.round(flow*128)/128).astype('<f4').tobytes())

# Dense tree groups in mapped woods. Preserve open saltmarsh and fields.
rng=np.random.default_rng(991)
wood=(np.asarray(forests)>0)&(h>2.5)&(near<480)
trees=[]
for y,x in zip(*np.nonzero(wood[::4,::4])):
    if rng.random()<.68:trees.append([int(16*x+rng.integers(0,12)),int(16*y+rng.integers(0,12))])
# Sample the real waterfront crest in front of the park.
prom=[]
for x in range(1810,2519,4):
    top=575 if x<2000 else 603 if x<2250 else 606
    bottom=636
    col=raw[top:bottom,x//4]
    candidates=np.where(col>2.8)[0]
    if len(candidates):prom.append([x,(top+int(candidates[0]))*4+2])
print('buildings, woods, piers',len(town),len(trees),len(piers),'prom',prom[::10])
write(out,'shore',json.dumps(dict(buildings=town,trees=trees,piers=piers,parks=parks,roads=crossings,lakes=lakes,prom=prom,routes=routes),separators=(',',':')).encode())
# Cartographic colours are shared by the HUD and the printed map.
palette=['133e52','205e70','3e8591','78a8ab','b5ad94','d7c6a1','a6b285','729879','96ae88','aabc90','b9c89e']
col=np.array([list(bytes.fromhex(s)) for s in palette],np.uint8)
rgb=col[np.digitize(h,[-2.6,-1.7,-1.05,-.55,.15,.82,1.6,2.65,5,12])]
rgb[wood]=[83,130,97]
rgb[wall]=[112,66,42]
rgb[np.asarray(build_map)>0]=[65,75,73]
chart=Image.fromarray(rgb)
pen=ImageDraw.Draw(chart)
for pts in crossings:pen.line(scaled(pts),'#f9edd2',2)
for pts in lakes:pen.polygon(scaled(pts),'#55929e')
for pts in piers:pen.line(scaled(pts),'#53504b',1)
write(out,'chart',chart.tobytes())
chart.save('relief.png')
chart.resize((1350,900)).save('check.png')
