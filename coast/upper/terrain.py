"""Download the public EA composite in 2 km squares, EPSG:27700."""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import sys
import subprocess
import rasterio
def tile(xy):
    x,y=xy
    dest=Path(f'{x}-{y}.tif')
    url=('https://environment.data.gov.uk/spatialdata/lidar-composite-digital-terrain-model-dtm-1m/wcs?SERVICE=WCS&VERSION=2.0.1&REQUEST=GetCoverage&COVERAGEID=13787b9a-26a4-4775-8523-806d13af58fc__Lidar_Composite_Elevation_DTM_1m'+f'&SUBSET=E({x},{x+2000})&SUBSET=N({y},{y+2000})&FORMAT=image/tiff')
    if '--surface' in sys.argv:
        dest=Path('surface-'+dest.name)
        url=url.replace('terrain-model-dtm','surface-model-last-return-dsm').replace('13787b9a-26a4-4775-8523-806d13af58fc__Lidar_Composite_Elevation_DTM','9ba4d5ac-d596-445a-9056-dae3ddec0178__Lidar_Composite_Elevation_LZ_DSM')
    if not dest.exists() or dest.stat().st_size<16000000:
        subprocess.run(['curl','--retry','3','--max-time','110','-fsSL',url,'-o',str(dest)],check=True)
    with rasterio.open(dest) as ds:
        print(dest,ds.bounds,flush=True)
        assert ds.shape==(2000,2000) and abs(ds.bounds.left-x)<2 and abs(ds.bounds.bottom-y)<2
if __name__=='__main__':
    with ThreadPoolExecutor(5) as pool:
        list(pool.map(tile,[(x,y) for x in range(584000,596000,2000) for y in range(201000,209000,2000)]))
