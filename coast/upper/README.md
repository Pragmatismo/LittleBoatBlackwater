# Upper Blackwater

[Tidal access and habitat register](habitats.md)

The game uses metres east and south from British National Grid E584000 N209000, with elevation in metres ODN. The surrounding 12 × 8 km raster keeps scenery beyond the playable boundary. The boat can travel between E584460 and E593750, N201840 and N208740. The eastern limit leaves room to round Osea past Marconi. The old compressed Maldon trial remains separate on key 2.

## Inputs

* [Environment Agency composite terrain](https://environment.data.gov.uk/dataset/13787b9a-26a4-4775-8523-806d13af58fc) and [last-return surface](https://environment.data.gov.uk/dataset/9ba4d5ac-d596-445a-9056-dae3ddec0178), both at 1 m. © Environment Agency copyright and/or database right 2022. All rights reserved. Used under [OGL v3](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/). The two mosaics can contain different survey dates. Later changes to the coast can be missing.
* Map data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), [Essex extract from Geofabrik](https://download.geofabrik.de/europe/united-kingdom/england/essex.html). The derived spatial database distributed in [game/upper](../../game/upper) is available under the [Open Database Licence 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Retain [NOTICE.txt](../../game/NOTICE.txt) with distributions. The most recent extract will change over time.
* Water level follows the [Osea astronomical approximation](../../lab/tide/README.md). The original [gauge replay](../../lab/README.md) is optional. No correction for the time or range of the tide at individual creeks. No navigation use.

## Shoreline survey

[Open the survey sheet](shoreline.png) for the limits of the sonar, the walk opposite Maldon and the sea lock. North is grid north. The in-game chart (**M**) shows brown defences and cream paths. **G** shades the surveyed bed in mint. Hover for the nearest cell's source. From 8×, hover over a gold bench marker to read its OSM node ID and national grid position.

* [Environment Agency AIMS Spatial Flood Defences](https://www.data.gov.uk/dataset/cc76738e-fc17-49f9-a216-977c61858dda/aims-spatial-flood-defences-inc-standardised-attributes), WFS, 30 December 2026. The bake selects tidal, coastal and mixed fluvial/tidal assets. The chart follows 40.41 km of embankments and 3.12 km of walls and flood gates. Earth banks take their cross-sections from the terrain. Hard structures use recorded end crest elevations where available. Caps, material, width, gate style and missing heights are illustrative. No calculation of real flood risk.
* [Environment Agency multibeam archive](https://www.data.gov.uk/dataset/52b3a813-69c6-4b6f-8684-fd0bdc4aa71b/multibeam-bathymetry), project P_8485, 11 December 2012 to 11 January 2013. Tiles TL8505, TL9005 and TL9505, 0.5 m ESRI ASCII, elevations in metres ODN. Both EA sources are used under the Open Government Licence v3. See [credits](../../game/NOTICE.txt).
* For the new path, furniture and lock layer we used the Geofabrik Essex snapshot dated 29 December 2026 21:22 UTC, SHA-256 `6aaf28743f69f7fa57b7cb7660c71d3b56ccf4431f0169c9f5302958ddb4cdd0`. Coordinates use the [OSTN15 grid](https://cdn.proj.org/uk_os_OSTN15_NTv2_OSGBtoETRS.tif) via PROJ. Decimetre storage preserves mapped bends. It cannot guarantee survey accuracy. Older scenery, including buildings, uses the earlier metre-rounded transform.
* The path search follows a roughly 120 m strip either side of the connected tidal margin, extended around the Prom, the lock and along FP 39. It includes tracks and park links. The result contains 60.03 km of routes, 6.95 km of wall and fence lines from OSM, 27 bench nodes and eight path barriers. These are totals for the extraction area including scenery beyond the sailing limit. Walls in different sources can overlap. Widths and surface colours use defaults where tags are missing. Seats align to the nearest path and face the estimated lower side. Access rights cannot be inferred.
* [Essex Waterways](https://essexwaterways.com/things-to-do-along-the-chelmer-blackwater-navigation/visit-heybridge-basin-by-boat) gives a 55 m × 7.5 m chamber and three sets of gates. Two positions come from OSM [540292254](https://www.openstreetmap.org/node/540292254) and [540292268](https://www.openstreetmap.org/node/540292268). The outer pair is inferred along the mapped canal axis. The chamber level, sill, detailing and short cut at the entrance are artistic estimates. The gates are closed and the approach arms and lock stop the boat. Other shore furniture remains decorative.

### Field checks

Start with [the bank opposite Maldon](https://www.openstreetmap.org/way/1258172707), then [follow the bend to Heybridge](https://www.openstreetmap.org/way/43123280). In this extract the first of those two ways has no bench pins along it. Check [the southern bend](https://www.openstreetmap.org/node/540300292) and [both](https://www.openstreetmap.org/node/540292274) [sides](https://www.openstreetmap.org/node/540292279) of the lock. Missing markers tell us about this extract only. Record actual observations if updating OSM. The game never edits OSM. To bring in later contributions, refresh the PBF and run the extraction again.

### Interpreting depth

The 4 m grid retains raised crests. The 1 m detail patch runs from local (1442,1442) to (3682,2722) and blends over 20 m at its borders. The boat, chart probe, water and land share the height grids. The relief image beneath chart labels remains at 4 m regardless of zoom or tide. Trees, building outlines, caravan pitches and boats are simplified. The area names are approximate.

Only a 4 m cell containing at least 32 of 64 valid soundings qualifies. We protect the two road crossings and land above 0.35 m ODN, average the accepted returns and round to 5 cm. The survey contributes 419,469 cells (6.71 km²), including 265,604 (4.25 km²) inside the sailing limits. The nearest surveyed correction tapers into the surrounding submerged estimates over 28 m. Only accepted cells carry the sonar flag. Interpolated depths near an edge can mix both sources.

This is historical bed relief. Sediment moves. The survey covers portions of the channel off Osea and Goldhanger Creek. The Hythe, Heybridge and the upper branches around Maylandsea still rely on LiDAR and estimates. Laser returns over water can record the surface. The original bake cuts a fairway along mapped river lines and increases depth beneath low returns. Low fields behind raised banks stay dry through a connectivity mask. The [stream model](../../lab/stream/README.md) uses this bed after all terrain passes. Channel guides have no direct influence on current direction.

The game tests sample spring and neap conditions on 14 and 24 June 2026. Both roads flood and dry. The Mundon Creek test line is especially sensitive to bed errors. On 24 June the least simulated clearance at the higher high water is only 0.08 m. Prioritise independent depth checks there before tuning flow. These are tests of the simulated passages only.

## Rebuild

From the repository root, with curl, Python 3 and the following packages available, use an empty cache folder. The checked-in game already contains the results, so this is optional.

```sh
python -m pip install numpy scipy "shapely>=2" rasterio pyproj osmium pillow cairosvg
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
python "$src/survey.py"
python "$src/waterfront.py" "$root/game/upper"
OPENBLAS_NUM_THREADS=1 python "$root/lab/stream/bake.py"
python "$src/sheet.py" "$root/game/upper"
python "$src/review.py" "$root/game/upper" "$src/shoreline.png"
```

The two plotting scripts can also run independently on the shipped layers. The review sheet uses DejaVu fonts. For a fresh bake, always run bake.py and detail.py before waterfront.py. The last pass modifies bed strips and the relief image in place. Use a fresh directory for a newer survey or updated defences. The input URLs and grid transform are in [survey.py](survey.py).

All game layers are gzip streams. Bed strips are 3000 × 400 little-endian float32, in north-to-south order. The six concatenated Maldon strips form a 2241 × 1281 float32 grid. Each of the fourteen stream layers is 750 × 500 RGBA8. Spill is 3000 × 2000 L8. Chart is 3000 × 2000 RGB8. Sounding_mask packs one bit per cell, least significant bit first. Coverage is a lazily loaded LA8 tint derived from those bits. Shore, banks and crowns contain UTF-8 JSON. Banks retains OSM IDs and EA asset IDs. Check gate positions, crossing ways, route order and changed bench IDs after refreshing source data. Run the coast and upper tests and inspect the chart.
