# Wind over the shallows

At the Hythe, an easterly runs out of water almost as soon as it starts. Off Osea the same wind has room to work. Press **I** and look at the difference. The upper dial tells you where the wind comes **from**. The lower reading tells you where the dominant waves travel **to**.

## Three things to try

1. Start on **14 June 2026 at 10:15 BST**. Set **F2 → Manual wind → 090° → 20 kn → Steady everywhere**. Use **Restart trial** and apply. Compare the moorings with **3**, **4** and **5**. Note the fetch, the stretch of open water behind the strongest train. An oblique reach can win over the ray pointing directly into the wind.
2. At **4**, turn the wind to **270°** without restarting. Use **T** to advance at 24× for 12½ seconds, then return to 1×. Look for the old crests amongst the new ones. The dial gives the direction carrying most energy. It can switch before the first train dies away. Repeat with zero wind to watch the sea subside.
3. Leave the wind alone. Wait in half-hour steps with **F** and compare the stream near the turn of the tide with the running tide. A following stream can carry crests past a fixed point faster. Entering a stronger opposing stream can also compress them. Two reaches with equal winds need not have the same wave steepness.

**Hs** is the model's significant height, estimated as four times the standard deviation of surface elevation. An individual crest can be larger or smaller. **Period** is the time between crests in the strongest direction at a fixed point on shore. **Length** is their spacing. The last row gives only the stream component parallel to those waves. The readings exclude prop wash and the launch's wake.

## Reproducible comparison

These are game outputs for the first experiment at its starting instant. The trial dial specifies deck speed. Development uses its 10 m equivalent. All coordinates are metres east and south of the local grid origin.

| Point | Grid | Hs | Period | Wavelength | Dominant fetch |
| --- | --- | ---: | ---: | ---: | ---: |
| Hythe berth | 1788, 2140 | 0.041 m | 0.73 s | 0.86 m | 40 m |
| Osea berth | 7600, 3228 | 0.319 m | 2.22 s | 9.01 m | 4552 m |
| South of Osea | 7600, 3600 | 0.228 m | 1.74 s | 6.45 m | 1376 m |
| Osea north channel | 7400, 1540 | 0.360 m | 2.41 s | 10.38 m | 4596 m |
| Maylandsea berth | 6335, 6340 | 0.067 m | 1.03 s | 1.73 m | 136 m |

At the south point, switching from 090° to 270° at the starting instant leaves 83% of the variance travelling west after a minute, 44% after five minutes and 8% after twenty. These are checks on the chosen memory model. There is no local wave buoy calibration here.

## Where the numbers come from

