import numpy as np
import rasterio
def relief():
    out=np.empty((2000,3000),np.float32)
    for i in range(6):
        for j in range(4):
            with rasterio.open(f'{584000+i*2000}-{207000-j*2000}.tif') as f:
                a=f.read(1).reshape(500,4,500,4)
                h=a.mean((1,3))
                # Retain sea wall crests across the four metre grid.
                peak=a.max((1,3))
                out[j*500:j*500+500,i*500:i*500+500]=np.where(peak>2.8,.4*h+.6*peak,h)
    return out
if __name__=='__main__':np.save('dtm.npy',relief())
