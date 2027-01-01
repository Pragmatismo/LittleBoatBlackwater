# A quiet three kilowatts

[Study](README.md) · [Equipment evidence](sources.md#drive-and-electrics) · [Run these comparisons](compare.py)

A1 keeps the little boat's electrical limits recognisable. A catalogue component gives us a scale, mass and operating envelope. The estimates below test a game concept. They do not specify a real electrical installation or guarantee that particular generations of hardware work together.

## Retain the 5.12 kWh pack

A 51.2 V, 100 Ah lithium iron phosphate module already matches the playable capacity exactly. The manufacturer's E100 reference measures 630 × 320 × 240 mm and weighs 48.5 kg including its bracket and trim. That's about 106 Wh/kg and 106 Wh/L on its rectangular outside envelope. Allow separately for restraints, service access, wiring, isolation and protection. Our central cockpit location leaves the bench free for the boathook.

| Pack reference | Nominal Wh | Mass | Outside dimensions in mm | Continuous discharge |
|---|---:|---:|---|---:|
| E60 | 3,072 | 33 kg | 512 × 290 × 300 | 70 A |
| E100 | 5,120 | 48.5 kg | 630 × 320 × 240 | 150 A |
| E163 | 8,345 | 76 kg | 470 × 295 × 495 | 150 A |
| Two E100s as a 48 V class bank | 10,240 | 97 kg | two independent envelopes | cap at the rated drive and distribution limits |

A1 uses one E100. A second module is a particularly good early upgrade. It adds about **9 mm** at the drive in the static placement test. It doubles stored energy at equal charge fraction. It cannot make a 3 kW motor accept 6 kW. Conversely the smaller pack needs a power limit near empty. At 3,028 W the ideal DC demand is 59.1 A at nominal voltage and 72.8 A at 41.6 V, before further losses. That last figure exceeds the E60's continuous limit. Use the lowest applicable battery, controller and motor limit at each step. Treat different pack types and revisions as separate alternatives.

At this energy density ten extra E100s alone would weigh 485 kg, add 51.2 kWh and occupy 484 L before installation. The 500 kg tank case makes sense as a balance experiment. There is no ten-pack compartment in this design.

**Capacity conventions.** The E100 published endpoints are 41.6 and 57.6 V. The reference lists 100 A maximum continuous charge and 150 A discharge. Its listed temperature windows are 0–55°C charging and −10–60°C discharging. Use battery temperature, state of charge and an explicit power limit later. We lack measured voltage sag, thermal response, ageing and taper curves. Keep nominal energy distinct from accessible energy and a skipper's planning reserve. Our 20% reserve is a comparison choice, never an enforced cutoff in the current game.

## Drive geometry and thrust

Use the 3 kW **input** Pod Drive 3.0 Evo as the size reference. The selected manual lists a 48 V class motor, 15.3 kg, rated 2,300 rpm and a two-bladed 10.2 × 6.7 inch propeller. Its quoted maximum overall efficiency is 51%. Keep a separate effective-power curve for the boat. The present drive law allows 54% at speed. Try 45% as a conservative experiment, then measure the sensitivity. A constant fraction cannot reproduce the complete propeller curve.

At rated rpm the 0.170 m pitch corresponds to about 6.52 m/s or 12.7 kn of geometric advance in a solid. It says little about actual speed through water. The propeller sees the wake of the hull and operates with slip and varying rpm. We need a map of thrust against advance speed and shaft rate, plus astern data and actual bollard pull. Keep the existing 940 N cap labelled provisional. A fixed pod also needs steering authority from a rudder in the flow. Revisit low-speed steering, prop wash over the rudder and response in reverse.

The tank assumes an axial shaft, hub at y = −0.755 m and skeg tip at −0.930 m, both at z = 2.62 m. The blade radius is 129.5 mm. Local keel height at that z is approximately −0.501 m. Static separation between the keel centreline and upper blade tip is about 124 mm. Solo blade cover is about 440 mm in still water. Check the complete swept volume, mounting pad, rudder and actual appendage dimensions before trusting that fit. These coordinates are **our assumed installation**, not a manufacturer drawing. Head seas, heel and stern lift can change immersion quickly.

The [Spirit R30 test](sources.md#drive-and-electrics) is a useful counterpoint. The manufacturer records 5.34 kn at 1.5 kW and 6 kn at the top end on a very different sailing hull in light wind. It establishes an order of magnitude only. Its propeller data differ from the Evo manual. Never transplant that speed curve into Aquarius.

## Solar collection and the missing 39 mm

The original [drawing](../../game/view/launch.gd) has two roof strips at 629 × 2,023 mm, two bow pads at 354 × 840 mm and one stern strip at 1,720 × 180 mm. That is 3.45 m² gross including surrounds. The A1 drawing now uses the following module envelopes. The fit questions describe the change from the original.

| Site | Reference | Peak and weight | Fit question |
|---|---|---|---|
| Roof | Four Victron BlueSolar 90 W, each 780 × 668 × 30 mm | 360 Wp, 24.4 kg | Two end to end need 1,560 mm before gaps. Each lane needs 39 mm more width |
| Bow | Two 20 W modules, each 440 × 350 × 25 mm | 40 Wp, 3.8 kg | Only 4 mm total width to spare per pad, too little to assume a mounting fit |
| Stern | Existing narrow strip | no credited energy | Leave as trim or design a bespoke laminate later |

The 2.012 m wide coachroof with a 0.49 m centre tread leaves 0.761 m nominally on each side. Test widening and repositioning the frames clear of rails, rounded corners and roof access. The bow cells may require a custom shape or larger pads. A **360 Wp roof-only** variant is the fallback if the bow fails the fit test. A flexible laminate is another option after checking its true module efficiency and mass. Merely shrinking the texture does not preserve wattage.

The selected datasheet's module areas imply about 17.3% and 13.0% efficiency at 1,000 W/m². Four roof modules give a nominal 78.4 V at peak power and 96.24 V open circuit if treated as one series string in the model. The two small bow panels have quite different current, orientation and voltage. Budget them as a separate service contribution with suitable conversion, capped at concurrent service demand unless there is a verified route back to the bank. For the table below we idealise both into one energy budget. The EB-C002-00 controller is a 6 kg size allowance. Input range, cold open-circuit voltage, shade behaviour, E100 communication and separate bow conversion still need verification. A panel count is insufficient to declare a working charging system.

## Sunlight aboard

The [moving sky](../weather/README.md#sunlight-across-the-reach) supplies the local Sun vector and an estimated direct beam normal to it. We use a clear beam of 1,353 × 0.7^(m^0.678) W/m², with m = 1 / √(sin² altitude + 0.0008). Clear diffuse light starts at 112 × (sin altitude)^0.65 W/m². Cloud redirects part of the intercepted beam into diffuse light, with less returned in heavy rain or fog. These are game approximations. There is no output with the Sun below the geometric horizon.

[Each module](../../game/solar.gd) uses the same dimensions, position and rake as its drawn counterpart. In the rotating hull frame we take the positive cosine of incidence, an isotropic sky contribution and a small reflected component with assumed albedo 0.08. A 4 × 6 grid per module estimates the direct shadow of the coachroof, the skipper and the telltale staff. We omit shore obstructions, cell strings, bypass diodes, salt deposits and temperature lag.

The [Faiman approximation](https://pvlib-python.readthedocs.io/en/stable/reference/generated/pvlib.temperature.faiman.html) adds incident W/m² divided by (25 + 6.84 × apparent wind in m/s) to air temperature. We use this as a cell temperature proxy. The [DC calculation](https://pvlib-python.readthedocs.io/en/stable/reference/generated/pvlib.pvsystem.pvwatts_dc.html) scales rated watts by incident irradiance relative to 1,000 W/m² and applies [−0.45% per degree above 25 °C](https://www.victronenergy.com/upload/documents/Datasheet-BlueSolar-Monocrystalline-Panels-EN.pdf). Mounting and wind exposure are uncertain. See also [tilted light components](https://pvlib-python.readthedocs.io/en/stable/reference/generated/pvlib.irradiance.get_total_irradiance.html).

Allow 96% and 95% for wiring and conversion. Roof output is limited to 360 W. The 40 Wp service pair can offset up to 28 W of house load. The original keeps the same electrical limits with two nominal 180 Wp roof strips. The stern has no electrical credit. Solar takes priority over shore supply. Of any surplus, 93% can enter the battery up to its capacity. A full battery still allows the solar panels to meet current loads. Bank change includes all supplies and loads. The 82% factor in the range experiment below belongs only to that fixed comparison.

### Repeating the passage checks

Run `godot --headless --path game --script tests/solar_test.gd`. These synthetic days use the Hythe, seed 0308, a 06:00 UTC weather start, level A1 facing grid north, 5 m/s cooling wind and five-minute midpoint readings. The table shows power available after the two controller limits, before battery limits. These values have not been calibrated against a local instrument.

| Simulated day | Available energy | Highest sample |
|---|---:|---:|
| 14 June 2026 · clear | 2,954 Wh | 309 W |
| 14 June 2026 · warm front | 1,417 Wh | 283 W |
| 11 December 2026 · clear | 303 Wh | 63 W |

The same test compares a half-hour wait under a cold front with 1,800 one-second steps. It checks darkness on shore supply, a full bank, changes in cooling and pitch, a person on the roof, the rolling graph and casting off. To follow it aboard, see [the Companion exercise](../../game/README.md#follow-a-cloud-shadow).

## How far would she go?

The following isolates one question. If the same hull resistance curve still applied, how would choosing a slower speed affect the energy budget?

- Solve the current deep-water drag law at constant speed v in m/s. Resistance in newtons is v × (28 + 60v + 6v³). Use the lesser of the existing lever-dependent thrust cap and 0.45 × input watts / max(0.45, v).
- Use 4,096 Wh from full down to the chosen reserve. Subtract 28 W for house loads throughout. In the half-sun column add 400 × 0.82 × 0.5 = 164 W continuously.
- Distance is speed through water multiplied by hours. No current, waves, wind, manoeuvring, fouling or load-dependent drag. The half-sun column is a constant-light thought experiment, even when it runs past sunset. The current game begins at 78% charge.

| Motor input | Trial speed | Hours without Sun | Distance through water | Hours at half Sun | Hours from 78%, dark |
|---:|---:|---:|---:|---:|---:|
| 300 W | 2.21 kn | 12.49 | 27.54 nmi | 24.98 | 9.05 |
| 750 W | 2.99 kn | 5.26 | 15.76 nmi | 6.67 | 3.82 |
| 1,500 W | 3.72 kn | 2.68 | 9.96 nmi | 3.00 | 1.94 |
| 3,000 W | 4.56 kn | 1.35 | 6.16 nmi | 1.43 | 0.98 |

Now give the 300 W case a 2 kn opposing stream. Progress drops to about 0.21 kn over ground. At 750 W the boat makes almost a knot over ground. The slower setting saves energy per mile through the water and can still lose the contest to reach a place on shore. That is a good question for a future Companion page.

At the dock the retained 1,000 W supply, 28 W hotel load and 93% net charging factor put about 904 W into storage. From 20% to full that takes roughly 4 h 32 min before taper, with no solar gain. A 25 A charger provides a plausible equipment envelope. Keep the 1 kW trial budget separate from its nameplate. A game upgrade should account for the berth supply, charger and battery independently.
