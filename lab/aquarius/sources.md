# Evidence register • Aquarius A1

Reviewed for the 31 December 2026 game study. Follow the links for the original context. This folder contains original calculations, a schematic and selected specification values. It does not redistribute manuals, broker photography or plans.

## Hulls

| Record | Use and cautions |
|---|---|
| [Boatshed Portsmouth 135536](https://portsmouth.boatshed.com/fairline_sprint_21-boat-135536.html) | 1989 Sprint 21, GRP, V6, dimensions, 2,133 kg and 144 L fuel tank. Individual listing, no weighbridge record |
| [Boats.co.uk ES2146](https://www.boats.co.uk/boats-for-sale/1079/edit.pdf) | Another 1989 Sprint, Essex Marina, 3,000 kg. Keep the conflict visible. The 867 kg difference cannot be explained confidently from these listings |
| [Brighton Boat Sales, 218 Envoy](https://www.brightonboatsales.co.uk/boats-for-sale/sealine-218-envoy/) | 1989 example listed at 23 ft 6 in by 8 ft 1 in, Ford diesel, 1,650 kg. Model name retained as advertised |
| [Boatshed Dartmouth 167221](https://dartmouth.boatshed.com/sealine_240_senator-boat-167221.html) | 1994 Senator, petrol 4.3, 2,100 kg. The listed draught range is too ambiguous for validating our keel |
| [Nausto motor catalogue, Volvo Penta AQ205](https://nausto.no/motorkatalog/volvo-penta-aq205) | Secondary Norwegian reference for a 353 kg allowance. Confirm with a period engine and drive sheet before modelling a historical installation |

## Construction and stability

- [MIT 13.012, Hydrodynamics for Ocean Engineers, Reading 3](https://web.mit.edu/13.012/www/handouts/2003/Reading3.pdf) gives the hydrostatic equilibrium, buoyancy centroid and metacentre framework. The triangle solver and test box are our implementations.
- [Maritime and Coastguard Agency, stability booklet](https://assets.publishing.service.gov.uk/media/6697d3ba0808eaf43b50d15f/197-070_MCA_Stability_PV.pdf) discusses vertical weight shifts and the limits of extrapolating from small heel. No regulatory assessment is attempted here.
- [FAO, fibreglass construction](https://www.fao.org/4/T0530E/T0530E13.htm) and [FRP boat construction example](https://www.fao.org/4/i1108e/i1108e03.pdf) illustrate why laminate schedules, reinforcement and resin content matter. Different craft. Neither gives the Aquarius shell mass or a design specification for a sports cruiser.

## Drive and electrics

- [ePropulsion Pod Drive Evo manual, §1.3](https://www.epropulsion.com/wp-content/uploads/2021/11/Pod-Drive-evo-User-Manual-ENDE-V2_compressed.pdf#page=12) and [manufacturer range](https://www.epropulsion.com/products/pod-drives/pod-drive-evo). Use the 3.0 Evo column from this manual for propeller, rpm, power and maximum overall efficiency. Real hardware revisions may differ.
- [Spirit R30, ePropulsion boat database](https://www.epropulsion.com/boat-database/80). UK test dated 4 May 2023. Two people, little wind, no stated tidal assistance. Separate hull and equipment, not a calibration trial.
- [E100 EB-0100-00](https://www.epropulsion.com/parts-database/e100-battery) and [E100 manual v1.0, §1.3](https://www.epropulsion.com/epsync/products/user_manual_e100_battery_202511_version_10.pdf#page=9). The manual's capacity row appears as 5.12 Wh in extracted text. The manufacturer's product page and 51.2 V × 100 Ah independently support 5,120 Wh. The product page includes the trim and mounting bracket in the weight.
- [E60 and E163 manual v1.3, §1.3](https://www.epropulsion.com/wp-content/uploads/2024/10/User-Manual_E-Series-Battery_E60-E163.pdf#page=8) for alternative pack figures. [E60 revision note](https://www.epropulsion.com/parts-database/e60-battery) illustrates why future upgrade IDs should include generation.
- [EC-0025-00 charger](https://www.epropulsion.com/parts-database/EC-0025-00--e-battery-charger-25a) lists E100 compatibility and a 263 × 240 × 75 mm enclosure. [EB-C002-00 solar controller](https://www.epropulsion.com/parts-database/EB-C002-00--e-battery-mppt-solar-charger-controller-1.6kw) gives a 233 × 262 × 100 mm envelope. The latter is a packing reference pending compatibility checks.
- [Victron BlueSolar monocrystalline data sheet](https://www.victronenergy.com/upload/documents/Datasheet-BlueSolar-Monocrystalline-Panels-EN.pdf) rows SPM040901200 and SPM040201200. Use module dimensions, net weights, standard test conditions and electrical ratings. [Solbian SP series](https://solbian.eu/products/solar-panels/sp-series/) is a possible flexible alternative. Cell efficiency is different from efficiency over the full panel footprint.

## Local references and reproduction

The study uses the [47d23a7 project](https://github.com/Pragmatismo/LittleBoatBlackwater/tree/47d23a7548d3fbdc0d8b7d01bae663b15885141a) as a frozen comparison. The JSON duplicates its ten station offsets so the experiment can survive a later mesh change. Check [hull lines](../../game/hull_lines.gd), [wave response](../../game/hull_motion.gd), [drive](../../game/drive.gd), [launch](../../game/view/launch.gd), [joinery](../../game/view/joinery.gd) and [fitout](../../game/view/fitout.gd) before porting numbers. The baseline was exercised using Godot 4.8 from the repository root.

```sh
godot --headless --path game --script tests/drive_test.gd
godot --headless --path game --script tests/hull_test.gd
godot --headless --path game --script tests/spray_test.gd
```

All hull and mass choices specific to A1, centres, rigging allowances, useable energy policy, damping comparisons and projected performance belong to the design study. None belongs in the natural history or boating text of the Companion as an observed fact.
