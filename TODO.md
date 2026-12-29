# The Blackwater through the year

A working to-do list for the calendar, sky, tides, weather and living shore.

A player leaves the Hythe in the light, notices a bank of cloud building, checks the battery and decides whether to go round Osea. Coming home in the dark, they recognise the Plough and find north. On the next trip they look for the same birds on a different stretch of mud because they remember what the tide did.

That is the standard for a useful simulation. Give the player real relationships they can notice, test and come to rely on within the game. Spend accuracy where it changes a decision or teaches a principle. Simplify detail that nobody can distinguish from Aquarius. Keep this a gentle game. Missing the water and having to wait can make a good story.

This is a plan. The game is unsuitable for real navigation, passage planning or tide predictions.

## 1 · Start with one night at Hythe Quay

**First playable milestone.** Tie up on 11 December 2026, run through midnight into the 12th, watch the tide against a pile, see the Sun go down and check the panel output at dawn. Repeat at 1×, 4× and 12×. Keep the current June bird trial available separately until it has matching environmental data.

**Stage one is playable.** See the [calendar and test notes](game/almanac/README.md). F2 selects the clock and replay. Read the daily sheet beside the book or press D inside the book to see the year. The Harwich gauge is a regional proxy. Its 14 days are shifted for other dates, including June. The wildlife roster stays in June, the sky has decorative clouds and the Moon on the calendar is an approximation. The save slot covers the clock, tide replay and battery.

- [x] Introduce one simulation clock with a real UTC start instant, elapsed simulation time and explicit pause, wait, save and restore. Default to one simulated second per real second. Advance it once per simulation step in [trial.gd](game/trial.gd). Keep rendering smooth between samples.
- [x] Display UK civil time using Europe/London, with GMT or BST where ambiguous. Keep UTC on source records. Test both clock changes, leap day, New Year, a long wait and a saved game opened on a computer set to another time zone. Make the repeated autumn hour unambiguous in the log.
- [x] Convert a position on [the upper Blackwater grid](coast/upper/README.md) to WGS84 latitude and longitude. Start with a surveyed map reference at Hythe. Record grid convergence so the sky, compass, chart and weather agree. Godot +X is grid east and +Z is grid south. Distinguish true, grid and magnetic bearings.
- [x] Give systems a shared query for **when and where**. Return Sun and Moon directions, water height and current, local wind and sky conditions, each with units and provenance. Allow a future query for the almanac without advancing the world or consuming random numbers. Keep forecasts separate from realised weather.
- [x] Feed two consecutive days from the lab into the game. Remove the midnight blend in dated mode. Show the station, time and height reference in a developer display alongside UTC, local date, Sun altitude, cloud and panel watts. Label unavailable values. Stop or offer a different dated scenario at the end of a recording.
- [x] Make daylight, shadow direction and charging follow that Sun. Compare a save just before midnight with a continuous run. Check the time, height, direction of change, watt-hours and next sunrise. A wait must integrate the intervening supply and loads even when most frames are skipped.

**Pass when** the instruments, shoreline, sky and battery agree at a chosen timestamp across playback speeds. Keep this small replay as a permanent regression test. A fixed, repeatable scenario also gives story missions fair retries.

## 2 · Give each tide a date and a place

