# A Little Companion to the Blackwater

[Boats of the Blackwater · fleet register and Marconi survey](research/boats.md) · Open **Boats of the Blackwater** on the left contents page aboard Aquarius. Choose **Bilge-keel cruiser** at the foot of the spread for three views of C1, or **Sailing Dinghies** to compare a Laser (ILCA 7) with a Dart 15 under sail and ashore.

[Botanical research and seasonal values](research/flora.md)

[Read the research edition](research/guide.md) · [Aquarius loading notes](research/loading.md) · [Behaviour profiles](research/profiles.json) · [Species and plate sources](data/sources.json) · [Local records](data/local.json)

On Aquarius, look down at the green volume on the starboard sideboard beneath the media screen. Press **E** to read. Time passes. **Q** returns to the wheel, **X** cuts power. **Home** opens the contents, **C** the bird calendar, **D** the daylight spread and **N** the night watch. Turn the page after the sky charts for the Moon and planets. Press **T** for the tide and Moon strip. Point at a date to see the rise or fall since each previous turn. Press **T** again for a live watch and once more for tidal streams. **W** opens the [weather outlook](../lab/weather/README.md). **I** shows wind and leeway. The last chapter is **How we know**. [Methods and checks](../lab/tide/README.md) accompany both editions. Click a bird or turn pages with the wheel or arrows. **E** or **Esc** keeps your place. The first edition has no named author.

The chapter tabs lead to Contents, Aboard, Landscape, Sea & Sky, Today’s Almanac and Sources. **A** gathers the watch onto one spread. In Sea & Sky use the foot of either page to jump between topics. **P** toggles a fixed illustration on the same subject. Moving to another spread or reopening the volume always restores the ordinary view. The example never takes command of the boat.

### Using a spread as a development check

