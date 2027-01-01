# Seasonal wildlife on the upper Blackwater

[Field notes and evidence](../../book/research/guide.md) · [Authoring](../../book/README.md) · [Telescope view](../../book/views/tern.png)

## What changes with the date

Try the same reach in January, March and June at midday. Compare similar tidal heights. Use **F2** for the date and **C** inside the Companion for the calendar. Rust dots mark the eight live species. **G** opens the last sighting and **B** compares the model studies with the photograph. Adult plumages change at different times for different individuals. Look for both kinds of gull in August. A drake pintail can already be in fine breeding colours in midwinter.

### Evidence and limits

[Monthly data and provenance](../../book/data/seasons.json) preserve the Blackwater Estuary rows from the 2017, 2018 and 2019 Essex Bird Reports. These Wetland Bird Survey counts cover a much larger area than the scene. In 2019, January’s 7,276 dark-bellied brents and August’s single bird describe two counts in one year. The model represents winter parties and omits exceptional summer lingerers. A missing survey month gives no correction. Zero contributes a low count. The common tern uses the calendar alone.

The [Companion calendar](../../book/player/fields.psv) estimates when to look in the right habitat. For grebes it primarily describes the tidal reach, where summer encounters are less likely than on still inland water. The [behaviour records](../../book/data/in_game.json) contain separate design values. Local feeding polygons, true detection rates and individual migration dates are unknown. Counts do not prescribe flock sizes, boat avoidance distances, time budgets or chances of a successful fishing dive.

### From a record to an encounter

1. `season.gd` assigns the four calendar bands weights of 0, 0.11, 0.67 and 1 and divides by the highest band for that species. For each month take the median of available counts across years. Multiply the band weight by `0.65 + 0.35 × sqrt(monthly median / highest monthly median)` where measured. This modest correction keeps an unusual single count from dictating the whole season.
2. Interpolate from mid-month towards the neighbouring month using the local civil date and actual month length. Fade to zero at the edge of an excluded month. This is a game cutoff for scarce visitors. Twilight reduces activity in four steps between solar altitudes of −6° and +4°. Cormorants on suitable posts get a separate resting opportunity.
3. Multiply by the territory density and a broad preference around Northey for brents. Compare with a fixed random draw for the cell and species. The same site can persist through the season. The boat still has to get close enough to see it. Local groups are compressed, with up to eight brents or four pintails. There is no distant mass-flock simulation yet.
4. Each adult has a stable moult threshold, compared with the interpolated monthly `dress` curve. These curves and the pintail sex split are illustrations. A bird changes between finished models, with a mixture of plumages across the population. No continuous feather growth, juveniles, nesting or breeding success is simulated.

Run `godot --headless --path game --script tests/seasons_test.gd` for 216 samples on the regional bed, three dates a month at six positions. Totals include repeat visits and cannot be compared with census totals. The test also isolates shallow feeding, disturbance, dives, winter dress, seasonal overlap, leap day and darkness on controlled patches.

## Where birds come from

`reach.gd` follows Aquarius across 25 cells of 150 m, keeping at most 64 local individuals. Cell, species and world seed determine the placement attempt. Each bird then uses its own random stream. Occupied cells survive camera, zoom and neighbouring cell changes. Identities are stable within a visit. Returning to a discarded area recreates it. An identity is a local slot, unsuitable for lifetime tracking.

The manager samples the same bottom and water level as the boat, excludes blocked surfaces and bisects across depth changes to find shallow edges. Pier positions come from the scenery builder. Instant waits reset the population. During normal travel the manager checks one cell each 100 ms, trying vacant habitats after a 12 cm change or a change of twilight band. Existing cells wait until the next tide or light check across midnight. A date jump rebuilds the population. Arrivals on newly suitable ground fly in from outside the draw radius. This is a depth proxy for habitat. Food availability, nest sites, salinity and sediment are not simulated.

## Following a bird

| Bird | Sequence to look for | Visual cue |
| --- | --- | --- |
| Pintail | Paddle, dabble or upend | A low rump when dabbling, a raised tail when reaching down in deeper shallows |
| Dark-bellied brent | Paddle, dip, walk or graze in company | Short bites on high exposed margins, a broken collar and a bright stern |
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
