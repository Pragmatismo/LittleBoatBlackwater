# Little Boat in the Blackwater · Development roadmap

**Next up** — finish the natural landscape for the first game, then return to Aquarius. Nineteen bird species follow the calendar. The map and simulation registers below retain the longer-term work.

## First game priorities

1. **[Natural landscape](#landscape).** Finish the remaining birds, habitat integration, strandlines and drifting leaves, insects and frost. Keep further nature detail and the major audio pass for later.
2. **[Aquarius](#aquarius-controls-and-equipment).** Refine moving around aboard, controls, UI, equipment and screens.
3. **[Mapping](#mapping).** Start with usable landings. Follow with distinctive landmarks, then give the remaining shore a lighter pass.
4. **[Human landscape](#human-landscape).** Place marks and signs first, then recognisable boats at their moorings.
5. **[Story tools](#story-tools).** Build the tools for authoring the plot and playable missions once the places and interactions work.

[Atmospherics](#atmospherics) covers the underlying water, waves, weather and power simulation. Keep its outstanding checks alongside the relevant work.

A player leaves the Hythe in the light, notices a bank of cloud building, checks the battery and decides whether to go round Osea. Coming home in the dark, they recognise the Plough and find north. On the next trip they look for the same birds on a different stretch of mud because they remember what the tide did.

That is the standard for a useful simulation. Give the player real relationships they can notice, test and come to rely on within the game. Spend accuracy where it changes a decision or teaches a principle. Simplify detail that nobody can distinguish from Aquarius. Keep this a gentle game. Missing the water and having to wait can make a good story.

This is a plan. The game is unsuitable for real navigation, passage planning or tide predictions.

## Atmospherics

**The water, waves, weather** · Most systems are playable together. The numbered milestones throughout the roadmap retain their original references for the research notes.

- [x] **Weather and water level.** [Pressure and sustained wind](lab/tide/README.md#weather-on-the-tide) now move the river. The same spring tide has calm, raised and lowered test cases, including grounding on a mapped bank.
- [x] **The Companion.** [Sea & Sky](book/README.md) has live pages and separate illustrated examples. Press A for Today’s Almanac and P for the principle. Landscape opens the bird pages.
- [ ] Check the visible wet line against the chart, daily pad and clearance in a drying creek during the North Sea surge trial.
- [x] **Light and energy.** [Moving sunlight](lab/weather/README.md#sunlight-across-the-reach) and [the solar log](lab/aquarius/power.md#sunlight-aboard) share the sky. Press S in the Companion to compare available power, useful energy and the battery.
- [ ] On a display, follow a shadow from the far bank to the roof in both views. Check the reflections, sunset and the cost at 24×. Compare the cold front with the barometer, W outlook and S log.
- [ ] **Final checks.** Repeat the passage with the weather and sound controls below. Record any local mapping problems against the relevant reach.

### 1 · Start with one night at Hythe Quay

**Repeatable test.** Tie up on 11 December 2026, run through midnight into the 12th, watch the tide against a pile, see the Sun go down and check the panel output at dawn. Repeat at 1×, 4× and 12×. Keep the June bird trial as a summer comparison.

**Clock and tide controls.** See the [calendar notes](game/almanac/README.md) and [astronomical tide checks](lab/tide/README.md). F2 selects the clock. F2 then R selects the optional Harwich gauge replay. Press D in the book for daylight, N for the night watch and T twice for the live tide page. Wildlife follows the date and light. **W** in the Companion opens the [weather outlook](lab/weather/README.md). The save slot covers clock, tide mode, wind, weather and battery.

- [x] Introduce one simulation clock with a real UTC start instant, elapsed simulation time and explicit pause, wait, save and restore. Default to one simulated second per real second. Advance it once per simulation step in [trial.gd](game/trial.gd). Keep rendering smooth between samples.
- [x] Display UK civil time using Europe/London, with GMT or BST where ambiguous. Keep UTC on source records. Test both clock changes, leap day, New Year, a long wait and a saved game opened on a computer set to another time zone. Make the repeated autumn hour unambiguous in the log.
- [x] Convert a position on [the upper Blackwater grid](coast/upper/README.md) to WGS84 latitude and longitude. Start with a surveyed map reference at Hythe. Record grid convergence so the sky, compass, chart and weather agree. Godot +X is grid east and +Z is grid south. Distinguish true, grid and magnetic bearings.
- [x] Give systems a shared query for **when and where**. Return Sun and Moon directions, water height and current, local wind and sky conditions, each with units and provenance. Allow a future query for the almanac without advancing the world or consuming random numbers. Keep forecasts separate from realised weather.
- [x] Feed two consecutive days from the lab into the game. Remove the midnight blend in dated mode. Show the station, time and height reference in a developer display alongside UTC, local date, Sun altitude, cloud and panel watts. Label unavailable values. Stop or offer a different dated scenario at the end of a recording.
- [x] Make daylight, shadow direction and charging follow that Sun. Compare a save just before midnight with a continuous run. Check the time, height, direction of change, watt-hours and next sunrise. A wait must integrate the intervening supply and loads even when most frames are skipped.

**Pass when** the instruments, shoreline, sky and battery agree at a chosen timestamp across playback speeds. Keep this small replay as a permanent regression test. A fixed, repeatable scenario also gives story missions fair retries.

### 2 · Give each tide a date and a place

#### 2A · Astronomical water level

- [x] Use offline harmonics, the shared clock and one Osea transfer across the game. Keep the measured Harwich fortnight available separately. Leave the residual unset until comparable data exist.
- [x] Show the Moon strip, highs and lows, changes in height and a live curve. End the book with sources, methods and limitations.
- [x] Compare the Harwich calculation with a measured fortnight and check an entire game year. Record largest range, highest prediction and highest observation separately in [the lab](lab/tide/README.md).

#### Weather contribution and independent checks

- [x] Keep three distinct quantities in metres relative to one documented datum. **Prediction** is the astronomical tide. **Observation** is the measured water level. **Residual** is observation minus prediction at the same station, time and datum. Never add a simulated surge to a gauge record that already contains the weather.
- [ ] Preserve the [Harwich E71439 station metadata](https://environment.data.gov.uk/flood-monitoring/id/stations/E71439.html) and [EA gauge documentation](https://environment.data.gov.uk/flood-monitoring/doc/tidegauge). Check vertical references against the terrain. Never mix chart datum heights with mAOD without a verified local conversion. Record missing samples and quality flags.
- [ ] Find licensed local predictions or constituents and independent checks for Maldon, Heybridge, Osea and the Lawling branch. Measure high and low water timing and height errors separately on held-out spring and neap days. Until then label the regional estimate as an Osea approximation. Avoid inventing a precise offset for every creek.
- [x] Apply a separate offline weather contribution to astronomical runs only. The gauge remains untouched. The fixed comparison curve and weather history survive waits and replay switches.
- [ ] Compare the regional response against same-station predictions and gauge records over independent North Sea storms. Record versions and coverage if adding downloads.

#### 2B · Tidal streams

- [x] Compute [depth-dependent streams](lab/stream/README.md) from the current mapped bed. Check flood and ebb, spring and neap days, reversal lag, shallow cut-offs, disconnection, free drift and mooring. Compare water height with speed in the Companion and preview set and drift on the chart.
- [ ] Validate set, speed and reversal time against independent local observations with position, date, time zone and sampling depth. Check recirculation near Marconi and the effect of river discharge above Heybridge.
- [ ] Model local water levels and retained pools. Check that drying, reflooding, clearance, wake and wildlife continue to agree when different parts of the estuary have different levels.
- [x] Show pressure, shelf wind and river wind separately alongside the astronomical curve. The live tide log gives Earth–Moon distance for context.
- [ ] Compare perigee, wind and pressure across a whole lunar month before attributing an unusually high water level to one cause.
- [ ] Give the player a way to find annual extremes and compare them with observations over matching periods when available. A picture of the Moon alone cannot tell us whether the tide is coming in at Maldon.

References · [National Tidal and Sea Level Facility, tides FAQ](https://ntslf.org/tides/about-tides/tides-faq) · [surges](https://ntslf.org/storm-surges/about-storm-surges) · [tidal levels](https://ntslf.org/tides/definitions)

### 3 · Put a real sky over the boat

The [night watch](game/almanac/night/README.md) is playable. Use F2 for three evening and night presets and N in the book for the finder charts.

- [x] Build an offline star catalogue and planetary series with pinned data sources, licences and a reproducible Python exporter. Godot evaluates the sky without a runtime download.
- [x] Share date and position across Sun, Moon, stars, planets, the glass and the book. Include lunar phase, parallax, apparent size, illuminated limb, rise and set. Keep geometric and apparent horizon conventions documented.
- [x] Check the 15–16 November watch at 18:00, 22:00 and 02:00, the June comparison, the Plough pointers, Orion’s Belt, Polaris, planetary positions and objects below the horizon. Record sample errors in the sky notes.
- [x] Separate visibility from position with twilight, magnitude, elevation, Moon glare, directional town glow and weather-driven cloud. Reflect moonlight from waves, the lake and wet mud.
- [ ] Compare against a second independent ephemeris such as [USNO](https://aa.usno.navy.mil/data/api.html), particularly for planets where reference and game share series coefficients. Check atmospheric refraction, lunar limb times and stellar proper motion.

### 4 · Weather the player can read

- [ ] Collect dated local observations and seasonal distributions for temperature, dew point, pressure and trend, wind, gusts, cloud, rainfall, visibility and solar irradiance. Record station exposure, observation height and gaps. Start with a clear spell, a warm front and a showery cold front.
- [x] Use Shoeburyness monthly normals and the Leigh sea temperature cycle. Compare generated years with annual rainfall, wet days and wind. Keep the assumptions in the [weather lab](lab/weather/README.md).
- [x] Make a small moving weather map. Give air masses moisture and temperature, fronts a path, width and speed. Derive local conditions as they pass. Allow fronts to catch up and occlude. Store the seed and evolving state. Keep historical replay separate from generated weather.
- [x] Feed the same atmosphere into wind, light, haze, solar charging and telescope visibility. Show the pressure trend, model cloud layers, wind and three rain traces in the Companion.
- [x] Render the model cloud layers with distinct shapes, base heights, opacity and motion. Try high streaks followed by a thickening veil, lowering layered cloud and prolonged rain ahead of a warm front. Try a sharper band of showers, gusts and broken skies with a cold front. Include fronts that weaken. A cloud is a clue, never a guarantee.
- [x] Draw distant rain shafts and dim sunlight and moonlight when cloud crosses the sight line. [Sky studies](lab/weather/README.md#clouds-over-the-river).
- [x] Share [atmospheric perspective](lab/weather/README.md#from-the-helm) between shoreline, sky and reflections. Drive nearby rain, wet windows and impact rings from the same weather.
- [x] Let rain and [wind-carried bow spray](lab/waves/README.md#spray-and-wet-surfaces) wet the deck, panels and glass. Compare the two bows in a crosswind and check drying, pause and recovery.
- [x] Project low cloud and higher layers onto the landscape and wet decks, including the reflected view and highlights on the water.
- [x] Replace the trial solar curve with direct and diffuse irradiance, Sun angle on each fitted panel, shading, temperature and system losses. Integrate watts into watt-hours. Compare overcast and clear June days, a December day and a night on shore power. Keep rated panel power distinct from energy collected.

Reference · [Met Office guide to weather charts and fronts](https://www.metoffice.gov.uk/api/assets/file/factsheet_11-interpreting-weather-charts_2023pdf?prefix=assets)

### 5 · Make the wind felt at the helm

- [x] Store air and water velocities in metres per second. Report wind **from** true north clockwise and current **towards** its destination. Convert knots at the instrument boundary. Derive apparent wind from true air velocity minus boat velocity over ground. Compute hull drag relative to water.
- [x] Test a wind from NE (045° true). Air moves towards SW (225° true). With no engine or current, a free boat should develop downwind drift. Heading, hull shape and exposed area affect leeway and yaw. Add a cross-current and compare the compass heading with the track over ground. A tied boat stays put.
- [x] Add terrain shelter, moving gusts and [wind trials](lab/wind/README.md). Give each game jetty a windsock and cups, animate the flags and bow telltale, and show heading, track and leeway in the Companion. Include a steady mode in F2.
- [x] Use [fetch and wind duration](lab/waves/README.md) for local chop and wave direction. Compare a sheltered creek with the open reach. Test steeper, shorter waves where current opposes waves. Keep the wake separate and the crests fixed to world bearings.
- [x] Add wind-driven ripple detail, shallow breaks and a trail of torn foam on steep crests.
- [x] Use [hull sections](lab/waves/README.md#what-moves-aquarius) for heave, pitch, roll and wave loads on the moving boat. Show encounter direction, pitch and heel on I.
- [ ] Extend the local wave spectrum to spatially varying distant water. Add offshore swell. Compare the motion at the helm with footage and compare the original hull with the A1 loading trials.
- [x] Use local wind for flags, hat drift and grass. Use apparent wind for the onboard ribbon and sound. Retest the hat errand in light winds.
- [ ] Check rain, spray, moored hull motion and reflections against the same local wind. Allow different wind aloft. Check windage and turning rates against observations.

Reference · [Met Office wind conventions](https://weather.metoffice.gov.uk/guides/observations/how-we-measure-wind)

### 7 · Establish the reference vessel

- [x] 7A · [Aquarius engineering study](lab/aquarius/README.md). Keep the playable launch as a comparison. Record the conversion, weight and energy budgets, tank cases, conflicting evidence and fit checks.
- [x] 7B · [Selectable A1 prototype](lab/aquarius/handling.md) with V bottom, central footwell, revised bay and drive envelope. Exercise the helm, furniture, roof and hat errand.
- [x] 7B · Compare the loaded vessel, 33 grounding probes, 18 wave samples and energy use against the reference. Record [Companion loading notes](book/research/loading.md).
- [ ] Playtest A1 before deciding whether to adopt it. Check daylight and night lighting, sightlines, cabin and deck clipping, crowded trim, spray and close manoeuvring. Then design the Companion loading spread.
- [x] Put the Guide to Aquarius in the electronics bay with replaceable system sheets, a live loading record and comparative turning trials.

### 8 · Sound and storms

- [x] Connect the [onboard mix](lab/audio/README.md) to local wind, rigging, rain, water flow, motor power, hull entry and spray. Check cabin shelter, pause and accelerated time.
- [ ] Listen on speakers and headphones, revisit the balance in calm weather and a gale.
- [x] Share a [lightning channel](lab/weather/README.md#thunder-over-the-estuary) between scene illumination, distance-delayed thunder and the live Companion plate. Provide reduced and disabled flashes independently of sound.
- [ ] Check night contrast from the wheel, cabin and telescope on a player display. Listen to near and distant thunder against the Force 9 mix.

## Aquarius controls and equipment

- [ ] Revisit Space for climbing onto and off the roof. Make the intended action clear before pressing, with predictable transitions, reliable footing and an easy return to the helm. Test in a swell with the boathook and when switching to the telescope.
- [ ] Review input conflicts, interaction prompts, UI readability and access to boat screens while underway. Keep the fun of physically moving between helm and chart.
- [ ] Add useful equipment, storage interactions and working boat screens. Update the Aquarius binder and Companion where appropriate.

## Mapping

Open the [Upper Blackwater development atlas](coast/upper/atlas/Blackwater.html) locally after pulling. Select a zone for individual landmark scores or **Stop notes** for potential game locations. [Editing and rebuilding](coast/upper/atlas/README.md).

The 13 zones follow the reach numbers below. Zone 08 keeps the Osea circuit (08–10) together. These are provisional work areas. Add omissions as we review reference photos and sail each approach.

### Order of shoreline work

- [ ] Establish a repeatable landing record. Include approach, turning room, tie-up point or pickup, usable tide window, access, services, contacts and a clear view from the boat. Test arrival, waiting and departure before dressing the site.
- [ ] Start with the existing Hythe, Osea and Maylandsea berths. Then try Heybridge and a working yard. See the [candidate stops](#candidate-stops).
- [ ] Next address recognisable landmarks, including the beach huts, Byrhtnoth statue, lock gates and club silhouettes. Finish with a lighter continuous pass over the stretches between them.

### Candidate stops

These are fictional game roles. Check each site against the game bed, structures and local references before adding a berth. A private slip or swinging mooring may suit a meeting by tender.

| Reach | Possible stops | Gameplay role |
| --- | --- | --- |
| 02 | Hythe Quay, Downs Road Boatyard, Chandlers Quay | Town errands, running repairs, traditional shipwright |
| 03 | Maldon Yacht Club cove | Short club trips, dinghies and the wreck |
| 04 | Heybridge Sea Lock, Blackwater Sailing Club | Lockkeeper, waiting for a passage, club events |
| 05–06 | Millbeach Marine Club, Goldhanger Sailing Club | Beach huts, small craft, tidal creek collections |
| 07 | Northey | Arranged wildlife rendezvous offshore |
| 09 | Osea landing | Booked passenger transfers and island supplies |
| 11 | Marconi Sailing Club | Mooring pickup, race support and an electronics contact |
| 13 | Steeple Bay holiday park | Prearranged slipway collection |
| 14 | Mundon Creek | Possible fictional private farm staging, subject to depth checks |
| 15 | Blackwater Marina, Harlow (Blackwater) Sailing Club | Heavy refits, parts deliveries and passenger work |

### Bathymetry and tidal access

Keep the [upper Blackwater bed](coast/upper/README.md) as the playable baseline. Revisit a patch when new evidence, an implausible grounding or a flow discrepancy warrants it. A familiar skyline tells us nothing about the accuracy of the depths.

- [x] Map the opposite bank and Heybridge lock, trace defences, merge historical sonar where available and identify the source on the chart. [Survey sheet](coast/upper/shoreline.png)
- [x] Check the two drying roads, the Basin and the Maylandsea branches at spring and neap high water in the simulation.
- [ ] Seek independent ODN bed levels for the unsounded western and southern branches, especially Mundon Creek. Check real access windows.
- [ ] Keep survey coverage visible in the chart review. Separate historical sonar from inferred depths around the Hythe, Heybridge and the southern branches. After a bed edit rerun spring and neap passages, drying roads and stream checks.

### Shoreline detail

**Aim for 2 across the whole playable coast.** Reserve closer work for places where the player slows down, berths or spends time on a mission. Score the continuous shore and each named site independently.

| Score | Stage | What the player can recognise from Aquarius |
| --- | --- | --- |
| 0 | Mapped | The bend, bank or site is located. Local detail still needs checking. |
| 1 | Representative | The right sort of place is in the right stretch of river. Its layout can be approximate. |
| 2 | Recognisable | A local can name it from the approach with the area label hidden. The silhouette and sequence of landmarks give it away. |
| 3 | Detailed | The near view holds up through the telescope. Paths, walls, gates, slips and pontoons match the reference views. |
| 4 | Finished | Both approaches and the close view have been checked at high and low water. Where relevant, berthing and mission sightlines have been tested. |

### Current shoreline register

First pass from the [in-game area names](game/blackwater.gd), [regional scenery](game/view/upper_front.gd), [mapping notes](coast/upper/README.md) and player feedback. Maldon, Heybridge Sea Lock and Marconi are the playtest benchmarks. Other scores are provisional. A 0 flags a site for review.

Numbers match the [tidal exposure map and habitat notes](coast/upper/habitats.md). The shore scores still describe visible scenery.

| Reach | Shore now | Sites within the reach · separate scores |
| --- | --- | --- |
| 01 · Chelmer mouth and opposite bank | 1 | Chelmer entrance **1** · FP 39 bends and benches **1** |
| 02 · Maldon waterfront | 2 | Hythe Quay and barges **2** · Queen’s Head **2** · Fish on the Quay (formerly the Jolly Sailor) **0** · St Mary’s skyline **2** |
| 03 · Promenade Park | 2 | Lake and promenade **2** · Byrhtnoth **2** · Maldon Yacht Club cove **1** · wreck **1** |
| 04 · Heybridge Basin | 1 | Sea Lock and gates **2** · Jolly Sailor **0** (missing) · sea wall and approach path **1** |
| 05 · North bank east of the Basin | 1 | Osea Leisure Park **1** · beach huts **1** |
| 06 · Goldhanger Creek | 1 | Creek entrance **1** · sea wall and path **0** |
| 07 · Northey Island | 1 | Mud banks **1** · causeway **1** · Southey Creek **1** |
| 08 · Osea north channel | 1 | The Stumble **1** · Osea causeway **1** |
| 09 · Osea south shore | 1 | Landing and jetty **1** · island frontage **1** |
| 10 · Osea eastern reach | 1 | Eastern point and shoals **1** |
| 11 · South bank at the eastern limit | 1 | Marconi Sailing Club **1** |
| 12 · Lawling Creek entrance | 1 | Mundon Stone Point **1** · branch approaches **1** |
| 13 · Steeple Bay and Mayland Creek | 1 | Holiday park **1** · creek frontage **1** |
| 14 · Mundon Creek | 1 | Upper creek **0** · moorings **0** |
| 15 · Maylandsea | 1 | Blackwater Marina **1** · waterfront and landing **1** |

- [ ] Sail each reach both ways with labels hidden. Note the first feature that gives the place away. Update the shore score and only the sites actually checked.
- [ ] Compare FP 39 bends and benches with field observations. Check the sea wall and lock approach separately from the gates.
- [ ] Prioritise clubs and marinas for close work. Check approach, turning room, usable pontoon edges and views from the helm before placing mission interactions. Keep depth questions in the bathymetry list.

## Landscape

### Natural landscape for the first game

- [ ] Feed habitat and seasonal cover into existing wildlife decisions. Check short grazing turf, exposed feeding ground, shelter and high-water roosts. Keep uncertain reed and ditch assignments provisional.
- [ ] Leave broken reeds, wrack and shell patches at recent high-water lines. Let autumn leaves drift out of the Chelmer with the local current, strand and refloat. Bound the active debris count near Aquarius.
- [ ] Add local, seasonal insect activity around flowers, sheltered water and reeds, responsive to light, warmth, rain and wind.
- [ ] Add frost to suitable exposed grass, paths and boat surfaces. Show it retreating with warming and sunlight. Keep winter days without frost possible.
- [ ] Review these effects together from the helm and telescope. Treat further fauna, environmental embellishment and extra seasonal effects as later polish.

### Seasonal wildlife and the Companion · milestone 6

- [x] Establish June behaviour and telescope identification for shelduck, common tern, cormorant and little egret.
- [x] Replace the fixed June in [wildlife](game/birds/README.md) and sightings with the actual date. Begin with season, tide, habitat and daylight. Use the [book calendar](book/README.md) as editorial guidance. Keep field counts, seasonal likelihood and rendering budgets separate. Preserve June as a test case.
- [x] Add pintail, dark-bellied brent, black-headed gull and great crested grebe. Compare seasonal model studies, survey rows and [the full year of tests](game/tests/seasons_test.gd).
- [ ] Check the 2017–19 monthly medians against more recent surveys and local sightings. Refine vegetation and sheltered-water preferences and model movements to high-water roosts.
- [x] Give knot a rising-tide flight at Northey and starlings a dusk gathering near Heybridge. Add seasonal models, feeding, telescope captions, live Companion hints and [tests for both watches](game/tests/flock_test.gd).
- [x] Add mute swan and greylag goose, with [shared vigilance](game/birds/vigilance.gd) for grazing greylags and brents. Check raised heads, neighbourhood alerts, swimming, feeding depths and the telescope.
- [x] Add [marsh harriers and peregrines](game/birds/README.md#hunting-over-the-marsh) with selective disturbance of feeding birds and waves of alarm in large flocks. Check the [December hunt](game/tests/raptor_test.gd), telescope and Companion.
- [x] Add [kingfishers and waterside perches](game/birds/README.md#a-blue-flash-on-the-bank), with adult bill colours, low flight, a directional call, hovering, dives and returns. Test fishing windows against the live tide.
- [x] Add [oystercatcher, mallard, curlew and lapwing](game/birds/README.md#shore-and-pasture) with individual feeding preferences, seasonal forms, tide-sensitive foraging and spring display flights.
- [ ] Check the shell strikes, curlew bill contact and lapwing underwing flashes through the glass in motion at normal speed.
- [ ] Watch both flights on board at 1× and under acceleration. Check the feeding edge, landings, distant contrast and zoom. Check the raptor passes at Northey, extend boat disturbance to large groups and leave wing sounds for the later audio pass.
- [ ] For each species link evidence, plumage, animations, action captions and the player entry. Update the seasonal calendar, implementation flag and game plate together. Keep distant flock counts affordable and individual birds readable through the glass.
- [ ] Check wildlife trips and timed missions against daylight, sightlines, weather, depth and return windows. Save the start conditions for retries. Let a missed tide produce a quiet evening aboard where the story allows it.

### Plants and habitats

- [x] Assemble [botanical research](book/research/flora.md) and preliminary seasonal curves for 24 plants and groups.
- [x] Screen the regional grid against a year of astronomical tides and annotate [15 reaches](coast/upper/habitats.md).
- [x] Stream [six seasonal saltmarsh plants](coast/upper/habitats.md#first-live-planting-pass) from the regional exposure grid with shared telescope placements and wind response.
- [x] Add [seasonal inland cover](coast/upper/habitats.md#inland-seasons) with branching deciduous trees, thorn blossom and fruit, field colours, rough grasses, wild carrot and reed patches.
- [ ] Compare winter skyline gaps at the Prom with summer foliage. Check hedge and reed placement, tree shadows and draw cost from the boat and through the telescope. Verify ditch positions before assigning reedbed-dependent wildlife.
- [ ] Verify substrate, wall management, restoration footprint and plant identity at Northey and Mundon. Review provisional curves against February, June, September and November views before tuning the distribution.
- [ ] Compare the same mudbank, saltmarsh edge and sea wall in June and winter. Match plant patches to height and flooding, and check bird habitat against them.

### Waterside history and field notes

- [ ] Add short illustrated entries as individual reaches gain detail. Start with the Battle of Maldon and the Northey crossing, then the timber lines visible at low water. Verify each site before identifying a fish weir, wreck or other structure. Mark disputed locations and interpretations clearly.
- [ ] Pair each entry with what can be seen from the boat, a useful viewing angle or tide and the sources in the research edition. Leave room for later mission dialogue.
- [x] The Companion already covers the night sky, tides, weather outlook, lightning and wind.
- [ ] Review those pages for missing field examples, especially reading cloud sequences, spring tides and heading versus track. Keep optional aids easy to put away.

## Human landscape

- [x] Start the [boat-type library and Marconi reference survey](book/research/boats.md) and add the identification spread to the Companion.
- [x] Place C1 afloat and on timber pads at Marconi. Add the twin-keel spread to Boats.
- [x] Add D1 and K1 on launching gear and the Sailing Dinghies comparison. Damp the moored cruiser’s response to short chop.
- [x] Replace Marconi’s generic frontage with four mapped buildings, a sloping concrete hard, a piled landing and a boat park. Add T1 to the racks and Companion. Test the footprint axes, launch clearance and hull supports.
- [ ] Review zone 11 from both approaches without labels before raising the club to Recognisable. Verify the hard edges and jetty heights against low and high water views. Check seasonal mooring rows and the guided departure towards Maldon.

- [ ] First place buoys, channel marks, shoreline markers, notices, landing signs and other cues. Check identification from each approach and through the telescope.
- [ ] Then populate moorings with stationary boats. Pick a couple of recognisable real designs for a classic small sailing boat and a rowing dinghy. Check how each lies against the pontoon or mooring as the tide changes.

### Later atmosphere and audio

- [ ] Add passing traffic after the static fleet works.
- [ ] Give audio a dedicated high-effort review when better tools or recordings are available. Revisit wind, rigging on individual boats, motor, water, thunder, bird calls, flock wings, reeds and insects. Check perspective and mix aboard and outside.
- [ ] Add walkers on the Prom and coastal paths, people at the lock and activity on pontoons. Vary numbers with time, weather and season.
- [ ] Add occupied windows, pub and quay lights, boat lights and their reflections. Keep dark stretches of coast distinct.
- [ ] Extend skyglow to individual quays and boat lighting. Test dark adaptation after looking at a screen. Repeat the same watch from Maldon and Osea under clear and overcast skies.

## Story tools

- [ ] Author ordered calls, optional local encounters and timed objectives using shared landing, character and service records. Support conditions such as date, tide, weather and equipment.
- [ ] Test a short trip with a pickup, a conversation underway and a handover. Capture reproducible starts for story retries and let ordinary missed opportunities have softer consequences.

## Definition of done for each step

- [ ] Save one reproducible scene with date, location, source versions, seed, expected readings and tolerances. Include a counterexample such as a full Moon at low water or cloud over an otherwise dark sky.
- [ ] Record source links, units, datum, UTC coverage, licence, attribution, uncertainty and whether a value is measured, predicted, generated or tuned. Verify redistribution rights before committing data.
- [ ] Compare against an independent reference, then check what the player can actually see, hear or infer. Test save, wait, pause, accelerated time and offline play. Measure CPU and GPU cost from the helm and through the glass. Update slow-changing values sparingly and interpolate for display.
