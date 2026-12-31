# Guide to Aquarius • keeper's notes

This is the technical binder in the forward electronics bay. The green Companion remains the natural history and boating book. The owner's marginalia belong to the fiction. Treat the A1 conversion, ratings and observations as one person's proposed installation and the results of a computer model. The light and heavy cases are the ends of the current test set. Neither establishes a real load limit.

## Changing a sheet

[The register](../../game/binder/sheets.gd) pairs permanent sheet keys into spreads. The battery entry already changes from E–01/A to E–01/B when the second pack is installed. Add a replacement under a new key and choose it in the register. Preserve the old key for older builds. [The drawings](../../game/binder/plates.gd) share the tank offsets with the hull. The section uses the skipper's actual reading position on A1. The alteration slip and trials assume the helm position. On the original launch the section and inventory show the A1 proposal and the log and fitted performance sheet still refer to the original.

Change the [specification](aquarius.json), equipment mesh and drive inputs together. See [installation assumptions](power.md) and [the evidence register](sources.md). Check constants and prose on the component cards whenever a component changes. Per-pack current figures are equipment references. The drive uses an energy budget and a motor power ceiling. The 20% reserve is an arithmetic allowance on the endurance sheet. It does not cut propulsion at 20%.

## Test cards

[The recorder](trials.gd) uses a fresh instance of the playable drive for each pass at 60 Hz. The [record file](../../game/binder/records.json) travels with the game so the reader never runs a simulation in the background. The [report pages](../../game/binder/reports.gd) plot the samples directly. The trial chart is a local survey grid centred on the starting point in a uniform 5 m basin. No Essex channel is implied. Every boat starts with a full bank. No wind, current, sun or waves enter the horizontal trials.

- **TR–01/02** starts north at 2 m/s with the wheel centred. Set 72% ahead and command full starboard helm. Record east and north in centimetres every 30 ticks and interpolate the final point. Interpolate cumulative heading crossings separately for advance, tactical diameter and elapsed time. The markers are five seconds apart. The track follows the model origin. Hull clearance needs more space. C changes the comparison without changing the live boat.
- **TR–03** starts at the same speed and instantly selects zero or −55% input until speed first falls to 0.2 m/s. There is no simulated reaction delay. These numbers differ from the Fleet approach in [the handling trial](handling.md), which ends at mooring eligibility.
- **TR–04** runs six straight 60 s passes from rest per configuration. Multiply the final speed in knots by the hours available from 80% of nominal energy at the final net draw. This extrapolation excludes starting losses and changing conditions. A second pack doubles duration at equal input. Distance can fall short of doubling as the extra mass increases resistance.
- **WT–03/04** uses the tank solutions, including the 80 kg camera bags. Only the equipment change table lists replacement masses rather than increments. In the model shifting the bags wins 24 mm at the skeg and scarcely moves the turning track.
- **TR–05/06** repeats the [regular wave test](../../game/tests/hull_test.gd) with each build. A 2 m/s tow in 5 m depth encounters a 10 m sinusoidal wave with 0.18 m amplitude head-on and on the beam. Discard 5 s, then accumulate squared angles over 40 s. Remove the equilibrium and speed trim. A smaller RMS roll in this one wave says little about stability. The equal central loads give identical horizontal tracks because height alone does not change yaw inertia or calm-water resistance in this model.

The engineering audit also aligned the A1 rudder mesh with the helm's 32° display at lock. The steering input remains normalised. There was no change to the force calculation.

## Reproduce

Run these from the repository root with Godot 4.8. The first command rewrites the records. The second compares a fresh run with the checked-in file. For changed offsets or mass data, first follow the [tank export steps](handling.md).

```sh
godot --headless --path game --script ../lab/aquarius/trials.gd
godot --headless --path game --script ../lab/aquarius/trials.gd -- --check
godot --headless --path game --script tests/binder_test.gd
```

Exact rounded records are a regression check on the same engine build. Investigate changes before moving the reference values in the tests. The binder test visits every spread for all eleven configurations and checks door access, reading while time passes, switching groups, layout limits and returning to the helm.
