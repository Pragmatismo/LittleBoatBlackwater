# Tides for Aquarius · astronomy and weather

This is an offline teaching model for a fictional boat. Keep it out of real navigation. There is **one** time-varying water surface for the game. We can recognise a spring tide by the extra mud it uncovers, but cannot yet predict the delay along a particular creek.

## Three questions for the book

1. **What would the sky lead us to expect?** Add many periodic contributions, each with its own strength and timing. Their interference produces spring and neap cycles, unequal successive tides and slower changes. The Moon strip uses the sky model at local noon. It never sets the water height.
2. **What did the weather change?** A residual needs a measurement and prediction at the same place, instant and vertical reference. It also contains river effects and prediction and measurement errors. The game calculates a separate synthetic weather contribution. F2 then R plays the Harwich observations in place of the astronomical surface. Never subtract Osea from Harwich or add a second surge to that recording.
3. **What does that mean here?** The bed, boat draught and clearance vary independently of the survey zero. The upper Blackwater [stream model](../stream/README.md) uses both the estimated height and the rate of rise or fall to drive horizontal movement. The surface still shares one clock across the map. Local slack can differ from the turn of the tide.

[National Tidal and Sea Level Facility](https://ntslf.org/tides/about-tides/tides-faq) · [Surges](https://ntslf.org/storm-surges/about-storm-surges) · [NOAA harmonic constituents](https://tidesandcurrents.noaa.gov/about_harmonic_constituents)

## Weather on the tide

The [Met Office](https://weather.metoffice.gov.uk/learn-about/weather/types-of-weather/storms/storm-surge) explains wind setup and the approximate centimetre per hPa response. [NTSLF](https://ntslf.org/storm-surges/about-storm-surges) explains the role of the rotating sea. These references motivate the signs and scales. **All response times, effective lengths, depths and the regional wind proxy below are design estimates.** No observed Osea surge series has been fitted. This is an offline experiment, unsuitable for forecasting.

[Surge](../../game/almanac/surge.gd) samples the mean atmosphere at the Osea berth every 15 minutes UTC. Gusts, shelter, the boat’s speed and wave crests cannot pump water into the estuary. Wind stress is air density × drag coefficient × speed squared. Each signed component has its own response history, normalised to keep a steady input steady.

| Contribution | Equilibrium height in metres | History |
|---|---|---|
| Pressure | (1013.25 − hPa) × 100 / (1025 × 9.81) | Fastest adjustment |
| Shelf proxy | Southward stress × 190,000 / (24 × 1025 × 9.81) | Delayed, most weight near five hours |
| Along the Blackwater | Westward stress × 14,000 / (4 × 1025 × 9.81) | Most weight near an hour |

The wind terms balance stress against a water slope over idealised lengths and depths. Air density 1.225 kg/m³, drag coefficient 0.00155, water density 1025 kg/m³. A single air sample stands in for the regional wind. Real remote storms, rotation, tide–surge interactions, discharge, impounding behind walls and different levels up each creek are beyond this approximation. A positive contribution can accompany a falling river. Peak excess, extra height at predicted high water and the difference between two peak heights can all differ.

Reconstruct the last ten hours for any requested time, taper the oldest two hours and interpolate cached quarter-hours with cubic curves. Two empty taps keep the interpolation causal. The first manual wind establishes a steady sea at reference pressure. Later edits use the saved history (up to 64 changes), converting deck speed to the same ten-metre estimate as the waves by dividing by 0.84. Switching scenarios replaces their weather history. All source data ship with the game. No live service or observation fallback is used.

The clock adds the terms once, finds extrema of that combined curve on each UK day and calculates its slope for the streams. The illustrated fortnight stays astronomical. The daily pad, chart preview, exposed bed, waves and boat use the active surface. In a dated waterway query `weather_adjustment` is the sum in metres, `weather_parts` gives pressure, shelf and estuary in that order. Both are null on replay. `residual` remains null in both modes.

### Repeatable checks

Run `godot --headless --path game --script tests/surge_test.gd` and the companion, tide, stream and waves tests. On the 14 June 2026 trial at 10:15 BST with seed 0308 the model gives these comparisons.

| Trial | Model high water near noon, m AOD |
|---|---:|
| Calm manual | 2.40 |
| Sustained NE, 12 m/s at deck | 2.71 |
| Sustained SW, 12 m/s at deck | 2.09 |
| North Sea surge | 3.08 |

At grid (6340, 2550), the original 0.70 m test hull has 0.28 m clearance with that NE wind and touches bottom with the SW wind. The test uses the mapped bed. Changing wind at the helm takes time to produce the opposite effect. For another contrast, anchor the Force 9 trial three hours earlier. At astronomical high water the pressure term adds 35 cm while shelf and river wind remove 23 and 26 cm. The combined crest arrives roughly eight minutes early. These are regression examples, not measurements.

## From Harwich to the game

[Harwich constants](harwich.json) come from the [Slackwater Harwich BODC file](https://github.com/openwatersio/slackwater-database/blob/main/data/ticon/harwich-har-gbr-bodc.json). The station epoch ends on 31 May 2025. The file's gauge-relative mean and chart datum are **unused**. We use only the published harmonics and latitude. No underlying GESLA observations are included.

Contains constants from TICON-4 (DGFI-TUM), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Hart-Davis, M., Dettmering, D., Seitz, F. (2025). TICON-4: TIdal CONstants based on GESLA-4 sea-level records. SEANOE. [doi:10.17882/109129](https://doi.org/10.17882/109129).

[export.py](export.py) transforms 36 of 50 constituents using [UTide](https://github.com/wesleybowman/UTide) ([MIT](UTide-LICENSE.txt)). We skip SA, SSA and S1 because fitted seasonal and daily signals can include weather. We also omit 11 names without a secure direct match. EP2 and LAMBDA2 are mapped to EPS2 and LDA2. The expansion includes latitude-dependent satellite terms, the long lunar nodal cycle and shallow-water combinations. Components below one micrometre are dropped. The 264 rows in [harmonics.json](../../game/almanac/harmonics.json) contain parent name, amplitude in metres and four polynomial coefficients for phase in radians, ascending in UTC days from 1 January 2000. The result before transfer is an anomaly about the Harwich mean.

**Osea approximation.** [Environment Agency, Table 0.3](https://assets.publishing.service.gov.uk/media/6038fafde90e07055c14049b/FRS17187_What_is_coastal_squeeze_-_report.pdf#page=159) gives Osea mean sea level +0.05 m AOD and spring and neap ranges 4.9 and 3.1 m. See also [Cefas, Upper Blackwater, Table V.1](https://www.cefas.co.uk/media/gkglwwjg/final-sanitary-survey-report-upper-blackwater-estuary-2011-1.pdf). The game scales the M2 and S2 families to nominal amplitudes of 1.95 and 0.45 m and other terms by 1.25. These are design choices to approximate the local ranges. We do not have an Osea harmonic fit.

A December 2026 comparison with [LocalTides Osea](https://localtides.co.uk/england/osea-island-tide-times) suggested a longer lag at low water. Shift back 36 minutes, then advance by 12 minutes times tanh of the scaled anomaly divided by 1.3 m. Evaluate the scaled anomaly there and add 0.05 m. This smooth correction is empirical. The same month, used for tuning, gave mean absolute differences of about 7 minutes at 60 highs and 17 minutes at 59 lows. Our highs were about 0.23 m higher and lows about 0.30 m lower on average assuming a −2.63 m AOD chart zero. This comparison is with another prediction, not an independent gauge test. No third-party tide table ships with the game. Use independent local checks before adjusting a creek.

[Godot](../../game/almanac/tide.gd) restarts a cosine recurrence each UTC day. Cubic interpolation over quarter-hour samples keeps the height and slope continuous during steering. The calendar brackets extrema and refines them to the slope reversal. UK civil days include the repeated or missing clock hour. The printed minute is display precision only.

## Reproduce

With Python 3.10+, NumPy, SciPy and UTide, run from the repository root.

```sh
python3 lab/tide/export.py
python3 lab/tide/check.py
godot --headless --path game --script tests/tide_test.gd
```

- **Arithmetic.** The expansion differed from UTide FUV by less than 0.00001 m across 401 samples in 2000–2099. The Godot cache differed from direct summation by under 0.001 m in 720 spot checks. These compare implementations and say nothing about local sea-level accuracy.
- **Harwich observations.** The [EA E71439 fixture](../README.md) covers 11–25 December 2026 UTC, 1,345 quarter-hour readings. Correlation with the Harwich anomaly is 0.974. The centred RMS difference is 0.222 m. Matching prominent turns on the sample grid gives mean absolute timing differences of 10.38 minutes at 26 highs and 10.56 at 27 lows. These are separate from the Osea comparison. The fortnight's highest observation is 2.426 m AOD at 00:30 UTC on 11 December.
- **Game year.** On the 2026 quarter-hour grid the largest change is a fall of 5.62 m on 15 August, 13:30 to 20:00 UTC. The highest prediction is +2.91 m AOD at 13:00 UTC on 13 September. Pair-averaged highs and lows give approximate spring and neap ranges of 4.86 and 3.06 m. This is a one-year envelope check, not a long-term datum calculation.

Contains Environment Agency information under the [Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/).
