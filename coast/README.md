# Essex coast • design sheet

![The Blackwater estuary](Essex-Coast.svg)

This sheet records the original two trials. The new [upper estuary](upper/README.md) is now playable continuously from the Chelmer round Osea and into Lawling Creek. The wider frame remains a design suggestion. Red identifies the two independent playable locations. The five dashed green boxes are suggestions for future scenery. The boxes are approximate, especially at Maldon where the waterfront is compressed. They do not define a navigable route.

Map data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), under the [Open Database Licence](https://opendatacommons.org/licenses/odbl/1-0/). Coastline and rivers from [Geofabrik's public Essex extract](https://download.geofabrik.de/europe/united-kingdom/england/essex.html). Grid coordinates are EPSG:27700 in metres. The coast has been simplified, joining a gap at Bradwell, and closed inland to shade land. The inset is clipped to the Essex side of the estuaries. The map omits small features and depths. Game planning only.

To redraw, run these in coast/ using Python 3 and the public Essex PBF.

```sh
python -m pip install osmium pyproj "shapely>=2" cairosvg
python extract.py essex-latest.osm.pbf
python draw.py features.json
```

Check the two longest mainland coastline segments in draw.py if the extract changes. Keep the attribution on copies of the sheet. The intermediate geographic data remains under ODbL and can be reproduced with extract.py.
