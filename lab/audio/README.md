# Listening trials aboard Aquarius

Use **F4** to isolate a layer. Keep a hand on the helm while listening. The panel leaves the simulation running. The original and A1 hulls share the sound set.

## A short passage

1. Start at the Hythe on 14 June 2026. Try a steady easterly of 8 kn in F2. Look at one of the barges and turn your head. Listen for short, dark knocks, sometimes two together. Set the wind to zero and let the last knock die away. Flow past the berth can still be audible.
2. Cast off in fair weather, accelerate, then tap X. Listen for the motor winding down while the hull continues to hiss. A boat drifting exactly with the current in smooth water should sound much like one sitting still in slack water.
3. In rain, walk from the wheel to the sofa. The outside world loses its bright edge as the companionway slips behind you. The rain is now tapping on the roof just above your head. Climb outside and listen for the wind again.
4. Try the Force 9 trial, seed 0308, three hours in, south of Osea. Turn across the sea and compare the knocks at the bow with the spray hitting the glass. Watch for quiet intervals. A wet screen alone should make no sound.
5. Return to Maylandsea with **5**. Listen for the higher metallic ring by the pontoons. Leave the moorings and check the sound falls away.

## What drives the mix

| Layer | Simulation input | Interpretation |
| --- | --- | --- |
| Water | Velocity relative to the stream, significant wave height and keel clearance | Water moves even at a mooring. Wash fades out as the hull dries. |
| Bow | Water entry speed and contact at each shoulder | An armed peak detector gives one knock as the bow meets the wave. The harder of the two sides pulls the sound that way. |
| Windows | Increases in fresh spray flush on each side | Short, bright splats separate from the lower thud and sustained rain. |
| Drive | Delivered watts, signed advance through the water and distance from the stern | The rotating tone and disturbed water load up independently. The speed ratio is a voicing approximation. Aquarius has no shaft tachometer in the simulation. |
| Wind | Apparent air velocity | A directional hiss and a lower turbulent layer which builds in strong wind. |
| Rain | The same local rain factor used for streaks | One roof texture, brighter outside and more prominent inside. |
| Rigging | Local air at each floating burgee, distance and bearing | Each spar has its own timing, resonance and chance of a rebound. A shared whistle follows the centre of the audible rigging. |

These are stereo cues tuned for play. Absolute levels, spar materials and pitch curves are illustrative. Hythe uses the barge masts. Six pier locations in the Maylandsea area stand in for rigging until the individual boats are placed. Replace those points with actual mast emitters as the marina is built. The signals on land and Aquarius' own telltale are excluded.

## Implementation and provenance

The mix lives in [soundscape.gd](../../game/audio/soundscape.gd). The listener sits at eye position aboard. Exterior views turn the stereo image with the camera while keeping listening distance relative to Aquarius. The cabin filters the outside bus. Motor vibration, pane hits, hull knocks and roof rain have separate paths. A limiter protects the combined output. All buses are private to this instance.

The simulation hands off peak entry and fresh spray every physics substep. Playback, the time between taps and fades use real seconds, including at 24×. Eight continuous players can sleep when silent. Up to four rigging and four hull or window tails can overlap. Changing date, waiting, refitting or switching location clears the contacts. Pause holds the decoders. The rigging and hull have independent random generators, isolated from the weather and mission seeds.

The lapping water, running water and roof rain are generated effects made for this game with OpenAI Sound. They are not field recordings. The final loops include filtering, level balancing and an equal-power splice. [prepare.py](prepare.py) synthesises the other nine clips and optionally processes replacement stereo WAVs. The original filtered wind noise is generated in Godot. The checked-in .vorbis files are Ogg Vorbis streams loaded directly from bytes, included in the Linux export filter. Playing requires no network, external audio service or Python.

Run `godot --headless --audio-driver Dummy --path game --script tests/sound_test.gd`. This samples the live private mix after the limiter. It checks actual output, pause silence, playback levels, rigging, cockpit and cabin transitions, fast time, cleanup and routing. Exact measured peaks depend on the mixer block and loop phase. Listening on speakers and headphones remains important.

## Next weather pass

Drive thunder from individual lightning events. Give each event a channel in world coordinates and a strike time shared with the light. Schedule its near and far portions by acoustic travel time, with different attack and high-frequency loss. Clear outstanding events on time jumps. Define how the delay should behave at accelerated time before integrating. Wind strength alone should never trigger a thunderclap.
