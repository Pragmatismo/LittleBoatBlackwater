# Aquarius A1 • handling trial

At the Hythe, keep the boat tied up and press **F3**. Pick **A1 / Solo** with the arrows and confirm with **Enter**. Press **I** for instruments. The two rows at the bottom give the still-water solution for your present position. Compare that with the pitch and heel above them as a wave passes. A positive trim puts the stern down. A positive heel puts starboard down.

Try this sequence before casting off.

1. Walk forward over the roof. The skeg comes up as the bow settles. Return to the helm with **Q**.
2. Load four birdwatchers and their bags. Leave the bags under the bench, then put them forward. Watch the trim change while total mass stays the same.
3. Send the party to starboard. Let the boat settle. Repeat in a beam sea. A loaded boat can have a shallower skeg than before while the lower gunwale is much closer to the water.
4. Compare the two central 500 kg cases. The difference in draught is barely visible. Try watching the horizon instead.
5. Head for open water with the original launch. Change to A1 while underway and try stopping with the same reverse setting. Allow room for the extra way she carries.

The selector pauses the simulation. Escape cancels. Switching preserves boat position, velocity, control inputs, mission, clock and battery percentage. Loading onto the bed stops the boat. The additional battery arrives at the same state of charge as the first. Selecting it gives 10.24 kWh nominal capacity with the same 3 kW input ceiling. The 500 kg trials are separate ballast or structural experiments. Guests and bags are simulated masses. No passenger models, cargo collisions or inventory changes are implied.

## What was measured

Godot 4.8, headless, 60 Hz. The reference run uses the original launch. Both use the same trial inputs. Distances are measured in game metres. These are software comparisons on fictional boats.

| Trial | Original | A1 solo |
|---|---:|---:|
| Running mass | 1,120 kg | 1,907.2 kg |
| Full power after 25 s, through water | 4.824 kn | 4.595 kn |
| Battery draw over those 25 s, including solar | 20.45 Wh | 20.45 Wh |
| Fleet round trip at 72%, arrival at last mark | 528 s | 562 s |
| Minimum clearance on that course | 0.229 m | 0.193 m |
| From last mark to mooring criteria at −55% | 2.25 s | 3.67 s |
| Head-on pitch, RMS | 3.22° | 2.26° |
| Beam-on roll, RMS | 4.99° | 4.29° |

The tow uses a single 10 m wave of amplitude 0.18 m in 5 m depth at 2 m/s. Discard 5 s and measure 40 s relative to static trim and the speed correction. The Fleet test originally stopped checking the reverse approach after 3 s. A1 exceeded that allowance. Its test now allows up to 6 s while retaining the same speed and distance criteria for mooring. This is an approach time, not a stopping-distance measurement.

The upper Blackwater course round Osea at 40% covered 15.26 km with 1.88 m minimum clearance and 1,392 Wh remaining. That result depends on the trial start, time of passage, current and weather. It is no indication of real causeway depth. The wave tests include Force 9 off Osea, 1× versus 24× and free decay. Spray trials check both quartering directions, a head sea, following sea, drying and a fair-weather control. The cabin and hats tests exercise the first-person interactions. Lighting, clipping, readability of the panel and comfort still need a visual playtest.

## Where the numbers come from

- [The tank](tank.py) cuts the triangles of [the A1 specification](aquarius.json) at equilibrium. [The exporter](export.py) uses those same offsets for the game mesh. The tank solves 80 skipper positions per load. The runtime interpolates height, pitch, roll and the local restoring slope between nodes. The helm and the foredeck reference have exact grid nodes. The skipper is one 85 kg component, moved from the helm, never added twice. Standing, crouching and seated centres are estimates inferred from the eye position. External driving and the deck plan place the skipper at the helm.
- For the helm condition of each load, integrate each strip's horizontal projected area, forward moment and transverse second moment. Include the end plates. Check the projected depth integral against the tank volume. Two wave samples per strip share the heeled section's area. Integrate the area curve at 0.1 m intervals on either side of equilibrium. The individual strip tables stay fixed as the skipper walks. Only the equilibrium, gravity centre, restoring slope, inertia, exposure and bed probes update with the skipper. The hull moves towards the new equilibrium with damping.
- Estimated component boxes give principal-axis approximations and parallel-axis contributions. Pitch, roll and yaw use the resulting moments. Added water multipliers of 3.35, 3.4 and 2.55 for heave, pitch and roll and the damping ratios remain trial assumptions. So do the speed trim, wind pressure centre, rudder response, spray lift and wind shelter. Exposed and immersed side profiles scale the wind and lateral forces. Resistance varies with mass to the two-thirds power relative to solo. A1 uses a provisional 45% input-to-effective-power fraction at speed and the same 940 N thrust cap. Solar collection still uses the shared horizontal approximation.
- Ten keel points, twenty chines, the propeller bottom, rudder and skeg use signed bed heights and the static pose at the current heading. The heading and position are both checked before accepting a step. A rejected turn preserves the old footprint. First contact cuts way. Falling water can leave the boat grounded until the tide or load changes. Wave-by-wave bottom strikes, mud penetration, bed-supported trim, flooding and capsize remain outside this small-motion model. The bed grid can be much coarser than a hull.
- The 600 mm footwell keeps the existing eye line. Sampled gaps to the skin include 57 mm at the sole, 140 mm at the raised electronics shelf and 76 mm at the sofa base. These are selected envelopes before laminate and structure. The visual drive, rudder, panel frames and battery cradles are installation sketches. See [power assumptions](power.md).

## Reproduce from the repository root

```sh
python3 lab/aquarius/checks.py
python3 lab/aquarius/export.py
godot --headless --path game --script tests/a1_test.gd
for test in drive hull spray aboard hat_run almanac
do
    godot --headless --path game --script tests/${test}_test.gd
    godot --headless --path game --script tests/${test}_test.gd -- --a1
done
godot --headless --path game --script tests/upper_test.gd -- --a1 --circuit
```

Commit regenerated [samples](../../game/a1_data.gd) alongside any specification changes. The game needs no Python at runtime. Recheck the load definitions, component extents, installed geometry and electrical assumptions together if equipment changes.
