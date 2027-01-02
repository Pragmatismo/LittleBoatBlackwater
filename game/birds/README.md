# Seasonal wildlife on the upper Blackwater

[Field notes and evidence](../../book/research/guide.md) · [Authoring](../../book/README.md) · [Telescope view](../../book/views/tern.png)

## What changes with the date

Try the same reach in January, March and June at midday. Compare similar tidal heights. Use **F2** for the date and **C** inside the Companion for the calendar. Rust dots mark the nineteen live species. **G** opens the last sighting and **B** compares the model studies with the photograph. Adult plumages change at different times for different individuals. Look for both kinds of gull in August. A drake pintail can already be in fine breeding colours in midwinter.

### Evidence and limits

[Monthly data and provenance](../../book/data/seasons.json) preserve the Blackwater Estuary rows from the 2017, 2018 and 2019 Essex Bird Reports. These Wetland Bird Survey counts cover a much larger area than the scene. In 2019, January’s 7,276 dark-bellied brents and August’s single bird describe two counts in one year. The model represents winter parties and omits exceptional summer lingerers. A missing survey month gives no correction. Zero contributes a low count. Common tern, starling, kingfisher, marsh harrier and peregrine use the calendar alone for local abundance.

The [Companion calendar](../../book/player/fields.psv) estimates when to look in the right habitat. For grebes it primarily describes the tidal reach, where summer encounters are less likely than on still inland water. The [behaviour records](../../book/data/in_game.json) contain separate design values. Local feeding polygons, true detection rates and individual migration dates are unknown. Counts do not prescribe flock sizes, boat avoidance distances, time budgets or chances of a successful fishing dive.

### From a record to an encounter

1. `season.gd` assigns the four calendar bands weights of 0, 0.11, 0.67 and 1 and divides by the highest band for that species. For each month take the median of available counts across years. Multiply the band weight by `0.65 + 0.35 × sqrt(monthly median / highest monthly median)` where measured. This modest correction keeps an unusual single count from dictating the whole season.
2. Interpolate from mid-month towards the neighbouring month using the local civil date and actual month length. Fade to zero at the edge of an excluded month. This is a game cutoff for scarce visitors. Twilight reduces activity in four steps between solar altitudes of −6° and +4°. Cormorants on suitable posts get a separate resting opportunity.
3. Multiply by the territory density and a broad preference around Northey for brents. Compare with a fixed random draw for the cell and species. The same site can persist through the season. The boat still has to get close enough to see it. Local groups are compressed, with up to eight brents or four pintails.
4. Each adult has a stable moult threshold, compared with the interpolated monthly `dress` curve. These curves and the pintail and mallard sex splits are illustrations. A bird changes between finished models, with a mixture of plumages across the population. No continuous feather growth, juveniles, nesting or breeding success is simulated.

Run `godot --headless --path game --script tests/seasons_test.gd` for 216 samples on the regional bed, three dates a month at six positions. Totals include repeat visits and cannot be compared with census totals. The test also isolates shallow feeding, disturbance, dives, winter dress, seasonal overlap, leap day and darkness on controlled patches.

## Who’s watching?

A feeding goose may stretch up and turn its head. Look away from that bird and watch the others. The head you see above the grass a few seconds later may belong to another bird.

[Shared vigilance](vigilance.gd) runs on the existing bird tick. A grazing bird has its own scan clock and can delay a look if a nearby bird of the same species already has its head up. This works for single birds too. Nobody holds a permanent role. A lookout that notices Aquarius turns towards her. Neighbours can lift their heads a fraction later. Coming much closer can still flush the party. The wider alert uses the same terrain and building sightlines as the telescope in the regional trial. The close response also works out of sight.

Greylag and dark-bellied brent are the first users. To opt in, supply the graze and watch actions and poses, a suitable grazing check, and a `vigilance` entry in the [design data](../../book/data/in_game.json). `notice` is the outer alert range, `radius` the social distance and `eye` the raised head height above the body in metres. `scan` is the nominal duration in seconds. Overlap, timing, response distances and cues between neighbours are gameplay approximations. Both the local count rows and the behavioural sources are in the research edition.

