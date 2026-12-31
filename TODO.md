# The Blackwater through the year

A working to-do list for the calendar, sky, tides, weather and living shore.

A player leaves the Hythe in the light, notices a bank of cloud building, checks the battery and decides whether to go round Osea. Coming home in the dark, they recognise the Plough and find north. On the next trip they look for the same birds on a different stretch of mud because they remember what the tide did.

That is the standard for a useful simulation. Give the player real relationships they can notice, test and come to rely on within the game. Spend accuracy where it changes a decision or teaches a principle. Simplify detail that nobody can distinguish from Aquarius. Keep this a gentle game. Missing the water and having to wait can make a good story.

This is a plan. The game is unsuitable for real navigation, passage planning or tide predictions.

## 1 · Start with one night at Hythe Quay

**First playable milestone.** Tie up on 11 December 2026, run through midnight into the 12th, watch the tide against a pile, see the Sun go down and check the panel output at dawn. Repeat at 1×, 4× and 12×. Keep the current June bird trial available separately until it has matching environmental data.

**Stages one and 2A are playable.** See the [calendar notes](game/almanac/README.md) and [astronomical tide checks](lab/tide/README.md). F2 selects the clock. F2 then R selects the optional Harwich gauge replay. Press D in the book for daylight, N for the night watch and T twice for the live tide page. The wildlife cast stays in June. **W** in the Companion opens the [weather outlook](lab/weather/README.md). The save slot covers clock, tide mode, wind, weather and battery.

- [x] Introduce one simulation clock with a real UTC start instant, elapsed simulation time and explicit pause, wait, save and restore. Default to one simulated second per real second. Advance it once per simulation step in [trial.gd](game/trial.gd). Keep rendering smooth between samples.
- [x] Display UK civil time using Europe/London, with GMT or BST where ambiguous. Keep UTC on source records. Test both clock changes, leap day, New Year, a long wait and a saved game opened on a computer set to another time zone. Make the repeated autumn hour unambiguous in the log.
- [x] Convert a position on [the upper Blackwater grid](coast/upper/README.md) to WGS84 latitude and longitude. Start with a surveyed map reference at Hythe. Record grid convergence so the sky, compass, chart and weather agree. Godot +X is grid east and +Z is grid south. Distinguish true, grid and magnetic bearings.
- [x] Give systems a shared query for **when and where**. Return Sun and Moon directions, water height and current, local wind and sky conditions, each with units and provenance. Allow a future query for the almanac without advancing the world or consuming random numbers. Keep forecasts separate from realised weather.
- [x] Feed two consecutive days from the lab into the game. Remove the midnight blend in dated mode. Show the station, time and height reference in a developer display alongside UTC, local date, Sun altitude, cloud and panel watts. Label unavailable values. Stop or offer a different dated scenario at the end of a recording.
- [x] Make daylight, shadow direction and charging follow that Sun. Compare a save just before midnight with a continuous run. Check the time, height, direction of change, watt-hours and next sunrise. A wait must integrate the intervening supply and loads even when most frames are skipped.

**Pass when** the instruments, shoreline, sky and battery agree at a chosen timestamp across playback speeds. Keep this small replay as a permanent regression test. A fixed, repeatable scenario also gives story missions fair retries.

## 2 · Give each tide a date and a place

### 2A · Astronomical water level

- [x] Use offline harmonics, the shared clock and one Osea transfer across the game. Keep the measured Harwich fortnight available separately. Leave the residual unset until comparable data exist.
- [x] Show the Moon strip, highs and lows, changes in height and a live curve. End the book with sources, methods and limitations.
- [x] Compare the Harwich calculation with a measured fortnight and check an entire game year. Record largest range, highest prediction and highest observation separately in [the lab](lab/tide/README.md).

### Shoreline review before 2B

- [x] Map the opposite bank and Heybridge lock, trace defences, merge historical sonar where available and identify the source on the chart. [Survey sheet](coast/upper/shoreline.png)
- [x] Check the two drying roads, the Basin and the Maylandsea branches at spring and neap high water in the simulation.
- [ ] Seek independent ODN bed levels for the unsounded western and southern branches, especially Mundon Creek. Check real access windows and compare the bends and benches on FP 39 with field observations.

