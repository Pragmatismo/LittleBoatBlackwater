# Estuary Laboratory

Open **index.html** locally in Firefox or Chromium with the three JS files beside it. No server, packages or network connection are needed. To create a single portable copy, run `python3 pack.py Estuary-Laboratory.html` here.

This is an experimental map and tide workbench for *Little Boat in the Blackwater*. **Do not use it for navigation.**

For the separate [Aquarius engineering study and loading tank](aquarius/README.md), use Python 3.10 or later. The [A1 trial](aquarius/handling.md) is selectable in Godot with **F3**. This map experiment retains the original draught.

## First experiment

1. Pick **Next low**, then click the long tongue of mud between the two arms of Tollesbury Fleet. Check the height needed for Aquarius with 0.70 m draught. Switch to **Boat clearance**.
2. Choose **Next high**. Check the same cell, the west–east section and wet area. Clearance is local, with no extra margin or test of the route to the cell.
3. Drop a float in the channel, choose 900× and press Play. Floats can strand and refloat. Moving the time cursor, changing date or switching driver re-releases all floats. Playback stops at the end of the record.
4. Try **Terrain → Lower** across a raised bank. Edits apply once per stroke. Release to rebuild connectivity. Undo and compare. **Files** saves a scenario locally including edits, time and float trails. Reloading the page discards unsaved work.

## Inputs and assumptions

- **Land** comes from the [Environment Agency 1 m LiDAR composite DTM](https://environment.data.gov.uk/dataset/13787b9a-26a4-4775-8523-806d13af58fc). British National Grid, EPSG:27700, E 595000–601400, N 208000–212000, heights in metres ODN. The 320 × 200 array is north first. Each cell uses the mean of 400 samples unless the 90th percentile exceeds 2.65 m, in which case we use that percentile to help retain embankments. This can also exaggerate raised ground or miss narrow barriers. Land colours indicate elevation, not a vegetation survey.
- **Bathymetry is speculative.** LiDAR can include the survey water surface and visible seams. Estimated channels add a smooth illustrative cut below low returns. Toggle this off to inspect the unmodified grid. There are no surveyed soundings in this model.
- **Teal line** is 1,345 consecutive 15-minute Harwich readings, E71439, 11 Dec 00:00 to 25 Dec 00:00 UTC 2026 inclusive. [EA gauge API](https://environment.data.gov.uk/flood-monitoring/doc/tidegauge). Provisional observations include weather effects and are linearly interpolated. This is a regional proxy, with no time or range correction to Tollesbury.
- **Dashed line** combines two cosines with periods 12.4206 and 12 hours, amplitudes 1.96 and 0.82 m, mean 0.20 m. Both peak at hour 6. The phase and amplitudes are experimental. This is not a fit or forecast. Switch the driver to compare their effect on wet area and drift.
- **Flooding** uses a priority flood from the eastern edge. A cell floods only above the lowest connecting sill. After overtopping, hollows retain water to sill height. Initial basins below closed sills start empty. History is reconstructed using the highest level reached since the start, including after edits. No infiltration, rain, evaporation, finite filling time or river inflow.
- **Currents** approximate the flow required to fill the tidal area. The model routes storage demand to the east along four-neighbour depth-weighted paths, with 0.54 km² extra storage per western boundary cell below −1.4 m to represent a continuing estuary. It smooths transport, scales by level change, divides by a cross-section using at least 0.35 m depth and limits speed to 1.45 m/s. Routing updates every 0.1 m. This heuristic can concentrate flow or introduce abrupt changes. It does not solve momentum or preserve exact local flux after smoothing. There is no tidal lag. Velocities and drift are unvalidated.
- **Drift** uses local nearest-cell velocity, up to six seconds per spatial step. Trails retain at most 3,000 points. Playback throttles on slow frames. For an identical starting point, save the scenario.

## Files and development

* **Probe CSV** samples the selected day every five minutes including midnight at both ends. Harwich values between readings are interpolated. Negative clearance signifies insufficient water.
* **Import** accepts ESRI ASCII grid with ncols, nrows, xllcorner, yllcorner, cellsize, optional NODATA_value declaration, no actual gaps. Use a 6,400 × 4,000 m rectangle, metre heights ODN, aligned 20 m cells or a whole-number subdivision. For large files resample before loading, e.g. `gdalwarp -t_srs EPSG:27700 -te 595000 208000 601400 212000 -ts 320 200 -r average -of AAIGrid input.tif terrain.asc`. Check the vertical datum independently. Import averages subdivisions and disables the illustrative cut. East and west boundary assumptions still apply.
* **Export frame** produces one JSON snapshot, independent of the saved scenario format. Copy estuary_frame.gd into a Godot 4 project. Instantiate with `preload("res://estuary_frame.gd").new()`, call `load_frame(path)` and check for OK, then `sample(Vector3(3810, 0, 870))`. The north-west corner is the origin. +X east, +Z south, +Y up. Current is in m/s. Outside the patch the result is empty. Wet codes 0, 1 and 2 mean dry, connected and isolated. This is a single frame, not a running Godot solver.
* **Tests** run with `node test.cjs` (Node 20+). Only the optional data preparation script uses NumPy.
* **Rebuilding the fixture** requires an unscaled 6400 × 4000 little-endian float32 ENVI raster and the archived EA JSON readings. Request [EA WCS](https://environment.data.gov.uk/spatialdata/lidar-composite-digital-terrain-model-dtm-1m/wcs?service=WCS&version=2.0.1&request=GetCapabilities) GetCoverage for 13787b9a-26a4-4775-8523-806d13af58fc__Lidar_Composite_Elevation_DTM_1m in four 3200 × 2000 m quadrants using E and N subsets, image/tiff. Mosaic with gdalbuildvrt and export with gdal_translate -of ENVI. The [readings endpoint](https://environment.data.gov.uk/flood-monitoring/id/measures/E71439-level-tidal_level-Mean-15_min-mAOD/readings) rolls forward, so use archived readings once the date range expires. Run `python3 build_data.py surface.bin readings.json`. The bundled fixture already contains all 1,345 selected values and the resampled terrain.

## Credits

© Environment Agency copyright and/or database right 2022. All rights reserved.

This uses Environment Agency tide gauge data from the real-time data API (Beta).

Both datasets are used under the [Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/). Retain attribution with derived data.