Mute swans have their own feeding sequence. They glide in pairs where space permits, reach down in shallow water and tip forward in 0.81–1.18 m of water. Deeper water is for swimming. These bands approximate what the animated neck can reach. Sheltered water near Maldon, Heybridge and inner Lawling Creek is favoured. Greylags use raised margins and can also swim. The bed height stands in for grass and the game does not yet map underwater plants. Both models show adults year round.

Run `godot --headless --path game --script tests/vigilance_test.gd` to follow two grazing groups, screen off an approach, check alarm and recovery, change feeding depth and identify both new species through the glass.

## Two watches, two clocks

[Flight logic](flock.gd) uses the same local date, tide and weather as the boat. The sites were chosen to demonstrate behaviour from navigable water. Neither is a surveyed roost. The monthly gathering weights, sizes and time windows are design choices separate from the calendar for local birds. For comparison, Blackwater knot counts in January 2017, 2018 and 2019 were 22,067, 16,452 and 13,770 across the estuary. The Chigborough starling record describes a single evening.

* **Knot, west of Northey.** Sample the height of the feeding shelf on the game bed. Compress the feeding band as the water approaches it. On a substantial flood, send sections up in succession, bank low and land above the water. The next 13.5 cm of rise sets the duration, so a fast flood cuts the watch short. The local water level includes weather. Estimate the crest from half-hour samples around the current time. Return in small parties on the ebb as ground reappears. Dusk plays no part in this decision.
* **Starling, Heybridge shore.** Small parties approach from different bearings, spiral together above cover and drop into the roost. Use a 21-minute window around the fading light. Sample cloud 20 minutes before local sunset to bring the gathering forward by up to eight minutes. This keeps the sequence steady through passing gaps. Tide plays no part in this decision.

[Shared rendering](flock_mesh.gd) updates up to 64 sections of 24 lightweight birds per site inside 1,850 m. A delayed turn crosses the flock. Individual wings beat in the shader. The telescope checks actual offsets, sightlines and visibility, recording the group with an empty individual ID. Zooming preserves the formation. Close feeding parties have separate models and behaviours. A hunting pass can disturb a formation. Boat disturbance still applies only to local parties.

Run `godot --headless --path game --script tests/flock_test.gd` for a December day at one-minute intervals, a summer comparison, cloud, ebb, a small tide, a time jump, plate loading, telescope identification and fog. The timing excludes GPU rendering.

## A blue flash on the bank

[Perch scenery](../view/perches.gd) supplies fourteen fishing places in five short stretches at the Hythe, Chelmer, Heybridge, the Prom and Maylandsea. Each twig or rail ends in the crosspiece the feet grip. The fish-facing direction points out to a test spot 1.35 m away. The positions are invented for the game, with no collision or claim of surveyed timber. The tall cormorant piles are separate.

[Kingfisher visits](kingfisher.gd) use one potential adult per stretch, outside the local feeding-party budget. A stable draw per stretch and UK day is compared with the season and daylight weight. Lower winter temperatures and individual fish are not simulated here. The calendar favours winter visits on this tidal reach. Adults keep the same bill colour throughout a visit.

* Test the current tide against the branch, regional bed, blocked water and sightline. The fishing place must be 0.85–3.05 m above the tide with at least 0.32 m of water at the strike point. The Hythe field note consults the same test, so it can recommend a promising bank even on a day when no bird visits.
* A bird pauses, tips its head to watch, then changes place or tries a dive. Occasionally it moves out to hover first. The model pitches down, sweeps its wings back, dips below the surface and returns to the perch. The little ring shares the water shader. No catch is inferred.
* A drying margin or a boat within 13 m can send it to another twig. Listen for a [synthesised whistle](../audio/kingfisher_call.gd) as it changes places. The outdoor mixer pans it at take-off and softens it inside the cabin. Exit flights follow the bank with terrain clearance but can miss small scenery obstacles.

