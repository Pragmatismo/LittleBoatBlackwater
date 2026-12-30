# Reading the wind on the Blackwater

At the Hythe, look along the jetty from the helm. The striped sock is at the forward end and the cup anemometer is aft. Look up at the barge mastheads, then find the orange ribbon on the port bow. **I** at the wheel brings up the instruments. **I** in the Companion opens the illustrated wind spread.

## Three short trials

1. **Make your own breeze.** In F2 set zero knots and apply. The cups coast to a stop. Cast off and drive ahead. The sock still hangs down, but the ribbon blows aft. With a tidal stream running, even a boat drifting with its motor off can feel air passing over the deck.
2. **Cross the wind.** Set 045° true and 12 kn, then select steady conditions. A free boat feels a push towards 225° true. At the wheel compare the bow, the track over ground and the leeway. Try the reciprocal course. At the same throttle, the angle and strength of the apparent wind can be quite different.
3. **Find a lee.** Switch back to gusts and bank shelter. Compare the wind on either side of a high bank to the open reach. Wait half an hour alongside to compare the same place on another tide. A low bank offers little shelter as the water rises.

## Where the numbers come from

[Met Office wind observations](https://weather.metoffice.gov.uk/guides/observations/how-we-measure-wind) describe bearings and the cup anemometer. [NASA Glenn’s drag equation](https://www1.grc.nasa.gov/beginners-guide-to-aeronautics/drag-equation/) gives the speed-squared relationship. The following sizes, coefficients, gusts and responses are choices for Aquarius. They have no calibration against a particular boat or weather station.

- [Wind](../../game/wind.gd) uses air velocity relative to land, in m/s along grid east and south. A wind from 045° true travels southwest. We apply the sky model’s local grid convergence. The sailing panel uses true bearings throughout. Existing helm and chart bearings remain grid based. A knot is 1852 metres per hour.
- The [atmosphere](../weather/README.md) supplies wind by default. The F2 manual speed is a nominal open-water breeze at deck level, initially 6 kn from 045° with moving gusts. In that mode speed and direction vary with projected distance, crosswind position and UTC. Neighbouring flags respond to the same passing gust. The terrain estimate samples three fans at 14, 38 and 85 m upwind of an upper Blackwater position. Maximum attenuation is 48%. The smaller trial scenes have gusts without bank shelter. Steady mode disables both effects. The model has no measured weather input, vertical profile, individual building wakes or forecast fronts.
- [Drive](../../game/drive.gd) subtracts the velocity over ground from the air vector to get apparent wind. For each hull axis the force is half air density times effective area times apparent speed times the signed component along the axis. We use 1.225 kg/m³, with 2.45 m² effective area end-on and 8.2 m² broadside. An assumed pressure centre 42 cm forward of the centre of lateral resistance gives a turning moment. Rectangular yaw inertia and speed-dependent damping approximate the response. The existing underwater forces still depend on velocity relative to the stream. Grounded or tied boats stay fixed.
- Leeway is the signed angle from the bow to the velocity through the water. Turning and inertia can contribute to the displayed angle. We suppress the reading below 0.2 m/s ahead, when tied up or aground. Course over ground includes tidal set and is hidden below 0.05 m/s.
- [Flags, windsocks and cups](../../game/view/wind_signals.gd) use each station’s air vector. The telltale and [filtered wind sound](../../game/view/wind_sound.gd) use apparent wind at the boat. The open mouth, tail lift, flutter and rotor lag are qualitative. Nearby vegetation uses the boat’s sample of local air across the visible grass patch. The hat errand adds 2.2% of air velocity relative to the stream to its bounded drift. Surface roughness, wave generation, heave and roll remain separate work.

## Regression checks

From the repository root run the following.

```sh
godot --headless --path game --script tests/wind_test.gd
godot --headless --path game --script tests/upper_test.gd
godot --headless --path game --script tests/hat_run_test.gd
```

The first test isolates the forces in a flat basin before loading the actual scene. With still water and a steady 5 m/s north-easterly, an unpowered boat initially pointing grid east moves about 6.2 m west and 2.9 m south in 30 s, turning roughly 13° clockwise. In the cross-current check the track shifts by more than ten degrees while leeway remains below one degree. Those are model checks only. The scene starts at the Hythe at 10:15 BST on 14 June 2026. It checks options, clock preservation, the jetty and barge mounts, the sightline from the wheel, pause and the live book.