- [Young and Verhagen, 1996, equations 25–30](https://ic-coast.com/tools/wind-waves/) give the steady fetch and depth relationship for variance and peak frequency. The original Lake George observations are for a fairly uniform shallow lake. Applying them to short creeks, changing depths and a severe gale is extrapolation. Compare the UK [estuary modelling report, Annex E](https://assets.publishing.service.gov.uk/media/602e4b09e90e0709e9050da4/Development_of_estuary_morphological_models__Annex_E_Hybrid_modelling_of_managed_realignment___Project_Record.pdf#page=83).
- The [SWAN technical reference](https://swem-scholarly-storage.s3.amazonaws.com/hypoxia_2023/rutgers_roms20200313rev1013/Waves/SWAN/Docs/swantech.pdf#page=17) describes wave action, intrinsic frequency and group velocity. [The Rock Manual, chapter 4](https://kennisbank-waterbouw.tudelft.nl/DesignCodes/rockmanual/BWchapter%204.pdf#page=77) covers waves meeting currents. The game solves a one-dimensional transformation for each direction. It does not run SWAN.

## What the game approximates

[The sampler](../../game/waves.gd) reconstructs conditions at a location independently of the route taken there. The following choices are simulation assumptions.

- Twenty-four fixed bearings share the energy of each wind observation with normalised cosine-to-the-sixteenth weights. Each active ray samples the bathymetry every four metres in the upper Blackwater, stopping at a dry bank, the lock or the edge of the terrain. Narrow structures can be missed. Depth is averaged along the wet reach. The path must also have been wet at an estimated transit speed of 1.25 m/s, checked every 96 m. This avoids a long fetch appearing the moment a bar floods.
- The forcing is local 10 m mean wind, used as a proxy for wind over the fetch. Manual deck wind is divided by the existing 0.84 factor. Gusts, apparent wind and momentary lee at the mast do not drive the full sea. Each direction integrates two hours of wind history with exponential energy weights. The time constant is half a fetch transit at the group speed for an 8 m/s reference wind, bounded to 20–1500 s. This memory rule is separate from the published steady curves. Exposed bed interrupts the history. The tide at the beginning of a gauge recording is held for missing prehistory.
- First selection of manual wind supplies an established history. Subsequent changes split the history at the edit time. The F2 save slot retains up to 64 edits. Restarting, rewinding through F2 or selecting another pattern starts a fresh history. A forward time jump integrates the previous settings.
- Each ray uses the stream at half fetch as a source estimate. The dispersion solver holds shore frequency fixed and finds the incoming root at the local depth and stream. Energy follows the ratio of intrinsic frequency to absolute group speed. Uniform drift changes the rate a crest passes the bank without changing its spacing. Rays that cannot propagate upstream drop out. Gain is capped at three and tapered near blocking.
- Wave energy crossing a submerged bar is bounded by a significant height of 55% of the clearance. Waves can grow again over the remaining water. Combined height is limited by the same depth ratio and an approximate RMS slope of 0.13. There is no resolved breaker, refraction, diffraction, reflection off walls, offshore swell input, storm surge or wave feedback into the tide.
- [The local surface](../../game/view/wind_sea.gd) refreshes after five simulated seconds or eight metres, smoothing changes over two seconds. Each direction splits its variance 80/20 between the main train and a shorter companion. Phase is carried between anchors in world space. The water mesh suppresses unresolved wavelengths and damps the shallows. Nearby floating objects share the modes. Distant water is an extension of the boat's local spectrum, so a distant creek needs its own sample for a quantitative comparison. Exact crest phases can change on a clock jump. At high speed short waves can appear to reverse through temporal aliasing. Judge individual crests at 1×.
- The [water shader](../../game/view/water.gdshader) estimates compression by summing the elevation of each resolved component times its wave number. The phase rate gives the same quantity 0.2 and 0.4 seconds earlier without a history texture. Strong wind and shoaling reduce the threshold for white water. The older samples leave a torn fringe behind the crest. All thresholds, colours and decay times are artistic choices. Foam exerts no force on the boat. Fine ripples respond to the local deck wind while the longer trains retain their history.

## What moves Aquarius

There is one set of [hull lines](../../game/hull_lines.gd) for the visible launch and the [motion model](../../game/hull_motion.gd). Model −Z points to the bow and +X to starboard. In the calculations a positive pitch raises the bow, and a positive roll raises starboard. The helm reports the side that goes **down**.

The [OrcaFlex note on vessel stiffness, added mass and damping](https://www.orcina.com/webhelp/OrcaFlex/Content/html/Vesseltheory%2CStiffness%2Caddedmassanddamping.htm) describes the restoring forces and moments around a reference position. This game uses a small, independent approximation. The numbers below are tuning choices for Aquarius. We have no measured stability curve, tank data or sea trials for this boat.

### From water to hull

1. Cut the ten hull sections at the painted waterline. Account for the rake of each end when finding the nine intervening strips. The waterplane covers about 12.73 m² and its centre lies 0.37 m aft of the model origin. A narrower bow therefore has less lifting area than the quarters.
2. Every physics tick, evaluate the rendered wind sea at a port and starboard point on each strip. Place each point at the local half-width divided by √3 to capture the transverse second moment of a rectangular strip. Suppress short unresolved chop with a Gaussian filter. The launch's own wake is excluded.
3. Subtract the height of the moving hull at each point. Integrate the change of immersed area down the chines towards the keel or up the flared sides. Weight the resulting lift by distance from the centre to get pitching and rolling moments. One end can rise while the other drops, with very little net heave.
4. Apply inertia and damping at 60 Hz. The side silhouette of the topsides and a simplified cabin give the height of the wind force above an assumed centre of lateral resistance 0.21 m below water. Speed adds a small trim bias and turns add a bank.
5. Estimate surge and sway from the mean wave slopes. A difference between transverse slopes forward and aft can turn the boat. The wider stern puts the centre of that measurement further aft, so the model removes the moment that a uniformly tilted surface would otherwise introduce. Water rising against the two bow shoulders adds resistance proportional to squared entry speed and absolute forward speed, smoothed over 1.45 seconds and capped at 290 N. It always opposes motion through the water. The existing motor still draws power according to the lever setting. A slower passage at that setting uses more energy per mile.

### Assumptions and limits

Summing both halves of the nine strips down to the keel gives about 7.05 m³ below the painted waterline, equivalent to roughly 7.2 tonnes with this density. The existing drive model uses 1,120 kg. Changing to the larger mass would also change acceleration and steering. The [Aquarius engineering study](../aquarius/README.md) tests new underwater lines and an explicit load inventory in a separate static tank. The [A1 trial](../aquarius/handling.md) applies those loads to the moving boat. Press **F3** to compare the two hulls.

For now the painted waterline is the equilibrium, and the model integrates **changes** around it. The 0.70 m gameplay draught and centre-point grounding check are unchanged. The estimates use 1,020 kg/m³, a 0.28 m separation of centres of gravity and buoyancy, and pitch and roll radii of gyration of 1.87 and 0.76 m. Effective inertia multipliers for heave, pitch and roll are 3.35, 3.4 and 2.55. The corresponding damping ratios are 0.61, 0.59 and 0.44. Motion limits of ±0.44 m at the flotation centre, ±0.135 rad pitch and ±0.205 rad roll keep the first-person view bounded.

A moored boat can move vertically and rotate in pitch and roll. Lines still hold position and heading. Grounding suspends motion and waiting or recovering clears entry history. The model omits individual mooring lines, flooding, capsize, breaking-wave impacts and wave-dependent propeller immersion. It cannot supply real passage predictions.

### Controlled comparison

The [hull test](../../game/tests/hull_test.gd) tows Aquarius through a single sinusoidal train 10 m long and 0.36 m high in 5 m depth. There is no wind or stream. It discards five seconds and measures the next forty. These are simulated results, with steady trim removed from pitch.

| Encounter | Tow speed | RMS pitch | RMS roll | Mean extra resistance |
|---|---:|---:|---:|---:|
| Head sea | 2.0 m/s | 3.22° | 0.00° | 111 N |
| Head sea | 0.6 m/s | 3.25° | 0.00° | 33 N |
| Beam sea | 2.0 m/s | 0.05° | 4.99° | 13 N |
| Following sea | 2.0 m/s | 3.16° | 0.00° | 2 N |

Notice how little the pitch angle changes between the two head-sea runs. The bow still has to climb much the same slope, but the crests arrive less often and the water meets the bow more gently at the lower speed.

## Spray and wet surfaces

The [spray model](../../game/view/spray.gd) uses the entry speed on each shoulder of the bow separately. Forward motion through the water raises a small feather even in calm weather. A fast rise in immersion throws a higher fan and leaves a short-lived patch of froth in the wake field. Once airborne, groups of drops have their own velocity over ground. Gravity brings them down and the local deck wind carries the finer spray further. Steering after an impact leaves both the cloud and the foam behind.

The renderer spreads each group into mist and drops in a single batch, capped at 144 groups. A simplified envelope of the moving hull catches water on the deck, cabin and cockpit. Each side of the glass drains separately. Splashes mark a 10 cm grid attached to Aquarius. Rain wets exposed surfaces more broadly. Drainage, sunlight and wind clear the sheen. Launch speeds, drag, wetting and drying rates are visual tuning choices. Water on deck adds no mass and cannot flood the cabin.

The [spray test](../../game/tests/spray_test.gd) starts three hours into the June trial, seed 308, at (7600, 3600) south of Osea. It runs 35 seconds at full lever with heading hold. In the Force 9 run, peak group height above mean tide was about 2.2 m into the waves and 0.4 m running with them. Taking the waves 45° off the bow swapped the wet side of the windscreen. The clear spell head sea peaked near 0.5 m and left the glass clear. These are comparisons within the game. There are no field measurements of Aquarius.

## Checks and reuse

Call `water.sea_at(utc, position)` for an independent sample. Outside the map or gauge recording it returns null. Dry water returns zero height. Each band includes variance in m², wave number in rad/m, shore angular frequency in rad/s and a grid travel vector. The live state is `view.wind_sea.state`. The separate call keeps bathymetry scans out of mass tidal-chart queries.

Run from the repository root.

```sh
godot --headless --path game --script tests/waves_test.gd
godot --headless --path game --script tests/hull_test.gd
godot --headless --path game --script tests/spray_test.gd
godot --headless --path game --script tests/wind_test.gd
godot --headless --path game --script tests/wake_test.gd
```

The wave test checks the finite-depth curve, dispersion residuals, blocking, angular energy, shoal transmission, the real terrain, wind reversal, phase continuity and time jumps. It sweeps five positions every quarter-hour for six hours in each of three weather trials. The wind test exercises the F2 save slot. The wake test guards the independent packet history.