All distances, pauses, visit weights and adult sex proportions are illustrative. See the [research edition](../../book/research/guide.md) for the local walk record, behaviour and sound sources. Run `godot --headless --path game --script tests/kingfisher_test.gd` for the telescope, dive, return, hover, displacement, call, daylight and tide checks.

## Hunting over the marsh

[The two hunters](raptor.gd) have a wider range than feeding birds. At most one of each can be active in addition to the 64 local birds. The nearest eligible site within 850 m gets a visitor. Calendar weight, twilight and a repeatable draw per site and quarter hour control visits. An occupied site can keep its visitor into the next window. The anchors stand in for suitable habitat. The window lengths, equal adult harrier sex weights, flight speeds, cooldowns and response distances are game choices. No nests, catches or population losses are simulated.

* The marsh harrier follows low search strips across the wind, adjusting to the ground, water and breeze. A pass within 29 m can put up ducks or a patch of feeding knot. Watch for a raised head among grazing geese.
* The peregrine circles and checks for local knot, starling or black-headed gulls, or a visible section of a large flock. A prospective chase must fit its direction of travel and sight range. Height and slope decide between a stoop and a flatter pursuit. The falcon breaks off on a close pass, loss of sight or a time limit and recovers before trying again. Only an attacking falcon can start an alarm within 62 m.
* The simulation samples threats five times a second. Range, approach, terrain, scenery screens and weather limit responses. A flock records the point of alarm. Neighbouring sections lift or bank after a delay based on distance. The disturbance fades back into the underlying tide or evening sequence. The telescope can label a responding section while its neighbours are still feeding. Distant streams do not receive the alarm.

