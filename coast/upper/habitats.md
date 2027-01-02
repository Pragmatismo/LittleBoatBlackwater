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

## First live planting pass

Run `python3 coast/upper/flora.py` from the root after rebuilding wet.png or changing the [plant calendar](../../book/data/flora.psv). Then run `godot --headless --path game --script tests/saltmarsh_test.gd`. The game reads the baked files directly. No Python or survey download is needed to play.

The [bake](flora.py) uses the connected portion of the 2026 grid across the whole upper estuary. It excludes steep cells, known structures, paths, defence lines, lakes and roads. One fixed noise field breaks up the outer edge and others bias neighbouring plants towards the same species. All cutoffs are design values. The outer limit of 31.5% connected time and soft division near 14.8% aim to leave extensive open mud. These are not physiological limits. Current water level does not redraw the colonies.

* **flora.bin** holds one gzip-compressed byte per 4 m cell. Low bits 0, 1–6 and 7 mean fallback cover, a plant in the order below, and a reserved gap respectively. Upper five bits give clump density.
* **canopy.bin** averages the same stands over 8 m into glasswort, grasses, purslane and flowering cover. It gives the bank colour beyond mesh range. These two derived layers follow the spatial data terms in [Inputs](README.md#inputs).
* **flora.json** copies the four seasonal channels in the research order. The game interpolates around mid-month using the local civil calendar. Annual glasswort also has an illustrative September–October blush. Brown blades and spent heads can persist as green cover falls.

| Plant | First cue to inspect |
|---|---|
| Annual glasswort | Low branched shoots, autumn colour, gaps after dieback |
| Common cord-grass | Tall upright blades and pale seed spikes |
| Common saltmarsh-grass | Short splayed tufts |
| Sea purslane | Silver-green cushions with paired leaves |
| Common sea-lavender | Broad low leaves and branching lilac sprays |
| Sea aster | Later violet rays with gold discs and pale spent heads |

[Regional streaming](../../game/view/strand.gd) builds at most one new 40 m tile per frame. Detailed and sparse [models](../../game/view/saltmarsh.gd) share roots. The telescope raises the detail transition from 66 to 128 m. Tile bounds affect the exact switch. Existing birds still use their own habitat rules. No feeding, nesting, sediment transport or succession is inferred from these stands.

**Check from the water.** The model samples near game X 3898, Z 3578 put all six types within about 50 m, mostly west and southwest. This is a development viewpoint in the Southey Creek area. On 15 August 2026 at noon BST the test clock returned roughly 0.62 m ODN here. Compare with February and October at similar heights. Verify sightlines, performance through the telescope, patches crossing hard surfaces and the transition to distant cover before tuning the bake.

## Inland seasons

Look across the trees behind the Prom in February, May, August and late October. The same trunks stay in view, so a winter gap in the skyline should open again the following year. Then follow a stretch of wall past Heybridge. Check how the grass heads change separately from the ground underneath. The best checks use the same viewing angle, tide and cloud cover.

* **Skyline.** The regional tree list, estimated crowns and hand-placed waterfront trees retain their positions and heights. Broad oak-like crowns dominate. A seeded subset on lower ground uses the drooping willow form. These are illustrative choices. A canopy estimate cannot identify a tree species.
* **Hedges.** Selected fence margins carry blackthorn and hawthorn. Watch for March blossom on dark branches, a second wave among May leaves and small autumn clusters of dark sloes or red haws. The fence lines guide placement. They are not a hedge survey.
* **Verge.** Red fescue represents the finer turf beside paths. Cock’s-foot adds taller heads around banks. Scattered wild carrot carries pale umbels, followed by dry brown heads. The distant ground shader blends straw, spring green and patches of late-summer gold. It does not simulate actual crop rotations or cutting dates.
* **Reeds.** A few low bank margins have tall reeds with changing plumes and persistent dead stems. The underlying terrain raises disconnected land to 2.7 m in much of the region. A closed cell near this floor is a candidate for a visual patch only. The game cannot resolve freshwater ditches from this layer. The two hard-edged park lakes are excluded.

Run `python3 coast/upper/inland.py` after changing the regional layers or [plant calendar](../../book/data/flora.psv). The bake writes the eight monthly profiles to game/book/inland.json and one gzip-compressed byte per 4 m cell to game/upper/inland.bin. Codes 3–8 correspond to blackthorn, hawthorn, fescue, cock’s-foot, carrot and reed. Zero means no placement from this pass. Trees use separate mapped positions. The same [source credits and ODbL terms](README.md#inputs) apply. All placements are examples for this fictionalised landscape.

The [renderer](../../game/view/inland.gd) batches the skyline in 384 m squares. Smaller plants share the 40 m streaming tiles and reach about 180 m. Monthly values use the same interpolation as the saltmarsh. A separate spring tint, leaf colour curve and summer drying cue are artistic parameters. Leaf clusters open and close around twig tips. Run `godot --headless --path game --script tests/inland_test.gd` to check the calendar, geometry and representative cells.