- [x] Keep three distinct quantities in metres relative to one documented datum. **Prediction** is the astronomical tide. **Observation** is the measured water level. **Residual** is observation minus prediction at the same station, time and datum. Never add a simulated surge to a gauge record that already contains the weather.
- [ ] Preserve the [Harwich E71439 station metadata](https://environment.data.gov.uk/flood-monitoring/id/stations/E71439.html) and [EA gauge documentation](https://environment.data.gov.uk/flood-monitoring/doc/tidegauge). Check vertical references against the terrain. Never mix chart datum heights with mAOD without a verified local conversion. Record missing samples and quality flags.
- [ ] Find licensed local predictions or constituents and independent checks for Maldon, Heybridge, Osea and the Lawling branch. Measure high and low water timing and height errors separately on held-out spring and neap days. Until then label the regional estimate as an Osea approximation. Avoid inventing a precise offset for every creek.
- [ ] Add a separate weather contribution to astronomical runs only. Keep fresh downloads optional. Cache permitted data locally and save the dataset version. If a source is unavailable, make the fallback visible.
### 2B · Tidal streams

- [x] Compute [depth-dependent streams](lab/stream/README.md) from the finished bed. Check flood and ebb, spring and neap days, reversal lag, shallow cut-offs, disconnection, free drift and mooring. Compare water height with speed in the Companion and preview set and drift on the chart.
- [ ] Validate set, speed and reversal time against independent local observations with position, date, time zone and sampling depth. Check recirculation near Marconi and the effect of river discharge above Heybridge.
- [ ] Model local water levels and retained pools. Check that drying, reflooding, clearance, wake and wildlife continue to agree when different parts of the estuary have different levels.
- [ ] Extend the live page with pressure and wind once available. Compare perigee, wind and pressure before explaining an unusually high water level.
- [ ] Give the player a way to find annual extremes and compare them with observations over matching periods when available. A picture of the Moon alone cannot tell us whether the tide is coming in at Maldon.

References · [National Tidal and Sea Level Facility, tides FAQ](https://ntslf.org/tides/about-tides/tides-faq) · [surges](https://ntslf.org/storm-surges/about-storm-surges) · [tidal levels](https://ntslf.org/tides/definitions)

## 3 · Put a real sky over the boat

The [night watch](game/almanac/night/README.md) is playable. Use F2 for three evening and night presets and N in the book for the finder charts.

- [x] Build an offline star catalogue and planetary series with pinned data sources, licences and a reproducible Python exporter. Godot evaluates the sky without a runtime download.
- [x] Share date and position across Sun, Moon, stars, planets, the glass and the book. Include lunar phase, parallax, apparent size, illuminated limb, rise and set. Keep geometric and apparent horizon conventions documented.
- [x] Check the 15–16 November watch at 18:00, 22:00 and 02:00, the June comparison, the Plough pointers, Orion’s Belt, Polaris, planetary positions and objects below the horizon. Record sample errors in the sky notes.
- [x] Separate visibility from position with twilight, magnitude, elevation, Moon glare, directional town glow and weather-driven cloud. Reflect moonlight from waves, the lake and wet mud.
- [ ] Compare against a second independent ephemeris such as [USNO](https://aa.usno.navy.mil/data/api.html), particularly for planets where reference and game share series coefficients. Check atmospheric refraction, lunar limb times and stellar proper motion.
- [ ] Extend skyglow to individual quays and boat lighting. Test dark adaptation after looking at a screen. Repeat the same watch from Maldon and Osea under clear and overcast skies.

## 4 · Weather the player can read

- [ ] Collect dated local observations and seasonal distributions for temperature, dew point, pressure and trend, wind, gusts, cloud, rainfall, visibility and solar irradiance. Record station exposure, observation height and gaps. Start with a clear spell, a warm front and a showery cold front.
- [x] Use Shoeburyness monthly normals and the Leigh sea temperature cycle. Compare generated years with annual rainfall, wet days and wind. Keep the assumptions in the [weather lab](lab/weather/README.md).
- [x] Make a small moving weather map. Give air masses moisture and temperature, fronts a path, width and speed. Derive local conditions as they pass. Allow fronts to catch up and occlude. Store the seed and evolving state. Keep historical replay separate from generated weather.
- [x] Feed the same atmosphere into wind, light, haze, solar charging and telescope visibility. Show the pressure trend, model cloud layers, wind and three rain traces in the Companion.
- [x] Render the model cloud layers with distinct shapes, base heights, opacity and motion. Try high streaks followed by a thickening veil, lowering layered cloud and prolonged rain ahead of a warm front. Try a sharper band of showers, gusts and broken skies with a cold front. Include fronts that weaken. A cloud is a clue, never a guarantee.
- [x] Draw distant rain shafts and dim sunlight and moonlight when cloud crosses the sight line. [Sky studies](lab/weather/README.md#clouds-over-the-river).
- [x] Share [atmospheric perspective](lab/weather/README.md#from-the-helm) between shoreline, sky and reflections. Drive nearby rain, wet windows and impact rings from the same weather.
- [x] Let rain and [wind-carried bow spray](lab/waves/README.md#spray-and-wet-surfaces) wet the deck, panels and glass. Compare the two bows in a crosswind and check drying, pause and recovery.
- [ ] Add moving cloud shadows across the landscape and wet decks. Compare the scene, barometer and forecast as a rain band reaches one end of the river before the other.
- [ ] Replace the trial solar curve with direct and diffuse irradiance, Sun angle on each fitted panel, shading, temperature and system losses. Integrate watts into watt-hours. Compare overcast and clear June days, a December day and a night on shore power. Keep rated panel power distinct from energy collected.

Reference · [Met Office guide to weather charts and fronts](https://www.metoffice.gov.uk/api/assets/file/factsheet_11-interpreting-weather-charts_2023pdf?prefix=assets)

## 5 · Make the wind felt at the helm

- [x] Store air and water velocities in metres per second. Report wind **from** true north clockwise and current **towards** its destination. Convert knots at the instrument boundary. Derive apparent wind from true air velocity minus boat velocity over ground. Compute hull drag relative to water.
- [x] Test a wind from NE (045° true). Air moves towards SW (225° true). With no engine or current, a free boat should develop downwind drift. Heading, hull shape and exposed area affect leeway and yaw. Add a cross-current and compare the compass heading with the track over ground. A tied boat stays put.
- [x] Add terrain shelter, moving gusts and [wind trials](lab/wind/README.md). Give each game jetty a windsock and cups, animate the flags and bow telltale, and show heading, track and leeway in the Companion. Include a steady mode in F2.
- [x] Use [fetch and wind duration](lab/waves/README.md) for local chop and wave direction. Compare a sheltered creek with the open reach. Test steeper, shorter waves where current opposes waves. Keep the wake separate and the crests fixed to world bearings.
- [x] Add wind-driven ripple detail, shallow breaks and a trail of torn foam on steep crests.
- [x] Use [hull sections](lab/waves/README.md#what-moves-aquarius) for heave, pitch, roll and wave loads on the moving boat. Show encounter direction, pitch and heel on I.
- [ ] Extend the local wave spectrum to spatially varying distant water. Add offshore swell. Compare the motion at the helm with footage and review the assumed mass and displacement before tuning heavier loads.
- [x] Use local wind for flags, hat drift and grass. Use apparent wind for the onboard ribbon and sound. Retest the hat errand in light winds.
- [ ] Check rain, spray, moored hull motion and reflections against the same local wind. Allow different wind aloft. Check windage and turning rates against observations.

Reference · [Met Office wind conventions](https://weather.metoffice.gov.uk/guides/observations/how-we-measure-wind)

## 6 · Let the shore, book and stories follow the calendar

- [ ] Replace the fixed June in [wildlife](game/birds/README.md) and sightings with the actual date. Begin with season, tide, habitat and daylight. Use the [book calendar](book/README.md) as editorial guidance. Keep field counts, seasonal likelihood and rendering budgets separate. Preserve June as a test case.
- [ ] Document local growth, flowering, seed and winter dieback for marsh grasses, samphire and other conspicuous plants. Blend stages over weeks by habitat and inundation. Compare the same camera position in February, June, September and November.
- [ ] Add book spreads for reading cloud sequences, recognising the northern sky, interpreting a spring tide and comparing heading with track. Offer optional overlays that can be put away. Use real observations in the research edition and explain any gameplay simplifications there.
- [ ] Check wildlife trips and timed missions against daylight, sightlines, weather, depth and return windows. Save the start conditions for retries. Let a missed tide produce a quiet evening aboard where the story allows it.

## 7 · Establish the reference vessel

- [x] 7A · [Aquarius engineering study](lab/aquarius/README.md). Keep the playable launch as a comparison. Record the conversion, weight and energy budgets, tank cases, conflicting evidence and fit checks.
- [x] 7B · [Selectable A1 prototype](lab/aquarius/handling.md) with V bottom, central footwell, revised bay and drive envelope. Exercise the helm, furniture, roof and hat errand.
- [x] 7B · Compare the loaded vessel, 33 grounding probes, 18 wave samples and energy use against the reference. Record [Companion loading notes](book/research/loading.md).
- [ ] Playtest A1 before deciding whether to adopt it. Check daylight and night lighting, sightlines, cabin and deck clipping, crowded trim, spray and close manoeuvring. Then design the Companion loading spread.

## 8 · Sound and storms

- [x] Connect the [onboard mix](lab/audio/README.md) to local wind, rigging, rain, water flow, motor power, hull entry and spray. Check cabin shelter, pause and accelerated time.
- [ ] Listen on speakers and headphones, revisit the balance and replace provisional marina sound positions as more boats are modelled.
- [x] Share a [lightning channel](lab/weather/README.md#thunder-over-the-estuary) between scene illumination, distance-delayed thunder and the live Companion plate. Provide reduced and disabled flashes independently of sound.
- [ ] Check night contrast from the wheel, cabin and telescope on a player display. Listen to near and distant thunder against the Force 9 mix.

## Definition of done for each step

- [ ] Save one reproducible scene with date, location, source versions, seed, expected readings and tolerances. Include a counterexample such as a full Moon at low water or cloud over an otherwise dark sky.
- [ ] Record source links, units, datum, UTC coverage, licence, attribution, uncertainty and whether a value is measured, predicted, generated or tuned. Verify redistribution rights before committing data.
- [ ] Compare against an independent reference, then check what the player can actually see, hear or infer. Test save, wait, pause, accelerated time and offline play. Measure CPU and GPU cost from the helm and through the glass. Update slow-changing values sparingly and interpolate for display.