1. Put the observation, the explanation and a question the player can try into [the player copy](player/chapters.json). The short bookmark stays stable even when page numbers move.
2. Connect that bookmark to a model and regression in [the field trials](data/sea.json). Keep citations and the boundary between evidence and design in [the research build](build.py). Run `python3 book/build.py`, then `python3 book/build.py --check`.
3. Read live quantities from the same query as the instrument or scene. Keep invented curves in [the illustrative plates](../game/book/lessons.gd). Register the spread with the reader and exercise it in [the page test](../game/tests/companion_test.gd).
4. Run `godot --headless --path game --script tests/companion_test.gd`. Then compare a real cue in the scene against the live spread. For the [surge trial](../lab/tide/README.md#weather-on-the-tide), compare the pile, chart depth, calendar and keel at the same time. Try replay separately.

**S** opens the solar log. Compare the light on a level surface with the watts available on the moving roof and bow. The last hour is a graph, the whole passage is a sum. **P** compares two spells of sunshine that yield equal energy. The [electrical notes](../lab/aquarius/power.md#sunlight-aboard) explain how the game accounts for shore power and a full battery.

**L** in the Companion opens the thunder spread. The plate follows the last discharge, or shows a worked example before any lightning. **W** returns to the weather outlook.

[Find the book aboard](views/cabin.webp) · [The daily calendar](views/leaf.webp) · [The shape of a year](views/daylight.png) · [Compare bills](views/bills.png) · [See the seasonal calendar](views/calendar.png)

![Three bills at low tide, shown in Godot](views/bills.png)

## One set of copy, two editions

Edit [chapters](player/chapters.json) and [field accounts](player/fields.psv). The fields file is UTF-8 with a header, a pipe between fields and ¶ for a paragraph break. Each permanent ID links a field account to evidence, a photograph, and proposed behaviour. Keep that ID when common names or taxonomy change. The title, illustrations, navigation and type are set in [the reader](../game/book/reader.gd).

Run from the repository root with Python 3.9+ and Godot 4.

```sh
python3 book/build.py
python3 book/build.py --check
godot --headless --path game --script tests/book_test.gd
```

Commit the regenerated [player pages](../game/book/pages.json), [research text](research/guide.md) and [AI records](research/profiles.json) together. The game reads the pages, local plates and [seasonal cast](../game/book/june.json). Players need neither Python nor a network connection. Check the contents, the two-page calendar, the longest passage and the credits visually after changes. The spread is laid out for the current 35 accounts. Split it before the rows get too small.

## Evidence and editorial judgement

This first selection follows a boat from the Hythe, through the Heybridge and Northey waters towards Osea and the Lawling creeks. It includes birds visible beyond the sea wall, a few less predictable visitors and birds that make useful comparisons. Each entry has at least one local reference. The area covered and the strength of evidence differ. For example, a species listed once on a winter walk at Heybridge has much thinner support than a species covered by the estuary survey.

* The Wildlife Trusts accounts give UK viewing windows and indicative dimensions. Preserve their units and ranges. They describe the species across Britain. The additional species pages are starting points for checking behaviour, plumage and names. For the knot check the name discussion and its cited dictionaries under [Red knot](https://en.wikipedia.org/wiki/Red_knot). The royal connection concerns the scientific name. The English call-name explanation remains tentative.
* Local evidence is keyed by study or visit. The overview in the guide supplies date, geography, method and limitations for each reference. A barge sighting, an estimated murmuration, a winter mean and a count on the island each answer a different question. Never add them together or treat an estuary total as the size of a single flock. Blank means unverified here. Preserve greater-than bounds.
* Calendar digits run January–December. They are editorial advice about looking for that species in suitable habitat, informed by the UK accounts, migration and local evidence. 0 unlikely, 1 occasional, 2 worth looking, 3 especially good. A 0 still allows a surprise. These ordinal judgements cannot give probabilities, numbers or a ranking across species. Local monthly WeBS series would improve them. Treat narrow shoulder months and accounts without local records as priorities for the next check.
* On review, follow each local reference and check the entire field account, including identification by sex, age, moult and season. Revisit the source image page, credit and licence. Record changed evidence in data, then correct prose, month grades and profiles deliberately. The build validates links between IDs and propagates copy. Scientific review is a human step.
* [Photographs](../game/book/plates) are identification references from different places and seasons. Each local WebP is distributed under the matching licence in the credits, including share-alike where indicated. The original file page gives the full credit history. Conversion reduced size and removed metadata. These terms apply individually to the photographs. Some contributors request notification, notably Andreas Trepte. No photographers were contacted. For print, revisit the full-resolution original and its credit requirements.

## Birds on the water

In the regional trial, centre the binoculars on a bird and read the caption. In the book, **G** finds the last species seen during this trip. A rust dot on the calendar also leads to a species with field notes. **B** switches between the photograph and an illustration rendered from the actual game model, with a description for each live action.

[Through the glass at Hythe Quay](views/tern.png) · [The egret’s field notes](views/egret.png)

![A common tern over the Hythe](views/tern.png)

[Behaviour records](data/in_game.json) link each source and its limits to the observation text. The separate `design` block contains game tuning. Depth in metres is positive underwater. Density is the chance to try a territory, company the maximum local group size, flush the disturbance radius in metres and the two speeds are in metres per simulated second. All of these, animation timing and the choices in the state machine are staging decisions. Do not use them as evidence for field accounts.

For a new species, check the local and behavioural sources, calendar and proposed action keys. Supply a study pose, model, movement and all reachable captions. Add the species record, regenerate the study plates and build both editions. The builder checks month bands, survey rows, moult curves, model studies and allowed verbs. The live subset is listed in `live_actions`. The longer profiles remain proposals. Run the tests after adding any new case, and compare the live silhouettes against the photographs. The original four studies use a graphical Godot session. The other studies use the same posed meshes with a headless orthographic renderer. The historical `june` paths now cover all seasons. [Survey counts](data/seasons.json) and the [simulation rules](../game/birds/README.md) explain how the calendar relates to sightings.

```sh
godot --path game --resolution 900x560 --script tests/bird_plates.gd
godot --headless --path game --script tests/field_plates.gd
python3 book/build.py
python3 book/build.py --check
godot --headless --path game --script tests/seasons_test.gd
godot --headless --path game --script tests/flock_test.gd
godot --headless --path game --script tests/vigilance_test.gd
godot --headless --path game --script tests/raptor_test.gd
godot --headless --path game --script tests/kingfisher_test.gd
godot --headless --path game --script tests/shorebirds_test.gd
godot --headless --path game --script tests/birds_test.gd
godot --headless --path game --script tests/book_test.gd
```

## Behaviour design and future work

See [the wildlife system](../game/birds/README.md) for population limits, movement, animation and the observation record. Knot and Starling field notes include seasonal plates and a live watch hint. Photography and passengers remain future work.

* [Actions](data/actions.json) give stable IDs and readable caption fragments. The first set of actions in each source row is routine, the set after the separator occasional. Resting, flying, preening and roosting are shared. Every other action is explicitly off for the prototype. Off says nothing about biological impossibility. A curlew can probe and preen, with plunge-diving off. A tern can plunge, with probing off. These are animation choices. Store future weights and render budgets separately from field evidence.
* [Tide rules](data/tides.json) suggest destinations. Intersect those with habitat, actual exposed ground, water depth and allowed actions. A heron needs a shallow edge to strike, a cormorant enough water to dive, a kingfisher a suitable perch to watch from. Keep freshwater separate. Allow display in season, defer to a resting flock at high water and offer birds a retreat from disturbance. Group codes describe a typical shot, from a single bird or pair to loose parties, flocks and massed flight.
* For photography record the visible subject ID, current action, simulated timestamp and local area at shutter time. An example caption is “Curlew preening, Heybridge, June”. Resolve the action from the subject that was actually visible. A distant group may only support a flock label. Use the same observable event for passenger call-outs and telescope confirmations, with credit once per requested sighting. Check feasibility against the trip’s month, tide and route.
* [Massed flight](../game/birds/README.md#two-watches-two-clocks) uses lagged sections, with separate triggers for the tide and the evening roost. Future work includes wing noise that follows the moving groups and scales with apparent density and distance.
