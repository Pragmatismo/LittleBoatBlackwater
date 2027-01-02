# Boats of the Blackwater

## First collection · Marconi at Stansgate

[Companion copy](guide.md#boats-of-the-blackwater--marconi) · [Shoreline atlas](../../coast/upper/atlas/README.md) · [Development order](../../TODO.md#human-landscape)

Look for the different ways a hull meets the ground. A cruiser stands high on its keels, the dinghy sits barely a wheel above the grass, and a rack of tenders puts a row of little white hulls almost on end. Those differences should give the place away even before the clubhouse sign becomes legible.

### What the five references establish

Image numbers follow the supplied order. The times identify the screenshot files, not the time of the tide. These are observation notes. The screenshots have not been redistributed as textures or book plates.

| View | Read from the image | What remains open |
| --- | --- | --- |
| 1 · 14-47-50 · river aerial | At lower left a white motor launch with an ochre wheelhouse and open stern. A smaller open boat lies above it. Cabin yachts line the curving track. Upright white hulls stand behind the sheds. Long paired hulls show in the field on the right. | Treat the small boat as a possible tender. Check the rack and the launch identity. |
| 2 · 14-47-29 · along the hard | A low, rigged sailing boat on wheels, long trolley frames, empty supports, cones, panel seams, a dark wet strip and steps beside white weatherboarding. | The angle hides the far side of the hull. Leave the class undecided. |
| 3 · 14-48-19 · blue cruiser | High confidence. A single-masted twin-keel cruising yacht. Near keel on a timber pad, far keel in shadow, propeller and separate rudder aft. Furled headsail, bare boom, pulpit, netted guard wires, two long cabin lights, sprayhood and lifebuoy. | Sloop is a good working rig. No readable builder, exact class or length. The red-and-white band at deck level is separate from the white stripe above red antifouling. |
| 4 · 14-46-51 · clubhouse from land | Rows of covered sailing dinghies, both stepped and absent masts, small open boats and racks beside the lane. Longer and wider pairs in the park suit beach cats. | Covers hide cockpits. Identify by type. No sail numbers or badges to prove a class. |
| 5 · 14-48-34 · moorings | Several loose rows of mostly pale sailing yachts, occasional dark covers, uneven spacing and empty buoys. Compare bows within a row. | The frame covers only part of the field. Neither underwater keel types nor the complete layout can be read from it. |

### Model register

**C1, D1, K1 and T1 are in game** as scenery. Empty bays allow for D2, C2, L1 and R1. Dimensions below are provisional artwork targets in metres, length × beam. They set scene scale for blocking, with no claim to be measurements of the photographed boats or class rules.

| ID | First model and target | Geometry that has to survive at a distance | Configurations |
| --- | --- | --- | --- |
| C1 | Older bilge-keel sloop · 7.6 × 2.7 | Reference 3, rounded topsides, short raised cabin, paired feet, rudder, bow rail and sprayhood | First build. Blue with red trim for the companion’s boat. Cream and faded white variants. Moored, dried out or ashore on pads. |
| D1 | Laser / ILCA 7 singlehander · 4.23 × 1.37 | Flat narrow deck, small cockpit, one unstayed mast | Open on a launching trolley. Full sail in the book. |
| K1 | Dart 15 beach cat · 4.54 × 2.13 | Slender twin hulls, two beams, trampoline, twin rudders and clear space between bows | Mast up, blue trampoline and beach wheels. Single sail in the book. |
| T1 | Rigid rowing tender · 2.6 × 1.3 | Blunt transom, rubrail, thwarts, rowlocks, bow painter | Upright in a rack and open beside the office. Inverted, afloat or towed later. |
| D2 | Wayfarer-style doublehander · 4.8 × 1.9 | Deep open cockpit, side benches, stayed mast and jib | Wider trolley, contrasting gunwale, high tented cover or open. |
| C2 | Larger fin-keel family yacht · 9.4 × 3.2 | Higher coachroof, longer glazing, broad stern and taller rig | Deep-water rows or ashore in a cradle. Give it a distinct hull and deck mould. |
| L1 | Committee-style launch · 6.5 × 2.2 | White hull, yellow wheelhouse, little staff and open afterdeck | One distinctive local boat. Verify with a closer view before naming it. |
| R1 | Club safety RIB · 4.8 × 2.0 | Inflatable collar, centre console, outboard and stern frame | On a road trailer or afloat for club activity. Local evidence only. |

Use C1, D1, K1 and T1 together as the first comparison set. Add D2 and C2 for scale variation, then L1 and R1 for club duties. Keep the boom, rig, cover, boat name and underwater fittings interchangeable only where their attachment points agree. Use the same boat identity in the field and on the river. Preserve the mast and hull gap in distant views, then add stays, blocks and fittings through the telescope.

### C1 · bilge-keel cruiser

![C1 bow view](../../game/book/plates/c1_feet.webp)

The [Sirius design comparison](https://www.sirius-yachts.com/choosing-the-best-keel/) discusses lateral resistance, draught and standing on twin keels. A shallow fin can draw less than a particular twin-keel alternative. Keep the comparison with a typical deep fin. See also the club’s [drying rows](https://www.marconi-sc.org.uk/sailing/fleets/cruisers/moorings/). The redshank vignette illustrates the change of habitat, with no prediction of local tide time. The rudder clearance refers to our model.

Our [C1](../../game/fleet/bilge_cruiser.gd) is an original interpretation with three cabin lights per side, teak cockpit and ochre trim. The hull measures 7.60 × 2.70 m at the design stations. Model draught is 1.03 m. These dimensions belong to the artwork. Yard bays and mooring stations are illustrative.

- In [cruisers.gd](../../game/fleet/cruisers.gd), use `moor(scene, position, heading, paint)` in deep water or `ashore(scene, position, heading, paint)` on a flat yard before the scene batches props. Coordinates are game X/Z, heading in radians from east towards south and paint is an RGB hex string. Repeated colours share a mesh.
- The navy boat at (9162, 2896) has a buoy and pennant. Four wind-sea samples supply targets for heave, pitch and roll. A critically damped response runs on each simulated physics step, with a simple grounding limit. The response speeds are visual tuning choices. A time jump clears the stored motion. The model stays on station at a fixed heading. Wake response, swinging to the stream, contact physics and boarding remain outside this pass.
- The first green boat now stands on timber in the eastern park at about (9254, 3130). Keep the hard clear.
- From the root, `sh lab/fleet/build.sh` exports the same indexed mesh from Godot and renders the three book views with Blender and ImageMagick. The illustrations use studio lighting. Rebuild the text with `python3 book/build.py`. Run `godot --headless --path game --script res://tests/cruiser_test.gd` and the companion test after edits.

### D1 and K1 · Sailing Dinghies

[ILCA Sailing](https://ilcasailing.org/about-the-ilca-boat/) documents the Laser name and the shared hull. The [ILCA handbook](https://www.laserinternational.org/wp-content/uploads/2025/01/HANDBOOK_2025.pdf#page=15) illustrates the hiking strap, rig and foils. [World Sailing](https://www.sailing.org/classes/ilca-7/) identifies the 7 as the original full rig. A sailor hiking to windward increases the righting moment by moving their weight farther out.

The [UK Dart 15 Association](https://dart15.co.uk/the-dart-15.php) and [builder](https://dartcatamaran.com/dart-15) give the dimensions and rig options. Our single-sail boat has a boomless main, shrouds, bridle and twin rudders. Look for the moulded skegs instead of a daggerboard. See the [association buying guide](https://dart15.co.uk/buysell/buyguide.php) and [earlier Sprint 15 brochure](https://dart15.co.uk/buysell/Sprint%2015%20brochure%2028022011.pdf). The windward hull can lift clear when the heeling moment is sufficient. The wake description is an observation to look for on a sailing boat.

The [models](../../game/fleet/dinghy.gd) follow the published hull lengths and beams. The remaining proportions, equipment, colours and placement are illustrative. In-game both are parked in rows on the grass with sails and steering gear removed. D1 has a hand trolley, K1 has beach wheels and an aft rest. The two dressed models in the book demonstrate the rigs. There is no sailing AI or simulated crew yet. Run `sh lab/fleet/dinghies.sh` from the root to regenerate all four illustrations, then run the book and cruiser tests.

### T1 · Rowing tenders

![Open rowing tender](../../game/book/plates/tender.webp)

[T1](../../game/fleet/tender.gd) is an original pram tender with the bow narrower than the stern. See the cruiser fleet link below for the local rack. The rowlock forks, coiled painter, paired oars and three thwarts illustrate the terms on the spread. The kettle and the sound of rowing are a vignette. Sizes, finish and the assumed lean of the rack are art choices. Only the open examples carry loose oars. Run `sh lab/fleet/tenders.sh` to regenerate the two plates from the game mesh.

### Supporting equipment

- **Launching trolley** · long hand drawbar, two fat tyres, padded hull support and bow locator. Give D1 and D2 different bunks. Keep some empty by the water.
- **Cat wheels** · wide transverse axle with paired cups. Check that the trampoline clears the axle.
- **Road trailer** · drawbar coupling, winch post, rollers or bunks, guards and lighting board. Offer a nesting trolley base and a separate RIB fit.
- **Cruiser yard** · distinguish a wheeled yard trailer from a stationary fin-keel cradle with keel bed and adjustable side pads. Show C1 on two timber pads. Leave space for the rudder and propeller.
- **Tender rack** · repeated bays with retaining bars, straps and a few gaps. Check the orientation against a close photograph.

### Local evidence and reading

- [Marconi monohulls](https://www.marconi-sc.org.uk/sailing/fleets/monohull-dinghies/) names Lasers and Wayfarers among over 150 boats. The [catamaran fleet](https://www.marconi-sc.org.uk/sailing/fleets/catamarans/) describes around 70 cats and singles out the Dart 15. This supports the examples on the left page.
- [Cruiser fleet](https://www.marconi-sc.org.uk/sailing/fleets/cruisers/) describes tender racks and winter storage for up to 150 cruisers, including bilge-keel boats standing ashore. Reference 3 supplies the geometry for the right page. A tender serves a larger vessel, so several different hull forms can do the job. The dog is an imagined passenger.
- [Moorings](https://www.marconi-sc.org.uk/sailing/fleets/cruisers/moorings/) groups A–C in deep water and D–F on drying ground. The spring laying and autumn recovery concern the deep-water gear. The cruiser page lists 80 deep and 62 drying positions. Capacity, seasonal occupation and visible model count must remain separate.
- [Committee boat report](https://www.marconi-sc.org.uk/racing-ends-river/) and [club outing](https://www.marconi-sc.org.uk/chernobyl-children-water-msc/) support Jack B and RIBs in club life. They do not establish which launch appears in view 1.
- [Club history](https://www.marconi-sc.org.uk/about-marconi-sailing-club/club-history/) connects the race box to a former gun emplacement. Verify the building against a ground view before assigning that history to a particular shed.

## Zone 11 · first site pass

[Marconi](../../game/fleet/marconi.gd) replaces the four generic buildings at the map centres below and (9142,3156). Each uses the actual baked footprint axes and dimensions. The three jetty spans follow the mapped vertices. The weatherboard hut, separate pile platform, heights, roof divisions, yard tracks and hedges are interpretations of views 1, 2 and 4. The hard is a surface treatment of the existing four-metre bed. Its taper and lower edge are estimates. No depth, stream or route edits.

The yard uses 36 cruisers ashore, two dinghy fields, 14 tenders on end and three open. The nine floating cruisers are a small illustrative group. Their headings and stations are fixed. Covered D1/K1 hulls share reduced meshes in batches, with a repeatable seed for the gaps, paint and headings. The weathering shader keeps marks fixed to each hull.

## Checks for the next visit

1. **Align the site.** In game X/Z metres, the baked shore data places the club boundary roughly inside X 9099–9420, Z 3085–3318. The pier trace runs (9220,3104) → (9231,3100) → (9221,3068) → (9226,3066). Check the large footprint near (9173,3150) and smaller ones near (9218,3133) and (9299,3154) against the rooflines in views 1 and 4. Revisit these anchors if the source map changes. Compare the actual sea wall, path and bends with the [map sources](../../coast/upper/README.md). Rectify a plan view before measuring any widths. Do not scale from the oblique screenshots.
2. **Set the water contact.** Trace both edges of the concrete hard, its toe, seams, steps, gravel shoulders, jetty and separate pile structure. Take high, mid and low tide views at helm height. Preserve the ramp gradient and test the depth and turning space for Aquarius before choosing a pickup.
3. **Match the skyline.** Block the connected brick volumes, stepped dark roofs, long window bands and river balcony. Add the timber buildings, white box, hedges, access lane, mown park, caravans and fields. Compare the river and road views with the masts hidden.
4. **Populate the park.** Match rows and lanes from both aerials. Review hull support, wheel contact, cover heights and depth of the mast skyline. Keep a launch route clear.
5. **Lay the moorings.** Obtain a position plan before placing individual rows. Test swing clearance and seasonal removal. Keep fin keels in suitable depths. Turn floating boats about the bow with the local stream and wind, then settle drying boats onto the bed. Leave gaps and vary headings gently.
6. **Rehearse the opening.** Start with Aquarius already afloat by arrangement in the fictional setting. The [club’s membership page](https://www.marconi-sc.org.uk/about-marconi-sailing-club/becoming-member/) excludes motorboat launches. Keep the coating job fictional too. Test a fair-weather flood towards Maldon via the south sides of Osea and Northey. Give the guide one observation at a time, then leave the Hythe reveal quiet. Check the companion’s return window independently. Repeat the sightline test in day-two rain.

Keep zone 11 at representative until the club can be picked out from both directions without a label. The test for detail is whether a player looking back through the telescope can distinguish a boat on a trolley from one drying on its keels.
