"""Retain only coastline and river ways for the planning sheet."""
import json
import sys

import osmium
import pyproj

transformer = pyproj.Transformer.from_crs(4326, 27700, always_xy=True)

class Scan(osmium.SimpleHandler):
    def __init__(self):
        super().__init__()
        self.features = []

    def way(self, way):
        if way.tags.get("natural") == "coastline":
            kind = "c"
        elif way.tags.get("waterway") == "river":
            kind = "r"
        else:
            return
        coords = [(n.lon, n.lat) for n in way.nodes if n.location.valid()]
        if len(coords) < 2:
            return
        x, y = transformer.transform(*zip(*coords))
        self.features.append((kind, way.tags.get("name", ""), list(zip(map(round, x), map(round, y)))))

scan = Scan()
scan.apply_file(sys.argv[1], locations=True)
with open("features.json", "w") as stream:
    json.dump(scan.features, stream)
