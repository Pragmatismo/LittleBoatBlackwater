# Upper Blackwater

The game uses metres east and south from British National Grid E584000 N209000, with elevation in metres ODN. The surrounding 12 × 8 km raster keeps scenery beyond the playable boundary. The boat can travel between E584460 and E593750, N201840 and N208740. The eastern limit leaves room to round Osea past Marconi. The old compressed Maldon trial remains separate on key 2.

## Inputs

* [Environment Agency composite terrain](https://environment.data.gov.uk/dataset/13787b9a-26a4-4775-8523-806d13af58fc) and [last-return surface](https://environment.data.gov.uk/dataset/9ba4d5ac-d596-445a-9056-dae3ddec0178), both at 1 m. © Environment Agency copyright and/or database right 2022. All rights reserved. Used under [OGL v3](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/). The two mosaics can contain different survey dates. Later changes to the coast can be missing.
* Map data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), [Essex extract from Geofabrik](https://download.geofabrik.de/europe/united-kingdom/england/essex.html). The derived spatial database distributed in [game/upper](../../game/upper) is available under the [Open Database Licence 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Retain [NOTICE.txt](../../game/NOTICE.txt) with distributions. The most recent extract will change over time.
* Water level follows the [Osea astronomical approximation](../../lab/tide/README.md). The original [gauge replay](../../lab/README.md) is optional. No correction for the time or range of the tide at individual creeks. No navigation use.

## Interpreting the result

The region uses 4 m samples, with extra weight on raised crests. Maldon has a finer 1 m patch from local (1442,1762) to (2722,2722). The outer 20 m blend into the regional mesh. The map is a separate relief image at 4 m. It shows the underlying bed at all times. The mouse probe, boat and water shader use the detailed elevation where available.

Fields separated from the estuary by raised ground are held dry using a connectivity mask. Sea banks in brown are estimates from crest shape, neighbouring ground, mapped paths and embankments. A brown line can be missing or misclassified. Saltmarsh and mudflat colours follow height bands. These are visual interpretations, without a habitat survey or current flood defence inventory. Buildings use simplified rectangles fitted to mapped outlines. The huts, caravan pitches, masts, lengths of promenade, landmarks, moored craft and three game pontoons are illustrative. Tree groups combine mapped woods with elevated returns away from mapped roofs. Names at the helm use broad areas and can switch before or after the actual landmark.

LiDAR records the water surface in parts of the channels. The upper fairway has a synthetic cut along mapped river lines and additional depth under low returns offshore. Raised crossings are retained at Osea and Northey. The current field uses smoothed nearest channel directions and the change in water level. The model omits lock operation, surveyed depths, actual flood risk and most scenery collisions.

## Rebuild

From the repository root, with curl, Python 3 and the following packages available, use an empty cache folder. The checked-in game already contains the results, so this is optional.

```sh
python -m pip install numpy scipy shapely rasterio pyproj osmium pillow cairosvg
root="$PWD"
src="$root/coast/upper"
mkdir -p /tmp/blackwater-data
cd /tmp/blackwater-data
curl -fL https://download.geofabrik.de/europe/united-kingdom/england/essex-latest.osm.pbf -o essex.pbf
python "$src/terrain.py"
python "$src/terrain.py" --surface
python "$src/features.py" essex.pbf
python "$src/grid.py"
python "$src/bake.py" "$root/game/upper"
python "$src/detail.py" "$root/game/upper"
python "$src/sheet.py" "$root/game/upper"
```

Only the last command is needed to plot Blackwater-Chart.png from the game files. The binary layers are ordinary gzip streams. Bed strips are 3000 × 400 little-endian float32, in north-to-south order. The three concatenated Maldon strips form a 1281 × 961 float32 grid. Flow is 600 × 400 pairs of float32. Chart is 3000 × 2000 RGB8. Shore and crowns contain UTF-8 JSON. Verify the channel names, centreline order and Chelmer junction after updating OpenStreetMap. Run the passage tests and review the rendered chart after any rebake.
