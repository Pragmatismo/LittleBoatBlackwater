# The night watch

At the Hythe open **F2**, choose **Moon over the river**, press **Enter** and face east-north-east from the roof. Look low across the river for the silver path. Follow it up to the Moon, then use the glass to look for the dark lunar plains. The sky stays anchored to the estuary as Aquarius turns.

| F2 preset | UK time | What to look for at the Hythe |
| --- | --- | --- |
| Moon over the river | 23 December 2026, 17:25 | Nearly full Moon at grid 068°, elevation 19°. Saturn near 160°, 38° up. |
| Orion rising | 15 November 2026, 22:00 | Alnilam, the middle star of the Belt, near 114°, 18° up. The Moon has set. |
| Dark skies | 9 December 2026, 01:00 | Orion in the south. Jupiter near 107°, 31° up. Try the same moment off Osea. |

Hold the right mouse button outside the cabin and use the wheel to magnify. The instrument reads grid bearing and, when looking up, elevation. Centre a point of light to identify it. Bird sightings have priority. The name is a directional aid. It cannot test every mast, tree or building between you and the sky.

Open the green book and press **N**. The finder charts use the same stars as the sky. Turn one spread for earthshine, Maldon Moon times and a live list of bearings and elevations at the boat. The figures update each game minute. A dash marks a day without that crossing.

### Shader studies

These are isolated offscreen OpenGL studies using the game's sky, point and water shading with Godot's sky parameters and noise. They use a flat open-water test surface and simplified star colours. The live scene adds shore geometry, fog, moving waves, wake and cockpit.

![A nearly full Moon on the eastern water](../../../book/views/moon-study.webp)

![Orion with Sirius lower left on a dark December night](../../../book/views/orion-study.webp)

### How the sky moves

- [Sky calculations](../sky.gd) use the simulation UTC and the upper Blackwater position. The local axes map east to +X, up to +Y and north to −Z after grid convergence. Equatorial J2000.0 directions are precessed to the date and rotated by local mean sidereal time. A fixed star mesh and seven planet quads share one draw surface. No per-star scene nodes or runtime network calls.
- [Planets](planets.gd) evaluate compact VSOP87 series for the eight planets including Earth. Subtract the observer's planet after allowing for light travel time, then correct for the observer's offset from Earth's centre. Slow orbital motion is cached for up to 60 simulated seconds. The local frame updates every second. Planet brightness, ring effects and colours are approximate. Uranus or Neptune may be too faint to spot even when listed.
- The Moon uses a truncated periodic series, variable distance and topocentric parallax. The angular radius follows the distance. A synchronous globe with a tilted pole gives approximate libration. Sun direction sets the bright limb. Phase and altitude control artistic light levels and rippled reflections. The calendar shows the phase at noon. The telescope reports the current illuminated fraction.
- Lunar rise and set use the geometric centre at a level Maldon horizon. The search brackets crossings at 15-minute intervals and bisects them in UTC within the UK civil day. Real apparent limb times can differ by several minutes. Sky directions omit atmospheric refraction. The book's conventional sunrise and sunset thresholds remain separate.
- Visibility depends on the object's magnitude, elevation, magnification, twilight, Moon glare, [moving cloud layers](../../../lab/weather/README.md#clouds-over-the-river) and a directional glow centred on Maldon. The telescope uses local transmission and a line of sight through the low clouds for labels. The lighting model omits measured sky brightness, eclipses, stellar proper motion and detailed planetary discs. The [astronomical tide](../../../lab/tide/README.md) and sky follow the same clock. The optional gauge replay covers a fortnight.

### Data and checks

- The Moon uses a reduced 1000 × 500 copy of [NASA Scientific Visualization Studio's CGI Moon Kit](https://svs.gsfc.nasa.gov/4720/), Ernie Wright, from [the 2025 colour map](https://assets.science.nasa.gov/content/dam/science/cds/svs/a000000/a004700/a004720/lroc_color_2k.jpg). LRO data by NASA, GSFC, Arizona State University and the LROC and LOLA teams. Rendered using green-channel contrast with simulated illumination.
- [D3-Celestial](https://github.com/ofrohn/d3-celestial/tree/master/data) by Olaf Frohn supplies 5,044 stars, with Hipparcos ID, right ascension and declination in degrees, magnitude, B−V colour index, name or designation, and constellation code when known. Git blob IDs for `stars.6.json` and `starnames.json` are `e427a4dfd5e59dabfa6428944064d988eaae30f4` and `4aab1cab22ef3fc519a97120cfd0cbeace60d34b`.
- [Astronomy Engine](https://github.com/cosinekitty/astronomy/tree/master/source/python/astronomy) by Don Cross supplies the reduced VSOP coefficients and reference calculations. The pinned `astronomy.py` blob is `1a48fdf620540df22fcf421d0df0c2c016999e52`. Keep the [licence notices](NOTICES.md) with the data. For regeneration, put that Python file on PYTHONPATH and run `python3 lab/export_night.py /path/to/d3-celestial/data` from the root. No Python is needed to play.
- [Reference samples](check.json) give true azimuth and geometric elevation in degrees for 51.72966415° N, 0.68886123° E at sea level, using Astronomy Engine Equator of date with aberration and Horizon Airless. Stellar checks use the same catalogue with nominal distance 100 light years. Planet checks share the source series, so they test the implementation and transforms. The Moon uses a different numerical model.
- Run `godot --headless --path game --script tests/night_test.gd`. Across eight instants in 2000–2099 including the November watch, the largest sampled angular separations were 0.027° for the Moon, 0.007° for planets and 0.008° for stars, rounded up. Within 10° of the horizon the sample maximum was below 0.014°. These are spot checks, not bounds for every date. Use only in the game.
