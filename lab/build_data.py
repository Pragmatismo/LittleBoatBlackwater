"""Build the offline test fixture from GDAL's 1 m mosaicked float32 ENVI
export and the EA JSON readings. See README for extents and URLs."""
from datetime import datetime, timedelta
from pathlib import Path
import json, sys, base64
import numpy as np

raster, readings = sys.argv[1:]
a = np.fromfile(raster, '<f4').reshape(200,20,320,20)
assert np.all((a > -100) & (a < 100))
mean = a.mean(axis=(1,3))
crest = np.quantile(a, .9, axis=(1,3))
z = np.round(np.where(crest>2.65, crest, mean)*100).astype('<i2')
values = {x['dateTime']: x['value'] for x in json.load(open(readings))['items']}
start = datetime(2026,12,11)
times = [(start+timedelta(minutes=i*15)).strftime('%Y-%m-%dT%H:%M:%SZ')
         for i in range(14*96+1)]
tide = [float(values[t]) for t in times]
data = dict(terrain=base64.b64encode(z.tobytes()).decode(),start=times[0],levels=tide)
Path('fixture.js').write_text('const fixture = '+json.dumps(data)+';\n')
