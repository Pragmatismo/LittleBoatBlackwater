"""Rebuild offline sky assets using D3-Celestial and Astronomy Engine. See game/almanac/night."""
import json
from pathlib import Path
import sys

import astronomy as astro

output = Path(__file__).resolve().parents[1] / 'game/almanac/night'
source = Path(sys.argv[1])


def write(name, rows):
    data = ',\n'.join(json.dumps(row, ensure_ascii=False, separators=(',', ':')) for row in rows)
    (output / name).write_text('[\n' + data + '\n]\n', encoding='utf-8')


def position(time, body):
    observer = astro.Observer(51.72966415, 0.68886123, 0)
    eq = astro.Equator(body, time, observer, True, True)
    h = astro.Horizon(time, observer, eq.ra, eq.dec, astro.Refraction.Airless)
    return [round(h.azimuth, 5), round(h.altitude, 5)]


names = json.loads((source / 'starnames.json').read_text(encoding='utf-8'))
stars = []
for item in json.loads((source / 'stars.6.json').read_text(encoding='utf-8'))['features']:
    hip = item['id']
    info = names.get(str(hip), {})
    p = item['properties']
    stars.append([hip, *item['geometry']['coordinates'], p['mag'], float(p['bv'] or 0.45),
                  info.get('name') or info.get('desig') or '', info.get('c', '')])
write('stars.json', stars)
write('orbits.json', [[[series.termList for series in f.seriesList] for f in (m.lon, m.lat, m.rad)]
                      for m in astro._vsop])

samples = ['2026-11-15T18:00:00Z', '2026-11-15T22:00:00Z', '2026-11-16T02:00:00Z',
           '2026-06-15T22:00:00Z', '2026-12-23T17:00:00Z', '2026-12-09T01:00:00Z',
           '2000-01-01T00:00:00Z', '2099-08-31T08:30:00Z']
objects = ['Moon', 'Mercury', 'Venus', 'Mars', 'Jupiter', 'Saturn', 'Uranus', 'Neptune']
reference = []
for when in samples:
    t = astro.Time.Parse(when)
    row = {name: position(t, astro.Body[name]) for name in objects}
    for hip, ra, dec, *_ in stars:
        if hip in (11767, 26727, 26311, 25930, 54061, 53910, 32349):
            astro.DefineStar(astro.Body.Star1, ra % 360 / 15, dec, 100)
            row[str(hip)] = position(t, astro.Body.Star1)
    reference.append([when, row])
write('check.json', reference)
