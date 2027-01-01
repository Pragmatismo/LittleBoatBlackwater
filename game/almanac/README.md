# The calendar aboard Aquarius

[In the cabin](../../book/views/cabin.webp) · [A daily leaf](../../book/views/leaf.webp) · [The shape of a year](../../book/views/daylight.png) · [Winter light at the Hythe](../../book/views/hythe16.webp)

Look to starboard as you step down into the cabin. Aim at the brass-topped pad beside the green book and press **E**. The paper changes at local midnight. **E** or **Esc** puts it down, **Q** returns to the helm and **X** cuts power. The boat keeps moving while you read.

Open the green book and press **D** for the daylight spread. The red line starts on today. Move the pointer across the year for each day's sunrise and sunset, or move off the graph to return to today. **C** opens the bird calendar. **W** opens the [weather outlook](../../lab/weather/README.md) and **I** opens the wind spread.

## Try a winter evening

1. Stay tied up at the Hythe. Press **F2**, choose **December dusk** and press **Enter**. Look towards the masts. Check the solar watts in F2, then close it with **Esc**.
2. At the helm or outside, **F** waits half an hour while moored. Watch the light fade. Choose **Before midnight**, read the pad and wait another half hour from the helm. Compare the date, tide times and waterline.
3. Return to **June bird trial**. Compare the same clock time in midsummer and midwinter. Compare [bird visits and dress](../birds/README.md) at the same tidal height.

F2 pauses the simulation. Use left and right to select a field and up and down, the wheel or the on-screen controls to change it. **Enter** applies the chosen UK date and time. **Esc** cancels. The preview handles leap days, advances missing spring times to the next hour and lets you choose either occurrence of a repeated autumn hour.

Applying a different time sets the scene immediately at the boat's present location. Use **F** to simulate elapsed time and integrate charging and loads. **Save current** stores the running clock, replay anchor, manual wind settings, weather pattern, seed, trial start UTC and battery in a single local slot. **Restore** leaves the vessel and mission where they are.

## One source of time

- Mission starts call `trial.set_scenario_time(utc)` with Unix seconds. [The clock](clock.gd) holds whole UTC seconds and a fractional remainder. The physics loop advances it at 1×, 4×, 12× or 24×. [UK clock rules](https://www.gov.uk/when-do-the-clocks-change) are projected across the selectable years 2000–2099, independent of the computer's time zone. The day key is the local calendar date encoded at 00:00 as a number. Use `SkyTime.from_wall` to turn that key into a UTC instant.
- [The calendar](calendar.gd) redraws its texture on date or replay changes. The front sheet has its own top-edge pivot, `TopBinding`, for future cutscenes. The printed Moon approximates the phase at local noon. The 14 log entries rotate daily.
- [The waterway](../waterway.gd) provides `state_at(utc, position)` without advancing time. Use upper Blackwater coordinates in metres, +X grid east and +Z south. The [sky calculation](sky.gd) uses a local linear conversion about Hythe Quay (British National Grid 585788, 206860 → 51.729664° N, 0.688861° E). The Sun's azimuth is clockwise from true north in degrees. Scene vectors account for approximate grid convergence. See [the night watch](night/README.md) for lunar parallax, planets and the star catalogue. The wind field supplies simulated air velocity in grid m/s. See [wind trials](../../lab/wind/README.md). [Clouds](../../lab/weather/README.md#clouds-over-the-river) follow the atmosphere. UTC drives both the passage of the weather and the fine movement visible through the glass.
- The [daylight graph](../book/daylight.gd) uses the Hythe throughout. The boat samples the Sun at its location in the upper estuary. The [solar model](../../lab/aquarius/power.md#sunlight-aboard) follows direct and diffuse light onto each panel as the hull moves. Press **S** in the Companion for the passage log. The visible sunrise threshold includes a horizon allowance, so the panels can still show zero at first light.

## What the tide times mean

The default is an [astronomical estimate for Osea](../../lab/tide/README.md) across the selected calendar. The game adds one [regional weather contribution](../../lab/tide/README.md#weather-on-the-tide) for all reaches. **A** in the Companion compares them. The F2 date preview shows astronomy alone until a weather trial is applied. The daily sheet follows the active water source. In the book press **T** for seven days either side of today, with the Moon at local noon. Hover over 14 June 2026 to see why a day can have just three turns. The next high falls after midnight BST. Press **T** again for the live curve, current location, trend, next turn and under-keel clearance. The curve shows elapsed hours, even across a change of clocks.

Select **F2** then **R** for the original recording. The [Environment Agency Harwich gauge E71439](https://environment.data.gov.uk/flood-monitoring/id/stations/E71439.html) supplies a regional proxy. The [lab fixture](../../lab/README.md) covers 11 December 2026 00:00 UTC to 25 December 00:00 UTC. These are observed levels in metres AOD. The game interpolates the 1,345 quarter-hour samples continuously across midnight. The paper lists local highs and lows from sample extrema within three hours either side. A flat crest uses its first sample. The simulated current is a separate channel model in grid metres per second.

**F2** then **R** again returns to the combined surface at the current instant. A date change also leaves replay. Old saves with a shifted recording reopen at their saved date with modelled tides. The Moon strip always shows the Osea prediction, even in gauge mode. The live curve labels the active source. At the end of the data, time stops and F2 opens for another start. These times cannot predict tides at Maldon. Use only in the game.

Contains Environment Agency information licensed under the [Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/).

## Reproduce and check

From the repository root, run `python3 lab/export_gauge.py` to regenerate the gauge file from the lab. Run `python3 book/build.py --check`, `godot --headless --path game --script tests/tide_test.gd` and `godot --headless --path game --script tests/almanac_test.gd` to check the book and game.

The [US Naval Observatory solar approximation](https://aa.usno.navy.mil/faq/sun_approx) and [rise, set and twilight conventions](https://aa.usno.navy.mil/faq/RST_defs) explain the solar model. Compare with the [Maldon June 2026 tables](https://www.timeanddate.com/sun/@2643160?month=6&year=2026). Differences of a minute or two are expected. Trees, buildings, local refraction and the actual skyline can change what you see.
