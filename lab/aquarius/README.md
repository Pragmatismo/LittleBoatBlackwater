# Aquarius • the engineering study

**Stage 7A · Blackwater trial · 31 December 2026**  
[Loading experiments](#a-party-of-birdwatchers) · [Power and range](power.md) · [Evidence register](sources.md) · [Vessel data](aquarius.json) · [Run the tank](#run-the-tank) · [Play A1 and compare handling](handling.md) · [Technical binder and trial cards](guide.md)

Imagine four birdwatchers stepping aboard at the Hythe. Three take the stern bench. One sits on the port lounger. The skipper tucks their camera bags under the bench. Nothing has broken and the motor still has all its power. But the drive is now **106 mm deeper** in the water. On a falling tide that could decide whether the boat clears a bank.

This is our proposed first reference boat, **A1**. Try the [playable prototype](handling.md) with **F3**. The calculations below describe the static tank. The [playable launch at 47d23a7](https://github.com/Pragmatismo/LittleBoatBlackwater/tree/47d23a7548d3fbdc0d8b7d01bae663b15885141a/game) remains the handling reference. All loading results here are calculations on a fictional, unvalidated hull. Use them for game design only. They establish no passenger rating, safe load, operating limit or real passage plan.

![Aquarius A1 with solo and laden waterlines, and sections showing passenger movement](waterlines.svg)

## Recommendation

Keep the swept glass, low roof, cockpit and narrow bridge over the panels. Try a moderately veed bottom and a lower paint line. Keep a deep central footwell, reshape the bases of the furniture and put the battery beneath the cockpit. Give the drive its own position and depth. The motor, energy storage and solar target all have ordinary commercial precedents. Nothing in this first design requires experimental technology.

| Quantity | Playable reference | A1 solo trial |
|---|---:|---:|
| Hull length × moulded beam reference | 7.28 × 2.56 m | same stations above the turn of the bilge |
| Running mass | 1,120 kg | 1,907 kg including skipper and stores |
| Volume at old painted line | 7.047 m³ by game strips | 4.176 m³ in the proposed mesh |
| Volume required at rest | 1.098 m³ | 1.870 m³ |
| Waterline at body origin | fixed at 0 | 0.189 m below old paint |
| Maximum hull immersion | 0.660 m at old paint | 0.350 m |
| Depth used for grounding | 0.700 m at centre | 0.745 m at experimental skeg, static |
| Electrical input / nominal storage | 3 kW / 5.12 kWh | retain both |
| Solar / background / shore budget | 400 Wp / 28 W / 1 kW | retain as targets, revise the panel fit |

The three decimals here make the comparisons repeatable. A centimetre of modelling error is entirely plausible. In particular the skeg is a proposed point, with no installation drawing behind its exact position.

### Why the present boat can feel right

The [hull response](../../game/hull_motion.gd) measures changes in water displaced around a prescribed rest position. The springs and damping can give pleasing wave motion even though the initial buoyancy and weight do not balance. In the current geometry the old line supports roughly 7.19 tonnes in water at 1,020 kg/m³. An independent triangle integration gives 7.061 m³, within 0.2% of the strip result. Different diagonals on non-planar faces and the strip approximation account for small differences. The discrepancy with 1,120 kg is far larger.

There are three ways to proceed.

1. **Keep the paint line and the old shell.** The mass would have to approach 7.2 tonnes. That would make a very different boat. At the same thrust, the initial acceleration would be about one sixth of today's, before adding hydrodynamic inertia.
2. **Keep the old shell and let it rise.** Held level at 1,120 kg it draws about 0.20 m. With the new solo weights and free trim the old hull draws about 0.30 m and the old paint amidships is 0.40 m above water. This keeps the roomy floor but lifts the whole silhouette, alters windage and calls for a separate drive fit.
3. **Test A1.** At the old line even the new shape would support 4.26 tonnes. Let it find its own waterline as well. This retains more of the silhouette and gives a credible place for the drive. The price is a real cabin layout problem, quantified below.

## What sort of boat is she?

Our fictional donor is a late-1980s British GRP sports cruiser. The previous owner removed the petrol sterndrive, closed the transom, added an electric drive and spent years improving the cabin and electronics. His Marconi background is story material. All the machinery estimates work without a secret invention.

| Contemporary comparison | Length × beam | Listed displacement | What it tells us |
|---|---:|---:|---|
| [1989 Fairline Sprint 21, Boatshed](sources.md#hulls) | 7.00 × 2.46 m | 2,133 kg | GRP planing hull, single Volvo AQ205 V6, 0.81 m listed draught |
| [1989 Sprint 21, Essex listing](sources.md#hulls) | 7.00 × 2.45 m | 3,000 kg | Same model, different example and broker. A substantial disagreement |
| [1989 Sealine, listed as 218 Envoy](sources.md#hulls) | 7.16 × 2.46 m | 1,650 kg | Similar envelope, different engine and fit |
| [1994 Sealine 240 Senator](sources.md#hulls) | 7.50 × 2.49 m | 2,100 kg | Slightly later, larger petrol cruiser |

These are particulars for individual boats. Their load states, drives and measurement conventions are uncertain. Do not average the masses, transfer the listed draught to the bare hull, or use them to infer a certified design. They help us judge the scale of the answer.

### Conversion ledger

Start with the common structure below. For a fictional petrol version allow 353 kg for an AQ205-class package, 25 kg for tank and associated hardware, and 100 L of petrol at an assumed 0.74 kg/L. That gives **2,010 kg** before people, water and loose gear. The 353 kg is a secondary catalogue figure with uncertain drive scope. Treat it as a single allowance, avoid counting a second leg. Fuel fill and tank mass are scenario assumptions.

Remove those 452 kg and add the 191.2 kg refit below. The rebuilt light boat weighs **1,749.2 kg** by our own inventory convention. The location matters as much as the net change. A stern engine replaced by a low battery further forward removes a large stern-down moment. We have no reliable donor weight distribution, so we solve the converted boat from its own components.

| Group | kg | Basis |
|---|---:|---|
| Moulded shell, finishes and local thickening | 695 | Design allowance, highest uncertainty |
| Stringers, frames, bulkheads and original transom | 188 | Estimate, excludes the later repair |
| Deck, sole and cockpit mouldings | 176 | Estimate |
| Coachroof, pillars and glazing | 116 | Estimate with a relatively high centre |
| Cabin lining, berth and cabinetry | 114 | Estimate, biased to port |
| Cockpit seating and lockers | 95 | Estimate, concentrated aft |
| Rails, cleats, fenders | 54 | Estimate |
| Anchor and chain | 28 | Estimate at the bow |
| Helm and steering | 37 | Estimate, starboard |
| Services and equipment | 55 | Pumps, tanks empty, legacy wiring, navigation and hotel equipment |
| **Common subtotal** | **1,558** | Shared across the donor comparison |
| Transom repair | 30 | New structure |
| Pod / mount, driver allowance and rudder | 15.3 + 27.7 | Published pod figure plus estimated balance of installation |
| Battery / cradle, protection and cabling | 48.5 + 24 | E100 reference plus additional installation allowance |
| Shore charger / solar controller | 4.5 + 6 | Catalogue mass references |
| Roof / bow PV / fittings | 24.4 + 3.8 + 7 | Module references and estimated supports |
| **Refit subtotal** | **191.2** | [Equipment notes](power.md) |
| Fresh water / provisions and kit / skipper | 35 + 38 + 85 | Movable or consumable loads |
| **Solo departure** | **1,907.2** | Simulated running condition |

The [component ledger](aquarius.json) contains every centre in metres. All centres are estimates, even for weighed commercial components. The water is a fixed point load for now. Tank slosh and the loss of stability due to a free liquid surface remain open.

**Check the largest unknown first.** The A1 external mesh including ends and rim measures about 31.58 m². Allocating 695 kg implies 22.0 kg/m². At a hypothetical effective laminate density of 1,500 kg/m³ that would be 14.7 mm uniformly distributed. This is a mass-equivalent thickness including finishes and heavy areas. It is quite a substantial allowance. Real laminate schedules vary locally with reinforcement, core and resin content. [Construction references](sources.md#construction-and-stability) do not establish the thickness of this hull. Seek actual stripped hull weights or a construction drawing before choosing it permanently.

Changing the first four rows together by ±15% gives 1,731–2,083 kg solo and 0.732–0.757 m deepest static draught. Changing density alone from 1,000 to 1,025 kg/m³ gives 0.748 to 0.744 m. These are sensitivity runs, not confidence intervals. The choice of drive mounting height easily dominates the latter difference.

## The cabin is the constraint

The ten longitudinal stations come from [the existing offsets](../../game/hull_lines.gd). A1 retains the upper bands down to y = +0.105 m. Below that it joins a hard chine at 86% of each station's half-beam to a centre keel. Both rise towards the bow. At z = 2.18 m the bottom rises 0.34 m over 1.062 m of half-width, about 17.8° of local deadrise. The aftmost section is about 21.4°. These are trial shapes. Fair the aft run and the narrow stem before building the final mesh.

[The current saloon](../../game/view/fitout.gd) has a 1.70 m wide rectangular sole with its walking surface at −0.30 m and underside at −0.36 m. A V bottom takes away space at the sides first. Simply swapping the mesh would leave parts of the furniture outside.

| Checked envelope | Smallest signed gap to outside skin | Decision for the prototype |
|---|---:|---|
| Existing full-width sole | −247 mm | Reject this combination |
| 600 mm central footwell, underside −0.34 m | +57 mm | Keep the central walking height and step the sides up |
| Existing lower electronics shelf | −6 mm | Raise or shorten the bottom of the bay |
| E100 under cockpit, centred at z = 1.32 m | +178 mm | Keep as first location to detail |
| Second E100 at z = 2.06 m | +168 mm | Reserve space subject to access and structural checks |

These are vertical samples on a grid of at most 25 mm, before laminate, supports and access. Each pack spans 630 mm across the boat and 320 mm fore and aft, from y = −0.24 to 0. The cockpit slab above starts at +0.216 m. The proposed footwell runs from z = −1.80 to +0.40 m. Taper furniture against the sides, check the forward bulkhead and door runners, and keep the sofa lid, laptop, book and boathook locker usable. Preserve the first-person sightline and measure headroom at the sloped windscreen. Audit every interior mesh before switching hulls. These few checks cannot certify a fit.

## A party of birdwatchers

Each guest contributes 95 kg. Four camera bags add 80 kg. The skipper stays aboard. The standing case is a moment experiment with approximate human centres. It makes no claim that four bodies can occupy those exact spots in the finished cockpit.

| Case | kg | Heel | Trim | Hull draught | Deepest point | Lowest rim |
|---|---:|---:|---:|---:|---:|---:|
| Solo at helm | 1,907 | +0.42° | +0.09° | 350 mm | 745 mm | 821 mm |
| Skipper on foredeck | 1,907 | −1.12° | −0.70° | 375 mm | 715 mm | 840 mm |
| Another E100 | 1,956 | +0.40° | +0.24° | 351 mm | 754 mm | 810 mm |
| Guests seated, bags aft | 2,367 | −1.47° | +2.02° | 430 mm | 851 mm | 672 mm |
| Guests standing to starboard | 2,367 | +8.86° | +1.72° | 401 mm | 820 mm | 543 mm |
| Seated, bags moved forward | 2,367 | −1.37° | +1.30° | 399 mm | 827 mm | 706 mm |
| 500 kg low near centre | 2,407 | +0.34° | +0.04° | 393 mm | 785 mm | 783 mm |
| Same 500 kg aft | 2,407 | +0.38° | +2.14° | 439 mm | 859 mm | 685 mm |
| Guests plus central 500 kg | 2,867 | −1.27° | +1.87° | 466 mm | 888 mm | 640 mm |
| Hypothetical 500 kg lighter build | 1,407 | +1.37° | +0.37° | 297 mm | 707 mm | 836 mm |

Positive angles mean starboard down and stern down respectively. The rim is the lowest modelled gunwale edge above the plane. Actual openings, transom cutouts and downflooding need separate checks. The 500 kg cases are numerical stress tests. Removing that much from the shell, structure, deck and lining would require a different build. An extra 500 kg of batteries also needs actual volume, supports and a second electrical design.

**Try moving weight vertically.** Run `low_500` and `high_500`. Moving the same mass up 1.31 m changes deepest draught by less than a millimetre, yet the local restoring lever slope falls from 1.24 to 0.97 m per radian. A waterline alone cannot tell the player how strongly the boat will resist heel. The future Companion should draw both centres, the proposed waterline and a small-angle righting comparison.

## Run the tank

Python 3.10 or later, standard library only. From the repository root run any of the following.

```sh
cd lab/aquarius
python3 tank.py
python3 tank.py solo party starboard party_bags_forward
python3 tank.py --original solo
python3 compare.py
python3 checks.py
python3 tank.py --csv > results.csv
python3 plate.py
```

Copy [aquarius.json](aquarius.json), add a case under `cases` and run `python3 tank.py --spec myboat.json mycase`. A row like `"skipper": [85, 0, 2.0, -2.85]` moves the existing person. A new ID adds mass. A zero mass removes it. An optional `include` takes one other flat case before applying overrides. Keep the hull stations and section rules together for this schema. The power and drawing scripts are specific to this boat. They use the supplied reference file.

### Reading the numbers

- Local axes match the shell. Each row is kg, x starboard, y up from the old paint and z aft, all in metres. The old paint is a fixed construction datum. The line on the water moves.
- [The tank](tank.py) calculates total mass and its weighted centre G, mirrors the hull sections, closes the ends and clips the triangles to a plane `y = line + u x + v z`. Signed tetrahedra with an apex on that plane give the immersed volume and its centroid B. The closing cap contributes zero. It solves for equal mass and displacement and for B and G to share a vertical along the plane normal. Heel and trim are the two section angles atan(u) and atan(v).
- [The CSV](results.csv) records G and B in body coordinates. Volume is m³. Bow and stern are signed immersion at the extreme keel vertices. A negative bow means the forefoot is clear. Hull, deepest point, rim and cover are vertical distances in metres. Cover measures the top of the propeller disc below still water. The original switch substitutes the old shell only. Compare hull and line there, since the A1 drive envelope has no validated legacy mounting.
- Slope is the derivative of the restoring lever about body z per radian of heel at fixed trim and constant displacement. The tank perturbs the intercept and slope by 0.0001 and eliminates the volume change. A positive value describes local restoring tendency. It does not give a large-angle stability curve. [Tests](checks.py) include an analytic box, mirror symmetry, force and moment balance, transferred loads, battery endurance and the known floor clash.
- The model stops if the rim immerses or the solver fails. Stay near upright. It does not simulate acceleration, dynamic trim, free-surface liquids, flooding, wind heel, rolling passengers, propeller ventilation or displacement of appendages. No wave response coefficients were fitted to these equilibrium results.

## Stage 7B acceptance checklist

See the [handling report](handling.md) for completed tests and outstanding visual checks.

1. Prototype the central footwell, shaped furniture and underfloor machinery in a separate vessel resource. Check the door, seat boxes, helm, hook, telescope, roof climb, chart and camera against the actual mesh. Resolve the drive installation and rudder envelope.
2. Derive geometry, static pose, mass, buoyancy and grounding probes from the same specification. Recompute after changes to load. Sample the bed at keel stations and appendages. Show which point limits clearance. Distinguish a soft grounding on mud from first contact with the drive.
3. Compute rotational inertia from component extents and offsets. A shell represented by one point is inadequate for that job. Revisit added mass, damping, wind moment, lateral area, drag and yaw, then drive the 18 wave samples about the new equilibrium. Include a settled-load test before applying passenger motion. Use the actual bow entries for spray and future sound.
4. Compare against the same Godot 4.8 reference. At the old settings the drive test returned 4.824 kn after 25 s and finished the route in 528 s. The 10 m wave comparison at 2 m/s gave 3.22° RMS pitch head-on and 4.99° RMS roll beam-on. Preserve these as comparisons, not forcing targets. Repeat the [existing waves and spray trials](../waves/README.md), recovery, low-water turn, Osea crossing, reverse thrust, 1× versus 24×, battery accounting and the hat errand.
5. Require static mass closure within 0.1%, vertical alignment within 1 mm, mirror symmetry, correct load transfer signs, no clipping and stable free decay before adopting A1. Those are software checks. Obtain independent displacement, loaded freeboard, speed/power and motion observations before describing the result as calibrated.

Keep the simulation inputs separate from story missions. A game can give the previous owner an experimental motor by changing its power limits, efficiency, mass and dimensions. The ordinary boat remains reproducible.
