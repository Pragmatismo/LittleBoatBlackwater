# One sky over the Blackwater

Stay alongside at the Hythe. In **F2** choose **June bird trial**, then **Warm front**, seed **0308**, and apply. If already in that trial select **Restart trial** too. Read **W** in the green Companion, then return to the helm and use **F** for half-hour steps. The model starts with cirrus, then cirrostratus and altostratus. Compare the solar watts before and under the rain sheet. About six hours in, warmer air reaches the Hythe. A cold boundary follows later. The preview lets you see a change before you wait for it.

Try **Cold front** from the same start. The narrow band peaks at the Hythe after two hours and near the Osea berth about eight minutes later. A shower behind the band may catch one berth and miss the other. **Sea fog** goes the other way. After an hour, compare visibility at Osea and the Hythe. **Occlusion** brings the two boundaries together. **Force 9 trial** reaches a mean of about 44 kn at ten metres after three hours. It is a wind and weather experiment. Both the [wind sea](../waves/README.md) and the [water level](../tide/README.md#weather-on-the-tide) respond. Ordinary seasonal runs exclude this scripted gale.

**North Sea surge** starts after several hours of northerly wind. The weather field supplies a moving occlusion and a period of strong wind from 016° true. The water model knows nothing about the trial name. The pressure and stress history sets the additional height. Check the same seed and date with a different weather system. Wind direction and duration can matter more than a single impressive gust.

## What went into it

- [Met Office, Shoeburyness, Landwick, 1991–2020](https://www.metoffice.gov.uk/research/climate/maps-and-data/location-specific-long-term-averages/u10t6ch7u) supplies monthly mean daily highs and lows, sunshine duration, precipitation, days with at least 1 mm and mean wind at 10 m. This exposed Essex reference cannot describe the shelter of each reach.
- [Cefas, Leigh-on-Sea station 12](https://www.cefas.co.uk/data-and-publications/sea-temperature-and-salinity-trends/results/station-12-leigh-on-sea/) provides monthly sea temperatures from the 1971–2000 table. Months have different numbers of observations. The periods differ and the shallow water off Northey will heat and cool differently. The [input table](../../game/weather/coast.gd) interpolates month centres, including leap years.
- The Met Office guides to [fronts](https://weather.metoffice.gov.uk/learn-about/weather/atmosphere/weather-fronts), [middle cloud](https://weather.metoffice.gov.uk/learn-about/weather/types-of-weather/clouds/mid-level-clouds), [rain and showers](https://weather.metoffice.gov.uk/learn-about/weather/types-of-weather/rain/rain-and-showers) and [fog](https://weather.metoffice.gov.uk/learn-about/weather/types-of-weather/fog) inform the sequence. The [wind observation guide](https://weather.metoffice.gov.uk/guides/observations/how-we-measure-wind) and [Beaufort scale](https://weather.metoffice.gov.uk/guides/coast-and-sea/beaufort-scale) explain why we distinguish a mean from a gust or the wind felt aboard.
- The timings, event probabilities, pressure swings, moisture, gusts, visibility and attenuation curves are authored approximations. No weather service runs during play. The calendar selects a reproducible fictional year. A historical gauge replay changes the water level only. Never use the simulation for navigation.

## Sampling the same air

[Atmosphere](../../game/weather/atmosphere.gd) evaluates conditions at an instant without marching the clock. Seasonal centres are spaced 28–68 hours apart. Each window may bring settled conditions, a passing veil, maritime fog or paired fronts. Boundaries curve across the grid and move at different speeds. The warm sector shrinks as the faster cold line catches up. In an occlusion the warm surface interval disappears. Narrow moving rain cells trail the cold air. Front strength fades to the common background between windows.

A passing veil may stay dry. Showers affect gusts and light as well as rain. The fog trial supplies moist air crossing cooler water. The seasonal version favours months with a contrast between the daytime high and sea temperature. Dew-point depression is prescribed and relative humidity is estimated with a Magnus approximation over water. Pressure and wind share the same passing systems but no pressure-gradient solver or moisture budget is involved. Rain is liquid equivalent, including below freezing.

Use `water.state_at(utc, position)` for an upper-estuary instrument or mission. It returns weather alongside the Sun, tide and current. The deck wind is a separate vector. For a distant rendering sample or a preview beyond the gauge period use `water.wind.weather.field(utc, position)` directly. Positions are grid metres east and south. The live sampler caches 32 m cells for four-second intervals. The Companion samples five-minute steps at the current cell and both fixed berths, refreshed each minute or cell change. Its three-hour history answers “what happened here?” rather than retracing a moving boat. The nine-hour look ahead reveals the model, without forecast error. The rust line is now. Pressure is auto-scaled with a minimum 3 hPa span, wind uses 0–50 kn and the darker bands mean more cover or rain. Read values with the pointer.

| Field | Meaning |
| --- | --- |
| regime, sky | Local descriptions for book or dialogue. Sky is the dominant model cloud type. |
| pressure, trend | Sea-level hPa and difference over the last 3 h. The waterway adds trend. |
| temperature, dew_point, sea, humidity | Air, dew point and reference sea temperature in °C, relative humidity in percent |
| rain, fog, visibility | mm/h, fog strength 0–1 and nominal visibility in m. Scene haze also depends on the existing camera and draw distance. |
| wind_from, wind_speed, squall | True degrees from, nominal 10 m mean m/s, gust influence 0–1. Manual mode supplies deck wind directly and leaves the mean absent. |
| cover, base, layer_motion | Low, middle and high fractions, estimated base heights in m and suggested layer velocities in grid m/s |
| ice, veil | High streaks ahead of a front and the fraction thickening into a continuous veil, both 0–1 |
| motion, band_motion | Background transport and representative frontal translation in grid m/s. Sample the field itself for curved boundaries. |
| cloud, direct, diffuse, solar, clearing | Combined cover, transmitted beam, diffuse contribution, total horizontal light multiplier and a post-front clearing cue, all 0–1 |

The [wind sampler](../wind/README.md) applies a trial factor of 0.84 from ten metres to deck, then gusts and terrain shelter. Existing flags, apparent wind, sound, hats and leeway use that air. The panel model multiplies its clear-sky output by the light fraction during sailing and waiting. The sky, Sun, water glint, Moon, telescope and haze respond to local conditions. The [wind sea](../waves/README.md) uses the history of the mean wind. Moving shadow patches across the ground, rain hitting the deck, spray, storm surge and individual panel shading remain separate work. No simulated surge is added to measured water levels.

## Clouds over the river

At the Hythe choose **June bird trial** in F2, 14 June 2026 at 10:15 BST, seed 0308. Start each front separately at that time. Use **Restart trial** to anchor a new run. To jump ahead within that run, change the time alone. Try guessing which reach will get wet first, then check the two rain traces on **W** in the Companion.

The following are offscreen GLES renders of the [sky shader](../../game/view/sky.gdshader) with the game's weather maps, noise and Sun directions. They isolate the sky above the Hythe. The scene adds the river, horizon, atmospheric perspective and reflections. Angles give approximate grid bearing and elevation at the centre of each view.

### Warm front

**10:15 BST · 125° · 35° up** — Look at the torn ends of the white streaks. There is still plenty of blue between them.

![High cirrus at the start of the warm front](cirrus.webp)

**13:15 BST · 132° · 19° up** — A broad sheet spreads below the high veil. Watch for the loss of contrast as the light softens.

![Grey middle cloud beneath a milky veil](alto.webp)

### Cold front

**13:15 BST · 277° · 13° up** — The main line has passed the Hythe. A dark base still trails rain across part of the western sky.

![Rain and brighter gaps behind the front](shower.webp)

**14:15 BST · 240° · 20° up** — Sunlit tops, deep shade and a shower off in the distance share the same sky.

![A distant shower below heaps of cumulus](break.webp)

**20:51 BST · 301° · 15° up** — Look low in the north-west. The brightest edges are on the side facing the setting Sun.

![Warm light through the breaks at dusk](dusk.webp)

### What moves

[Clouds](../../game/view/clouds.gd) samples a 42 km square every two simulated minutes at 2.1 km intervals. It interpolates the results once a simulated second and prepares the next map a row at a time. The large weather systems move independently of the fine texture. Three heights share an hourly wind history sampled near the centre of the map, with a small correction to wrap the repeating textures across UTC midnight. The clock and seed determine the result even after a jump.

The [shared shader](../../game/view/clouds.gdshaderinc) projects high ice and middle cloud onto two layers. Low clouds have volume. Rays step farther apart with distance and stop once the cloud blocks almost all the light. Lift deepens the towers. The low base uses the local estimate with a 320 m visual floor. Sea fog has its own haze. The outermost samples extend beyond the map. These choices keep the horizon affordable and make the outline of an individual cloud illustrative.

The night watch samples the same layers as the sky. A CPU ray through the low cloud dims moonlight and suppresses telescope labels behind dense cloud. A crew in dry air can see a distant rain curtain below the clouds.

### Sunlight across the reach

The [shadow shader](../../game/view/sun_patch.gdshader) looks up from a 384 × 384 grid at 14 m intervals. Its centre snaps to the grid so the shadows stay on the river as the boat moves. It uses the same low cloud volume, wind history, time and optical depth as the sky. Higher layers use the projected sheet cover at their model heights. Rain and fog further reduce the beam. The projection updates at most eight times per simulated second, once per rendered frame at most, and sleeps after sunset.

The water samples the map for glints. The haze pass reconstructs the surface under each pixel from depth and tints it behind the intervening air, including in the mirrored view. Moonlight and lightning are handled separately. This approximates daylight contrast. There is still a common background light level and local geometric shadows may remain under overcast. Beyond the local grid the map clamps to the edge, mostly hidden by haze.

[Panel light](../../game/weather/irradiance.gd) follows one ray per simulated second at Aquarius without reading the screen. It reconstructs only the required weather texels. The shader filters the map over neighbouring points, while the boat samples local rain and fog directly. Expect small differences at cloud edges. The [solar trial](../../game/tests/solar_test.gd) compares 30 low-cloud rays through a cold front with the sky calculation and checks that water and haze share the texture. The [passage log](../aquarius/power.md#sunlight-aboard) also works with rendering stopped. On a machine with a display, run `godot --path game --script tests/water_render_test.gd` to check that the projection varies across the reach, stays put through a camera turn and dims under the front.

## From the helm

The [visibility shader](../../game/view/visibility.gdshader) reads the depth along each sight line in both the main and reflected views. It samples four points in the lower half of the weather map. Alpha encodes the square root of the extinction coefficient divided by 0.014 per metre. The local coefficient is 3 divided by the model visibility in metres, giving about 5% remaining contrast at that range in uniform air before artistic adjustments. The first few metres use local weather. A shallow layer, moving variation and a fade near the finite edge of the scene are visual choices. The nominal range in the book is therefore only an indication of how far you might pick out a boat. The telescope also limits bird labels to the nominal local range.

The [horizon](../../game/view/horizon.gdshaderinc) uses the same shower positions and cloud motion in sky and haze. Foreground [rain](../../game/view/squalls.gd) uses a single batch of up to 11,000 drops, with a dry space inside the cabin. Relative rain velocity determines which panes catch the most beads. The nearby drops, window trails, wind ripples and impact rings use unaccelerated animation time and stop on pause. Their locations are decorative. Weather, wave phase and the strength of the rain follow the simulation clock. Individual streaks and impact rings are sampled independently.

## Repeating the checks

From the repository root run

```sh
godot --headless --path game --script tests/weather_test.gd
godot --headless --path game --script ../lab/weather/check.gd
godot --headless --path game --script tests/clouds_test.gd
godot --headless --path game --script tests/solar_test.gd
```

The first checks passage order, fog direction, illumination, seasonal continuity, seed, date jumps, the book and restoring a trial. The second samples at 15-minute intervals at the Hythe. The third checks cloud layers, drift, rewind, midnight, visibility and shared sky and star parameters. The climate check sums UTC days and counts totals of at least 1 mm. Station reporting periods can differ. The first group informed tuning. The second uses fresh seeds and dates, including leap years.

| Sample | Annual mm | Wet days | Mean wind at 10 m, kn |
| --- | ---: | ---: | ---: |
| Shoeburyness 1991–2020 | 526.78 | 101.98 | 9.16 |
| Five runs of 2026, seeds 308 and 1–4 | 564.4 | 111.4 | 9.10 |
| 2032–2046, seeds 200–214 respectively | 483.9 | 96.7 | 8.99 |

The second group is about 8% dry. June averages 37.7 mm against 44.1 mm and October 50.3 against 57.8. Mean wind is stronger in January than July in both records. These broad checks cannot validate individual arrival times, fog frequency or extremes. A useful next comparison is hourly sequences from [MIDAS](https://artefacts.ceda.ac.uk/badc_datadocs/ukmo-midas/WH_Table.html) and [ERA5](https://cds.climate.copernicus.eu/datasets/reanalysis-era5-single-levels-timeseries), with exposure, gaps and usage terms recorded separately. Neither dataset is bundled.

## Thunder over the estuary

![Offscreen sky and channel at first light from a strike](flash.webp)

*Offscreen GLES study of the opening fork at dusk, using the game's cloud data, sky shading and channel mesh. This isolates the sky before the rain, air column, water and boat passes.*

The **Thunderstorm** experiment brings a charged cold line across the Hythe. In the default June trial, start at the helm at 1× and look downriver. The first flash comes at seven seconds. It is deliberately staged at a fixed location, 412 m east and 1120 m south of the berth. With seed 0308 the nearest bend is about 1.10 km away. Listen for the onset after about 3.2 seconds and the final contribution starting around nine seconds. Try the same trial at night. Open **F4** to adjust thunder, or press **L** there to turn off the light or choose a slow, soft glow.

[The atmosphere](../../game/weather/atmosphere.gd) marks some systems as electrically active. The likelihood in seasonal play varies with the interpolated daytime high. [The event sampler](../../game/weather/lightning.gd) uses a seeded time and site in each 28-second slot. It checks uplift at the candidate site, so a convective shower can flash in the distance when no rain is falling on the boat. Higher wind by itself has no effect. Seed 0308 also enables electricity in the Force 9 and cold front trials. The settings are tuned for the game. They do not predict lightning or reproduce local strike statistics.

The irregular channel has 128 segments and finer branches. A ground stroke renders a bright core and a broader fringe. An elevated discharge lights the cloud instead. The light affects the cloud volume, directional shadows, ambient light, haze, near rain, reflection and broken highlights on the river. The ground end is nominally at model zero, with terrain or water occluding it. A long strike is compressed near the far plane to preserve its angular extent.

For each quarter of the main channel, find the nearest point to the listener at flash time. Sort the four distances and divide each by **331.3 + 0.606 T** m/s with T in °C at the strike. Temperature is uniform along the path. The model omits ray bending, wind transport, motion during propagation, sound from side branches and terrain echoes. The diagram in the book is a side view. Its distances are three-dimensional. See [NOAA on thunder](https://www.noaa.gov/jetstream/lightning/sound-of-thunder) and [MIT on sound speed](https://ocw.mit.edu/ans7870/21m/21m.380/s16/MIT21M_380S16_lec_slides.pdf#page=116).

Flash decay and sound travel use unpaused listener seconds. A minimum seven-second interval separates visible events during fast-forward. Weather still advances on the simulation clock. Waiting, changing the weather, loading a date or returning to a berth clears the previous channel and queued sounds.

Run `godot --headless --audio-driver Dummy --path game --script tests/storm_test.gd` for seeded events, the first flash, timing, isolated audio capture, fast time, pause, display preferences and resets.
