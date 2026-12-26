"""Refine the Maldon waterfront, and estimate canopy locations elsewhere."""
import gzip, json,sys
from pathlib import Path
import numpy as np
import rasterio
from scipy import ndimage as nd
from PIL import Image
from bake_io import write
out=Path(sys.argv[1])
def unpack(name):
    return gzip.decompress((out/(name+'.bin')).read_bytes())
regional=np.frombuffer(b''.join(unpack('bed%d'%i) for i in range(5)),dtype='<f4').reshape(2000,3000)
# Grid includes shared outer vertices. Match the regional bed on every
# border and in submerged channels. Preserve narrow features on the bank.
source=np.empty((4000,4000),np.float32)
for i in range(2):
    for j in range(2):
        with rasterio.open(f'{584000+i*2000}-{207000-j*2000}.tif') as f:
            source[j*2000:j*2000+2000,i*2000:i*2000+2000]=f.read(1)
z,x=np.mgrid[1762:2723,1442:2723]
h=nd.map_coordinates(source,[z-.5,x-.5],order=1)
coarse=nd.map_coordinates(regional,[(z-2)/4,(x-2)/4],order=1)
mix=np.clip(np.minimum.reduce([x-1442,2722-x,z-1762,2722-z])/20,0,1)
mix*=np.clip((coarse+1.2)/.9,0,1)
h=np.where(coarse>=2.7,np.maximum(h,2.65),h)
fine=coarse+(h-coarse)*mix
fine=np.where(mix==1,np.round(fine*20)/20,fine)
for i,s in enumerate(np.array_split(fine,3)):
    write(out,'maldon%d'%i,s.astype('<f4').tobytes())

# Use the height difference between the last-return surface and bare earth
# to find likely treetops. Exclude roofs and the intertidal zone.
chart=np.frombuffer(unpack('chart'),np.uint8).reshape(2000,3000,3)
roof=nd.maximum_filter(chart[:,:,0]==65,5)
near=nd.distance_transform_edt(regional>2.65)<160
tops=np.zeros_like(regional)
for i in range(6):
    for j in range(4):
        tile=f'{584000+i*2000}-{207000-j*2000}.tif'
        with rasterio.open('surface-'+tile) as f,rasterio.open(tile) as g:
            diff=f.read(1)-g.read(1)
        patch=diff.reshape(500,4,500,4)
        tops[j*500:j*500+500,i*500:i*500+500]=np.where(patch.mean((1,3))>2,patch.max((1,3)),0)
ok=near & ~roof & (regional>=2.65) & (tops>4.5) & (tops<27)
tops=np.where(ok,tops,0)
y,x=np.nonzero((tops==nd.maximum_filter(tops,3))&(tops>0))
trees=[[int(i*4+2),int(j*4+2),round(float(tops[j,i]),1)] for i,j in zip(x,y)]
print('Estimated tree crowns',len(trees))
write(out,'crowns',json.dumps(trees,separators=(',',':')).encode())