Run `godot --headless --path game --script tests/raptor_test.gd` to exercise the [Northey watch](../README.md#a-winter-double-bill), local reactions, a wave through airborne starlings, telescope captions, time changes and darkness.

## Where birds come from

`reach.gd` follows Aquarius across 25 cells of 150 m, keeping at most 64 local individuals. Cell, species and world seed determine the placement attempt. Each bird then uses its own random stream. Occupied cells survive camera, zoom and neighbouring cell changes. Identities are stable within a visit. Returning to a discarded area recreates it. An identity is a local slot, unsuitable for lifetime tracking.

The manager samples the same bottom and water level as the boat, excludes blocked surfaces and bisects across depth changes to find shallow edges. Pier positions come from the scenery builder. Instant waits reset the population. During normal travel the manager checks one cell each 100 ms, trying vacant habitats after a 12 cm change or a change of twilight band. Existing cells wait until the next tide or light check across midnight. A date jump rebuilds the population. Arrivals on newly suitable ground fly in from outside the draw radius. This is a depth proxy for habitat. Food availability, nest sites, salinity and sediment are not simulated.

## Shore and pasture

The four new species use the local 64-bird budget. Their Blackwater count series have gaps in May, June and July. Those months retain the field calendar weights. The thresholds below are design choices. Measurements of individual feeding depths and local feeding success would be needed to calibrate them.

* Each oystercatcher gets a repeatable feeding preference. Hammering needs exposed ground. Prising needs water or a margin within 18 mm of it. Both can fall back to probing and all can pick at the surface. The shell is a temporary visual cue. We have no mussel-bed survey.
* Curlews alternate searching with stationary probes or quick pecks. A moving tide changes walking to wading. The model uses a single representative adult bill length.
* Lapwings use raised ground as a proxy for grazed marsh. In March to May a party leader represents a displaying male in daylight. In October to February longer departures show banking, including after a disturbance. These are small parties with separate paths. A harrier can put them up and a peregrine may select one for pursuit.
* Mallards favour the upper river and Lawling Creek. Water deeper than 12 cm switches the walking bird to swimming. In 38–56 cm a feeding bird tips up. Deeper water still allows surface feeding. An eclipse drake retains a yellow bill. We do not yet track individual flightless moult periods.

## Following a bird

| Bird | Sequence to look for | Visual cue |
| --- | --- | --- |
| Oystercatcher | Follow one individual through several feeding stops | Orange bill, pink legs and a white winter collar |
| Mallard | Graze, swim, dabble or tip up | Blue wing panel and the drake’s yellow bill even in eclipse |
| Curlew | Walk, wade, stop and probe | Downcurved bill and white wedge up the back in flight |
| Lapwing | Run, peck and pause, spring tumbling or winter banking | Crest, broad wings, pale winter throat |
| Kingfisher | Wait, look down, plunge and return, sometimes hover | Blue rump in low flight, white throat, orange on the adult female’s lower bill |
| Marsh harrier | Work low across the marsh, turn and glide | Long wings held in a shallow V, cream crown on the female, grey panels on the male |
| Peregrine | Circle, stoop or pursue, then pull out | Pointed wings swept back in a dive, black moustache, barred belly |
| Mute swan | Glide, reach down, tip tail up | Curved neck, black mask and knob, orange bill |
| Greylag goose | Graze, scan, walk or swim | Pink legs, heavy orange bill, pale forewing in flight |
| Knot | Probe wet mud, bank on a rising tide, roost | A low silver ribbon flashing white, brick-red breast in breeding dress |
| Starling | Probe turf, join a dusk flight, settle | A dark folding cloud, pale feather tips in winter |
| Pintail | Paddle, dabble or upend | A low rump when dabbling, a raised tail when reaching down in deeper shallows |
| Dark-bellied brent | Paddle, dip, graze and keep watch | Short bites on high exposed margins, a broken collar and a bright stern |
| Black-headed gull | Walk, pick on the tide line, swim, change patches by air | White leading edge, red feet, brown hood or dark ear spot |
| Great crested grebe | Swim, dive for fish or evade the boat, surface | Low back, white neck, twin crests and ruff in spring, no pile perching |
| Shelduck | Wade or paddle, sift, move on | Sweeping bill, legs showing as the mud rises, a companion can follow |
| Common tern | Patrol, hover, abandon the attempt or plunge, climb | Downward gaze, beating wings in place, wings drawn in on entry and a ring |
| Cormorant | Swim low, dive, surface elsewhere, sometimes return to a pile | Long neck, disappearing back, upright rest, slow extension of both wings |
| Little egret | Step, watch, optionally stir, strike or resume the search | Yellow foot moving, bent neck extending, legs trailing after take-off |

`bird.gd` chooses movements on the fixed simulation tick. Timings and random branches give a readable scene. No catch is awarded or inferred. Approach within a species' disturbance distance and grounded birds seek a new patch. A submerged bird finishes the dive. The tern can break off a hover. Flight paths account for ground height but do not perform detailed obstacle avoidance.

`wildlife.gd` interpolates positions, culls distant and off-axis birds, allows for the reflected view and submits the visible poses. `plumage.gd` builds each shared mesh once. `pose.gd` batches body parts by plumage into MultiMeshes. The same rig makes the book studies. Swimming joints share a sample of the water shader including the boat wake. Swimmers and their contact rings drift with the stream. A surfacing cormorant or grebe leaves a fresh ring. Keep the glass near the dive to catch a brief bearing when the watched bird comes up in clear view. The cue stays silent underwater. Run `godot --headless --path game --script tests/diver_test.gd` from the repository root to follow one bird through three dives across midnight. No per-bird viewport, physics body or navigation agent is required. The timing printed by the bird test excludes rendering and scenery construction.

## Sighting contract

With binoculars raised, `view.wildlife.sighting` is empty or a snapshot with `individual`, `species`, `name`, `plumage`, `dress`, `utc`, `action`, `caption`, `place`, `month`, `minute`, `position` and `page`. Use the stable species and action keys for future passenger requests. Copy the snapshot at exposure for a future photo. The book keeps only the last species key for navigation. Captions and text share the keys generated by [the book build](../../book/build.py).

Selection tests centre distance, magnification, submersion, terrain and approximate roof, building and pier obstructions. Narrow props and partial occlusion can still fool the reticle. Recheck visibility before using a sighting as mission proof.
