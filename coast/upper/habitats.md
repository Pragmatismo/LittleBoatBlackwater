# The reach of the tide

[Botanical evidence and plant codes](../../book/research/flora.md) · [Calendar](../../book/data/flora.psv) · [Shoreline register](../../TODO.md#current-shoreline-register)

![Modelled tidal access and 15 numbered reaches](habitats.png)

Read from blue water across brown flats towards the greens. Green means the astronomical tide reaches the ground relatively briefly. A green pixel could equally be a ramp. The three greens invite a search for pioneer, established and upper marsh as immersion decreases. Treat abrupt lines, piers and roads separately. Buff includes dry and disconnected ground as well as unsolved areas. Pins locate reaches roughly and do not mark plant records.

## What to check from Aquarius

Numbers follow the shoreline register. **Grid** means terrain and scenery interpretation. **Record** adds independent local evidence for the feature named. All vegetation assignments remain proposals. The two sides of a defence need separate observations.

| Stop | Reach | Evidence and habitat candidates | First check |
|---|---|---|---|
| 01 | Chelmer mouth and opposite bank | Grid · B W D. Narrow edges with buildings near the channel. | Walk FP 39. Distinguish willow overhang, cut bank and tidal mud. Check freshwater influence before adding reeds. |
| 02 | Maldon waterfront | Grid · hard quay, open channel, tiny pockets of mud. | Keep the Hythe frontage clear. Check gaps behind barges at low water. |
| 03 | Promenade Park | Grid · F B on land, possible P L towards the yacht club. | Mask the promenade and lake separately. Check the cove and wreck against the exposed edge. |
| 04 | Heybridge Basin | Grid · engineered lock and wall W. Possible D inland. | Keep gates and approach clear. Photograph both sides of the path. |
| 05 | North bank east of the Basin | Grid · W F near huts, flats below. S uncertain. | Separate maintained pitches and any shell ridge from exposed mud at Osea Leisure Park. |
| 06 | Goldhanger Creek | Grid · P L U in pockets, W along bank. | Look for separate colonies at creek bends and a sharp stop at the wall. |
| 07 | Northey Island | Record · [saltmarsh](https://www.nationaltrust.org.uk/visit/essex-bedfordshire-hertfordshire/northey-island/saltmarsh-at-northey-island), [western oyster pits](https://heritagerecords.nationaltrust.org.uk/HBSMR/MonRecord.aspx?uid=MNA108885). P L U mosaic. | Check restoration dates against the terrain. Preserve channels, the causeway, bare banks and pools around the old pits. Start on the Southey Creek side. |
| 08 | Osea north channel | Grid · wide flats with a broken L U fringe on the island. | Treat the Stumble and road as their own surfaces. Check road edges on both tides. |
| 09 | Osea south shore | Grid · narrow tidal edge, B inland. S unconfirmed. | Check beach material around the landing before adding sea beet. Avoid a continuous green border. |
| 10 | Osea eastern reach | Grid · P L pockets at the point with open shoals beyond. | Separate eroding edge from stable vegetation. Keep bare shoals. |
| 11 | South bank at eastern limit | Grid · W and managed F around Marconi. | Locate the actual slip, boat storage and worn ground before extending grass. |
| 12 | Lawling Creek entrance | Grid · P L U by branching channels and Mundon Stone Point. | Compare both sides of the point. Preserve unvegetated channels and scoured banks. |
| 13 | Steeple Bay and Mayland Creek | Record · [Steeple Marsh](https://heritage.essex.gov.uk/Monument/MEX1042191) west of Steeple has reclaimed ground and ditches. F W D, possible L seaward. | Distinguish improved fields, holiday pitches and open creek. Check ditch vegetation separately. |
| 14 | Mundon Creek | Record · [Mundon Marsh](https://heritage.essex.gov.uk/Monument/MEX1042189) has sea and common couch along wall and creek. W D F, L outside. | Compare tall wall grass with improved land behind the borrow dyke. Check the upper branch at low water. |
| 15 | Maylandsea | Grid · marina frontage, B F inland, local L beyond hard edges. | Exclude pontoons, yards and landing. Find where uninterrupted marsh resumes. |

## Reproduce the screening layer

From the repository root run `python3 coast/upper/habitats.py` with Godot 4, NumPy, Pillow and DejaVu fonts. The [16-bit raster](wet.png) stores counts, so use a numeric reader. Each pixel covers 4 m square. Pixel centre (column i, row j) is British National Grid (584002 + 4i, 208998 − 4j). The full 3000 × 2000 grid includes the scenery buffer. The sheet shows the northwestern 10 × 7.4 km, with the sailing rectangle outlined.

For every quarter-hour of UTC 2026 use the game's [astronomical Osea level](../../lab/tide/README.md). Count the samples strictly above both the regional bed and the [connecting sill](../../lab/stream/README.md). A closed sill gives zero. Divide by 35,040 for fraction of time. A value of 3,504 means 10% of sampled time, which could be distributed across many tides. It says nothing about the length of each visit. The 2%, 10%, 25% and 90% breaks aid visual comparison only.

Limitations include 5 cm sill quantisation, the regional bed in place of the finer Hythe inset, mixed survey dates and one common tidal surface. No surge, run-up, ponding, rainfall, salinity or sediment estimate. Compare with current habitat surveys before treating a boundary as real. For the [original data, credits and licences](README.md#inputs) see the mapping notes. The derived spatial layer follows the existing ODbL terms. Not for navigation.
