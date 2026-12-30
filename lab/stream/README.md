# Where the water goes · upper Blackwater

Try the gap between Osea and Marconi. In the chart (**M**, then **J**), follow the arrows as you step forward with **]**. Press **0** to return to the present. In the Companion, press **T** three times from the contents and compare the crest of the blue curve with the minimum of the gold one. The height of the water and the movement of a floating hat tell different stories.

This is a game model. No local current meter series has been used to calibrate it. Do not use it for navigation.

## What the model knows

The [bed](../../coast/upper/README.md) determines how much water a reach can store and how easily water can cross into the next reach. The [tide clock](../tide/README.md) supplies the changing level and its slope. The astronomical option approximates Osea. Replay substitutes recorded Harwich levels. Neither option supplies measured currents.

1. **Find connected water.** Start with the finished 4 m bed, including the Maldon patch sampled every 4 m. For each of 14 levels from −2.6 to +2.6 m AOD, keep water deeper than 5 cm connected through a shared edge to the east boundary. In each 16 m square, count wet area and sum depth. For each face take the shallower of the adjoining depths at each of four openings. Dry sections block transport.
2. **Let reaches fill and empty.** Solve linear depth-averaged shallow-water equations for a sinusoidal oscillation with a period of 12.4206 hours (M2). The wet east boundary oscillates together. The other outer edges are closed. For adjacent squares the complex volume flow is `g d (η₁ − η₂) / (r + iω)`, with effective face depth d and surface displacement η. Sum outward flows plus `iω × wet area × η` to zero. The assumed linear drag rate is `0.003 × 0.55 / max(d, 0.04)` per second in SI units. Reference the solution to one metre of oscillation south of Osea at local (7600, 3600). Average opposing transports and divide by the cell cross-section, regularising depths below 12 cm.
3. **Use the date.** [Godot](../../game/stream.gd) interpolates the complex velocity response U in space and between the two surrounding levels. For water height h in metres AOD, the velocity is `Re(U) × (h − 0.05) + Im(U) × (dh/dt) / ω`. This is exact for the reference oscillation at a fixed stage before packing and limiting. Applying one frequency response to the full tide is an approximation. When the height stops changing the first term can still carry the boat.
4. **Handle the margins.** A second flood fill every 5 cm records the lowest connecting level for each 4 m parcel. Fade transport in around this threshold and at depths from 5 to 42 cm. Limit speed to 1.45 m/s before fading. The boat, wake, drifting objects, swimming birds, chart and book sample the stream. The water shader reads the same two active layers and connectivity mask.

## What to check on the river

[NOAA on tidal currents](https://oceanservice.noaa.gov/education/tutorial_currents/02tidal1.html) explains flood, ebb and slack. [Marconi Sailing Club](https://www.marconi-sc.org.uk/sailing/fleets/cruisers/weather-tides/) draws attention to the constriction beside Osea and a possible back eddy. The [Cefas Blackwater sanitary survey, appendix IX](https://www.cefas.co.uk/media/q3hjujn2/final-sanitary-survey-report-blackwater-2013.pdf) gives a spring peak ebb of 0.77 m/s at station A near the estuary mouth, outside the game area. It gives context for the scale of the flow. It cannot validate an individual creek.

These are simulated checks on 14 June 2026 at local (8998, 2801), near Marconi. Bearings describe where water travels, clockwise from grid north.

| Time BST | Speed in knots | Set |
| --- | ---: | ---: |
| 10:15 | 1.62 | 234° |
| Osea high water | 0.30 | 229° |
| 14:15 | 1.76 | 055° |

The eastward component changes sign within 40 minutes after that high water. Five-minute samples give mean speeds of 0.57 and 0.43 m/s on 14 and 24 June respectively, yet peaks are close at 0.96 and 0.93 m/s. Depth and channel width change through the day. A fixed spring-to-neap speed ratio would hide that difference.

Local observations of timing, direction and speed at several depths would be the best next check. The game still displays one regional water level. It stops exchange with disconnected patches without modelling the level left in them. Areas with estimated channel depths, narrow cuts below grid scale and the eastern boundary are especially uncertain. The model omits river discharge, wind stress, vertical shear and nonlinear eddies. Interpolation, compression and speed limits do not preserve exact water balance.

## Rebuilding

Run from the root after all [terrain passes](../../coast/upper/README.md). Python needs NumPy and SciPy. The files ship with the game.

```sh
OPENBLAS_NUM_THREADS=1 python3 lab/stream/bake.py
godot --headless --path game --script tests/stream_test.gd
godot --headless --path game --script tests/upper_test.gd
```

The solver checks the largest interior volume balance residual against 0.000001 m³/s before packing. Each gzip stream00–13 file holds 750 × 500 RGBA8 pixels in row order from the north. The first pair is real east and south velocity gain scaled by 512, the second imaginary east and south scaled by 192. Each byte is biased by 128 and limited to 1–255. The 3000 × 2000 byte spill grid holds the opening level as `(byte − 52) × 0.05` metres AOD, with 255 for no connection. Update the CPU and shader decoders together.
