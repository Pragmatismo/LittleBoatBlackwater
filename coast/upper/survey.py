"""Fetch the open survey inputs and extract shoreline features in British National Grid.
Run in the terrain cache after terrain.py. No requests from the game.
"""
from pathlib import Path
import json
import subprocess
import osmium
import pyproj
import numpy as np
import rasterio
from zipfile import ZipFile

EA = 'https://environment.data.gov.uk/'
WFS = (EA+'spatialdata/spatial-flood-defences-including-standardised-attributes/wfs'
       '?service=WFS&version=2.0.0&request=GetFeature&typeNames=dataset-8e5be50f-d465-11e4-ba9a-f0def148f590:'
       'Spatial_Flood_Defences_Including_Standardised_Attributes&srsName=EPSG:27700'
       '&BBOX=584000,201000,596000,209000,EPSG:27700&outputFormat=application/json')
SONAR = EA+'tiles/collections/survey/bathymetry_coastal_multibeam/2013/0.5/'
GRID = 'https://cdn.proj.org/uk_os_OSTN15_NTv2_OSGBtoETRS.tif'


def fetch(url, name):
    dest = Path(name)
    if not dest.exists():
        tmp = dest.with_suffix('.part')
        subprocess.run(['curl', '-fsSL', '--retry', '3', url, '-o', str(tmp)], check=True)
        tmp.replace(dest)
    return dest.resolve()


def multibeam():
    # EA project P_8485. A cell needs at least half its 64 half-metre samples.
    grid = np.full((2000, 3000), np.nan, 'f')
    for tile in ['TL8505', 'TL9005', 'TL9505']:
        archive = fetch(SONAR+tile, tile+'.zip')
        with ZipFile(archive) as z:
            for key in sorted(z.namelist()):
                if not key.lower().endswith('.asc'):
                    continue
                with rasterio.open(f'/vsizip/{archive}/{key}') as src:
                    assert src.res == (.5, .5) and src.shape == (2000, 2000)
                    x = round((src.bounds.left-584000)/4)
                    y = round((209000-src.bounds.top)/4)
                    if not (0 <= x < 3000 and 0 <= y < 2000):
                        continue
                    a = src.read(1, masked=True).astype('f').filled(np.nan).reshape(250,8,250,8)
                    count = np.isfinite(a).sum((1,3))
                    mean = np.nansum(a,(1,3))/np.maximum(count,1)
                    grid[y:y+250,x:x+250] = np.where(count>=32, mean, np.nan)
    np.save('sonar.npy', grid)


class Waterfront(osmium.SimpleHandler):
    def __init__(self):
        super().__init__()
        grid = fetch(GRID, 'ostn.tif')
        self.proj = pyproj.Transformer.from_pipeline(
            '+proj=pipeline +step +proj=unitconvert +xy_in=deg +xy_out=rad '
            f'+step +inv +proj=hgridshift +grids={grid} '
            '+step +proj=tmerc +lat_0=49 +lon_0=-2 +k=0.9996012717 +x_0=400000 +y_0=-100000 +ellps=airy')
        self.items = []

    def add(self, key, tags, coords):
        if not any(.655 < lon < .849 and 51.667 < lat < 51.76 for lon,lat in coords):
            return
        east, north = self.proj.transform(*zip(*coords))
        self.items.append([key, dict(tags), [[round(x-584000,1),round(209000-y,1)] for x,y in zip(east,north)]])

    def node(self,n):
        if n.tags.get('amenity')=='bench' or n.tags.get('waterway')=='lock_gate' or n.tags.get('barrier') in ('gate','stile','kissing_gate'):
            self.add('n'+str(n.id), n.tags, [(n.location.lon,n.location.lat)])

    def way(self,w):
        if any(k in w.tags for k in ('highway','man_made','barrier','waterway','water','leisure','embankment')):
            self.add('w'+str(w.id), w.tags, [(n.lon,n.lat) for n in w.nodes if n.location.valid()])


if __name__ == '__main__':
    fetch(WFS,'aims.json')
    reader = Waterfront()
    reader.apply_file('essex.pbf',locations=True)
    Path('waterfront.json').write_text(json.dumps(reader.items))
    multibeam()
