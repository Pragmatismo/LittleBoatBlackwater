# One sky over the Blackwater

Stay alongside at the Hythe. In **F2** choose **June bird trial**, then **Warm front**, seed **0308**, and apply. If already in that trial select **Restart trial** too. Read **W** in the green Companion, then return to the helm and use **F** for half-hour steps. The model starts with cirrus, then cirrostratus and altostratus. Compare the solar watts before and under the rain sheet. About six hours in, warmer air reaches the Hythe. A cold boundary follows later. The preview lets you see a change before you wait for it.

Try **Cold front** from the same start. The narrow band peaks at the Hythe after two hours and near the Osea berth about eight minutes later. A shower behind the band may catch one berth and miss the other. **Sea fog** goes the other way. After an hour, compare visibility at Osea and the Hythe. **Occlusion** brings the two boundaries together. **Force 9 trial** reaches a mean of about 44 kn at ten metres after three hours. It is a wind and weather experiment. The water still lacks the associated sea state. Ordinary seasonal runs exclude this scripted gale.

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
| motion, band_motion | Background transport and representative frontal translation in grid m/s. Sample the field itself for curved boundaries. |
| cloud, direct, diffuse, solar, clearing | Combined cover, transmitted beam, diffuse contribution, total horizontal light multiplier and a post-front clearing cue, all 0–1 |

The [wind sampler](../wind/README.md) applies a trial factor of 0.84 from ten metres to deck, then gusts and terrain shelter. Existing flags, apparent wind, sound, hats and leeway use that air. The panel model multiplies its clear-sky output by the light fraction during sailing and waiting. The sky, Sun, water glint, Moon, telescope and haze respond to local conditions. Fine cloud shapes, cloud shadows, visible rain shafts, spray, wind waves, storm surge and individual panel shading remain separate work. No simulated surge is added to measured water levels.

## Repeating the checks

From the repository root run

```sh
godot --headless --path game --script tests/weather_test.gd
godot --headless --path game --script ../lab/weather/check.gd
```

The first checks passage order, fog direction, illumination, seasonal continuity, seed, date jumps, the book and restoring a trial. The second samples at 15-minute intervals at the Hythe. It sums UTC days and counts totals of at least 1 mm. Station reporting periods can differ. The first group informed tuning. The second uses fresh seeds and dates, including leap years.

| Sample | Annual mm | Wet days | Mean wind at 10 m, kn |
| --- | ---: | ---: | ---: |
| Shoeburyness 1991–2020 | 526.78 | 101.98 | 9.16 |
| Five runs of 2026, seeds 308 and 1–4 | 564.4 | 111.4 | 9.10 |
| 2032–2046, seeds 200–214 respectively | 483.9 | 96.7 | 8.99 |

The second group is about 8% dry. June averages 37.7 mm against 44.1 mm and October 50.3 against 57.8. Mean wind is stronger in January than July in both records. These broad checks cannot validate individual arrival times, fog frequency or extremes. A useful next comparison is hourly sequences from [MIDAS](https://artefacts.ceda.ac.uk/badc_datadocs/ukmo-midas/WH_Table.html) and [ERA5](https://cds.climate.copernicus.eu/datasets/reanalysis-era5-single-levels-timeseries), with exposure, gaps and usage terms recorded separately. Neither dataset is bundled.