- [ ] Keep three distinct quantities in metres relative to one documented datum. **Prediction** is the astronomical tide. **Observation** is the measured water level. **Residual** is observation minus prediction at the same station, time and datum. Never add a simulated surge to a gauge record that already contains the weather.
- [ ] Preserve the [Harwich E71439 station metadata](https://environment.data.gov.uk/flood-monitoring/id/stations/E71439.html) and [EA gauge documentation](https://environment.data.gov.uk/flood-monitoring/doc/tidegauge). Check vertical references against the terrain. Never mix chart datum heights with mAOD without a verified local conversion. Record missing samples and quality flags.
- [ ] Find licensed local predictions or constituents and independent checks for Maldon, Heybridge, Osea and the Lawling branch. Measure high and low water timing and height errors separately on held-out spring and neap days. Until then call Harwich a regional proxy. Avoid inventing a precise offset for every creek.
- [ ] Support historical replay and, later, a continuous calendar using validated harmonic predictions plus a separate weather contribution. Keep fresh downloads optional. Cache permitted data locally and save the dataset version. If a source is unavailable, make the fallback visible.
- [ ] Extend [the channel model](coast/upper/README.md) gradually. Check flood and ebb direction, strength, local lag, shallow cut-offs and retained pools. Do not force slack water to coincide with high or low water. Make actual depth drive grounding, exposed mud, birds and causeway access together.
- [ ] Give the book a tide curve with a Moon strip above it. Mark successive highs and lows and their range. Around new and full Moon expect larger ranges, often after a local delay. Around the quarters expect smaller ranges. Springs occur throughout the year. Some of the bigger springs fall near the equinoxes. Compare perigee, wind and pressure before explaining an unusually high water level.
- [ ] Test a fortnight, then a year. Find the largest predicted range, highest predicted high and highest observed water separately. Let the player discover whether they happened on the same day. A picture of the Moon alone cannot tell us whether the tide is coming in at Maldon.

References · [National Tidal and Sea Level Facility, tides FAQ](https://ntslf.org/tides/about-tides/tides-faq) · [surges](https://ntslf.org/storm-surges/about-storm-surges) · [tidal levels](https://ntslf.org/tides/definitions)

## 3 · Put a real sky over the boat

- [ ] Prototype an offline Python almanac with [Skyfield](https://rhodesmill.org/skyfield/api-position.html), a pinned ephemeris and a bright-star catalogue cleared for redistribution. Generate compact data for Godot. Record time span, versions, attribution and interpolation error. No network requests or Python dependency while sailing.
- [ ] Compute observer-relative Sun and Moon positions, sunrise, sunset, twilight, moonrise, moonset, illumination and waxing or waning. Orient the lit limb towards the Sun. Account for lunar parallax. Keep angular size believable through the glass. Define refraction consistently near the horizon.
- [ ] Use catalogue positions and Earth rotation for star directions. Carry the catalogue epoch through the calculation. Transform into the local horizon frame and then the game world. A turn of the wheel, a rolling deck or a change of zoom must leave the sky fixed relative to the shore at a given moment.
- [ ] Set up an independent comparison using [US Naval Observatory data](https://aa.usno.navy.mil/data/api.html). Save the exact coordinates, UTC, apparent/geometric convention and expected azimuth and altitude. Aim initially for less than 0.25° angular error above 10° elevation. Report near-horizon errors separately. This is a development target.
- [ ] **Clear November watch.** At Hythe on 15 November 2026 at 18:00, 22:00 and 02:00 the following morning, check Polaris, Dubhe and Merak in the Plough / Big Dipper, and Orion’s belt. Check stars below the horizon too. Verify that the pointer stars lead towards Polaris. Compare the same clock time in June and the same sky from the moving boat.
- [ ] Separate position from visibility. Start with visual magnitude, twilight, Moon glare, haze, horizon extinction and cloud opacity. Add direction-dependent skyglow from settlements, quays and the boat’s own lighting. Let dark adaptation recover slowly after looking at a bright screen.
- [ ] Repeat the same night near Maldon and off Osea. Looking away from town should reveal fainter stars under suitably dark conditions. A thick cloud should hide bright stars too. Check reflections, shoreline silhouettes, instrument readability and preserving night vision at the helm.

## 4 · Weather the player can read

- [ ] Collect dated local observations and seasonal distributions for temperature, dew point, pressure and trend, wind, gusts, cloud, rainfall, visibility and solar irradiance. Record station exposure, observation height and gaps. Start with a clear spell, a warm front and a showery cold front.
- [ ] Make a small moving weather map. Give air masses moisture and temperature, fronts a path, width and speed. Derive local conditions as they pass. Allow fronts to catch up and occlude. Store the seed and evolving state. Keep historical replay separate from generated weather.
- [ ] Use a few cloud layers with independent base heights, opacity and motion. Try high streaks followed by a thickening veil, lowering layered cloud and prolonged rain ahead of a warm front. Try a sharper band of showers, gusts and broken skies with a cold front. Include fronts that weaken. A cloud is a clue, never a guarantee.
- [ ] Drive cloud shadows, rain on the water, wet decks, fog, visibility, starlight and panel output from that same weather. Compare the scene, barometer and forecast as a rain band reaches one end of the river before the other.
- [ ] Replace the trial solar curve with direct and diffuse irradiance, Sun angle on each fitted panel, shading, temperature and system losses. Integrate watts into watt-hours. Compare overcast and clear June days, a December day and a night on shore power. Keep rated panel power distinct from energy collected.

Reference · [Met Office guide to weather charts and fronts](https://www.metoffice.gov.uk/api/assets/file/factsheet_11-interpreting-weather-charts_2023pdf?prefix=assets)

## 5 · Make the wind felt at the helm

- [ ] Store air and water velocities in metres per second. Report wind **from** true north clockwise and current **towards** its destination. Convert knots at the instrument boundary. Derive apparent wind from true air velocity minus boat velocity over ground. Compute hull drag relative to water.
- [ ] Test a wind from NE (045° true). Air moves towards SW (225° true). With no engine or current, a free boat should develop downwind drift. Heading, hull shape and exposed area affect leeway and yaw. Add a cross-current and compare the compass heading with the track over ground. A tied boat stays put.
- [ ] Add bank shelter and fetch, then wind duration, chop and wave direction. Compare a sheltered creek with the open reach. Test steeper, shorter waves where current opposes waves. Keep swell, wind ripples and Aquarius’s existing wake distinct. A course change must leave old wake and distant waves in place.
- [ ] Check pennants, rain, spray, floating hats, moored boats, sound and reflections against the same local wind. Allow different wind aloft. Retest the hat errand in light winds before introducing difficult conditions.

Reference · [Met Office wind conventions](https://weather.metoffice.gov.uk/guides/observations/how-we-measure-wind)

## 6 · Let the shore, book and stories follow the calendar

- [ ] Replace the fixed June in [wildlife](game/birds/README.md) and sightings with the actual date. Begin with season, tide, habitat and daylight. Use the [book calendar](book/README.md) as editorial guidance. Keep field counts, seasonal likelihood and rendering budgets separate. Preserve June as a test case.
- [ ] Document local growth, flowering, seed and winter dieback for marsh grasses, samphire and other conspicuous plants. Blend stages over weeks by habitat and inundation. Compare the same camera position in February, June, September and November.
- [ ] Add book spreads for reading cloud sequences, recognising the northern sky, interpreting a spring tide and comparing heading with track. Offer optional overlays that can be put away. Use real observations in the research edition and explain any gameplay simplifications there.
- [ ] Check wildlife trips and timed missions against daylight, sightlines, weather, depth and return windows. Save the start conditions for retries. Let a missed tide produce a quiet evening aboard where the story allows it.

## Definition of done for each step

- [ ] Save one reproducible scene with date, location, source versions, seed, expected readings and tolerances. Include a counterexample such as a full Moon at low water or cloud over an otherwise dark sky.
- [ ] Record source links, units, datum, UTC coverage, licence, attribution, uncertainty and whether a value is measured, predicted, generated or tuned. Verify redistribution rights before committing data.
- [ ] Compare against an independent reference, then check what the player can actually see, hear or infer. Test save, wait, pause, accelerated time and offline play. Measure CPU and GPU cost from the helm and through the glass. Update slow-changing values sparingly and interpolate for display.
