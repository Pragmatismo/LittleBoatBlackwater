"""Build both editions offline. Run with --check to detect stale outputs."""
import argparse
import csv
import json
from statistics import median
from pathlib import Path

ROOT = Path(__file__).resolve().parent
GAME = ROOT.parent / 'game/book'


def read(path):
    return json.loads((ROOT / path).read_text(encoding='utf8'))


def encode(obj):
    return json.dumps(obj, ensure_ascii=False, indent=2) + '\n'


def build():
    chapters = read('player/chapters.json')
    sources = read('data/sources.json')
    local = read('data/local.json')
    verbs = read('data/actions.json')
    profiles, pages, cast = {}, [], {}
    live = read('data/in_game.json')
    survey = read('data/seasons.json')
    assert survey['counts'].keys() == survey['sources'].keys()
    for year in survey['counts'].values():
        assert year.keys() <= live.keys()
        for values in year.values():
            assert len(values) == 12 and all(n is None or type(n) is int and n >= 0 for n in values)
    assert live.keys() <= sources.keys()
    tides = {}
    for rule, entry in read('data/tides.json').items():
        for bird in entry['species']:
            assert bird not in tides, bird
            tides[bird] = rule
    hook = chapters['hook']
    notes = ['# ' + chapters['title'], 'Research edition · see [editorial notes](../README.md)',
             chapters['intro'], '## Equipment · ' + hook['name'], hook['passage'], hook['detail'],
             '**In game · Yes, regional trial**', hook['box'],
             '[London Museum, iron boat hook](https://www.londonmuseum.org.uk/collections/v/object-36007/boat-hook/) '
             'supports the date, material and rivet hole. Shaft attachment is an interpretation. '
             'Illustration after game/view/salvage.gd. Check controls against game/trial.gd and game/hat_run.gd.',
             '## Birds · reading the calendar', chapters['watch'], chapters['season'],
             'Bill study · ' + ' · '.join(key + ' — ' + label for key, label in chapters['bills']),
             'January to December. ' + ' · '.join(f'{i} {s}' for i,s in enumerate(chapters['legend'])),
             chapters['photo_note'], chapters['changes'], '## Local evidence']
    notes.extend([survey['scope'], ' · '.join(f"[Report {year}]({url})" for year,url in survey['sources'].items()),
                  "Use the median of the available counts in each month. Missing months rely on the calendar alone.",
                  "The monthly encounter bands, territory densities, flock sizes, colour change windows "
                  "and behaviour timings are simulation choices. See [population model](../../game/birds/README.md)."])
    for key, s in local.items():
        notes.append(f"[{key}]({s['url']}) — {s['context']}")
    with (ROOT / 'player/fields.psv').open(encoding='utf8') as file:
        for row in csv.DictReader(file, delimiter='|'):
            key = row['id']
            assert key not in profiles and (GAME / 'plates' / (key + '.webp')).is_file(), key
            months = row['months']
            assert len(months) == 12 and set(months) <= set('0123'), key
            src = sources[key]
            photo = src['photo']
            assert photo['terms'].startswith('https://creativecommons.org/licenses/')
            main, _, extra = row.pop('actions').partition(';')
            social = row.pop('social')
            normal = main.split() + ['fly','rest','preen','roost']
            assert set(normal + extra.split()) <= verbs.keys()
            actions = {k: 'routine' if k in normal else 'occasional' if k in extra.split()
                       else 'off' for k in verbs}
            evidence = [n for n,v in local.items() if key in v.get('counts',{}) or key in v['mentions']]
            profiles[key] = dict(implemented=key in live, habitat=row['where'], group=social,
                                 tide_rule=tides[key],
                                 actions=actions, local_sources=evidence, game_plate=f"june/{key}.webp" if key in live else None)
            row['passage'] = row['passage'].replace('¶','\n\n')
            pages.append(dict(row, scientific=src['scientific'], photo=photo))
            if key in live:
                item = live[key]
                assert all(actions[action] != 'off' for action in item['notes']), key
                if 'vigilance' in item['design']:
                    settings = item['design']['vigilance']
                    assert {'watch','graze'} <= item['notes'].keys(), key
                    assert all(settings[k] > 0 for k in ('radius','eye','scan','notice')), key
                    assert settings['notice'] > item['design']['flush'], key
                forms = item.get('forms', {key: 'Adult'})
                dress = item.get('dress', [])
                records = {y: data[key] for y, data in survey['counts'].items() if key in data}
                counts = []
                for samples in zip(*records.values()):
                    measured = [n for n in samples if n is not None]
                    counts.append(median(measured) if measured else None)
                assert list(forms)[0] == key and '0' * 12 != months
                male = item['design'].get('male_form')
                if male:
                    assert male != key and male in forms and len(forms) == 2 and not dress
                assert ((len(forms) == 1 or male) and not dress) or (len(dress) == 12 and all(0 <= v <= 1 for v in dress))
                night = item.get('night_activity', 1)
                assert 0 <= night <= 1
                assert all(' · ' in caption for caption in forms.values()) or len(forms) == 1
                assert all(form == key or form.startswith(key + '_') for form in forms)
                for form in forms:
                    assert (GAME / 'june' / (form + '.webp')).is_file(), form
                pages[-1]['forms'] = profiles[key]['forms'] = forms
                profiles[key]['blackwater_counts'] = records
                profiles[key]['live_actions'] = list(item['notes'])
                pages[-1]['observations'] = {verbs[k].capitalize(): v for k, v in item['notes'].items()}
                cast[key] = dict(item['design'], months=months, counts=counts, forms=forms, dress=dress, night=night,
                                 name=row['name'], page=9+2*(len(pages)-1),
                                 verbs={k: verbs[k] for k in item['notes']})
            refs = [f"{n} ({local[n].get('counts',{}).get(key,'presence')})" for n in evidence]
            notes.extend([f"## {row['name']} · *{src['scientific']}*",
                          f"**In game · {'Yes' if key in live else 'No'}**  |  Names · {row['other']}  |  {row['where']}",
                          f"Calendar estimate · `{months}`  |  UK guide · {src['uk_window']}",
                          row['passage'], row['plumage'],
                          f"[Wildlife Trusts]({src['species_account']}) · {src['measurements']} · "
                          f"[Species background]({src['further_reading']})",
                          'Local evidence · ' + (', '.join(refs) or 'Habitat candidate. Local check needed.'),
                          f"Proposed AI · {social} · tide rule {tides[key]} · routine {main} · occasional {extra}. "
                          "Also fly, rest, preen and roost. Other actions off.",
                          f"[{photo['title']}]({photo['source']}) · {photo['author']} · "
                          f"[{photo['license']}]({photo['terms']}) · [Game copy](../../game/book/plates/{key}.webp)"])
            if key in live:
                for year, row_counts in records.items():
                    notes.append(f"Blackwater {year} · " + ' / '.join('–' if c is None else str(c) for c in row_counts))
                notes.extend(['**Field notes · implemented actions**',
                              f"[Behaviour source]({item['reference']}) · {item['scope']}",
                              *(f"[{caption}](../../game/book/june/{form}.webp)" for form, caption in forms.items())])
                notes.extend(f"**{verbs[k].capitalize()}** — {v}" for k,v in item['notes'].items())
    light = chapters['daylight']
    notes.append("## Boats of the Blackwater · Marconi")
    assert len(chapters['boats']) == 6
    for title, passage in chapters['boats']:
        notes.extend(["### " + title, passage])
    assert len(chapters['bilge_cruiser']) == 5
    for title, passage in chapters['bilge_cruiser']:
        notes.extend(["### " + title, passage])
    notes.append("![Twin-keel model](../../game/book/plates/c1_hull.webp)")
    notes.append("## Sailing Dinghies")
    assert len(chapters["dinghies"]) == 2
    for key, (boat, size, passage, heading, detail) in zip(("laser","dart"), chapters["dinghies"]):
        notes.extend(["### " + boat, size, passage, "**" + heading + "**", detail,
                      f"![{boat} under sail](../../game/book/plates/{key}.webp)",
                      f"![{boat} ashore](../../game/book/plates/{key}_yard.webp)"])
    assert len(chapters["tender"]) == 4
    for title, passage in chapters["tender"]:
        notes.extend(["### " + title, passage])
    for key in ("tender", "thwarts"):
        notes.append(f"![T1 {key}](../../game/book/plates/{key}.webp)")
    notes.append("[Fleet evidence, identification limits and model choices](boats.md)")
    notes.extend(["## Daylight · " + light["title"], light["heading"], light["passage"],
                  "The player chart shows each UK civil day, sunrise and sunset, civil, nautical and "
                  "astronomical twilight, night and calculated longest and shortest daylight. "
                  "The steps reflect UK clock changes. The marker follows the date or pointer.",
                  "[Calculation and limitations](../../game/almanac/README.md) · "
                  "[US Naval Observatory definitions](https://aa.usno.navy.mil/faq/RST_defs) · "
                  "[UK clock changes](https://www.gov.uk/when-do-the-clocks-change) · "
                  "[Independent June check](https://www.timeanddate.com/sun/@2643160?month=6&year=2026)"])
    notes.append("## The night watch")
    for title, passage in chapters['night']:
        notes.extend(["### " + title, passage])
    notes.extend(["Finder charts use the catalogue alongside the game sky. The table gives grid bearings and geometric elevations at the boat, including objects below the horizon. Brightness, colour and skyglow are artistic. The telescope identifies points of light and does not resolve the surfaces of planets.",
                  "[Data and limits](../../game/almanac/night/README.md) · "
                  "[Polaris](https://science.nasa.gov/solar-system/what-is-the-north-star-and-how-do-you-find-it/) · "
                  "[Finding north with the pointers](https://www.life.org.uk/app/uploads/2023/06/life-goes-online-worksheets-city-stargazing.pdf#page=2) · "
                  "[First quarter](https://science.nasa.gov/moon/observe-the-moon-night/observe-at-home/) · "
                  "[Orion](https://science.nasa.gov/asset/hubble/orion-constellation/) · "
                  "[Star colours](https://science.nasa.gov/universe/stars/types/) · "
                  "[Earthshine](https://science.nasa.gov/earth/earth-observatory/earthshine-83782/) · "
                  "[Apparent retrograde motion](https://science.nasa.gov/image-article/apod-2025-may-30-mars-in-the-loop/) · "
                  "[Lunar surface, NASA SVS](https://svs.gsfc.nasa.gov/4720/)"])
    notes.append("## Tides")
    for title, passage in chapters["tides"]:
        notes.extend(["### " + title, passage])
    notes.extend(["The Moon strip uses local noon. The band joins successive predicted highs and lows separately. Each range is the absolute change from the previous turn, even across midnight. The live spread uses the current clock, water level, position, seabed and modelled stream. We apply a regional weather contribution with separate pressure, shelf and estuary terms. Creek height corrections remain unavailable. Gauge replay replaces the game level and never supplies an Osea residual.",
                  "[Tidal cycles](https://ntslf.org/tides/about-tides/tides-faq) · "
                  "[Surges](https://ntslf.org/storm-surges/about-storm-surges) · "
                  "[Harmonic prediction](https://tidesandcurrents.noaa.gov/about_harmonic_constituents) · "
                  "[Data, credits, transfer and checks](../../lab/tide/README.md)"])
    notes.append("## Tidal streams")
    for title, passage in chapters["streams"]:
        notes.extend(["### " + title, passage])
    notes.extend(["[NOAA · Tidal currents](https://oceanservice.noaa.gov/education/tutorial_currents/02tidal1.html) · "
                  "[Cefas · Blackwater, Appendix IX](https://www.cefas.co.uk/media/q3hjujn2/final-sanitary-survey-report-blackwater-2013.pdf) · "
                  "[Local evidence and model checks](../../lab/stream/README.md)",
                  "The live plate holds the sampling position fixed across its time axis. A gap means dry ground or unavailable replay data. Bearings are grid bearings. All velocities and local turning times are game estimates."])
    notes.append("## Thunder and lightning")
    for title, passage in chapters["thunder"]:
        notes.extend(["### " + title, passage])
    notes.extend(["[NOAA · The sound of thunder](https://www.noaa.gov/jetstream/lightning/sound-of-thunder) · "
                  "[MIT · Physics of sound, slide 116](https://ocw.mit.edu/ans7870/21m/21m.380/s16/MIT21M_380S16_lec_slides.pdf#page=116)",
                  "Each point on the channel radiates sound. The plate uses the nearest point in each of four sections and one temperature for the whole path. The channel, charge threshold and storm frequency are authored game effects. The initial illustration is an example. After a flash the plot and timings belong to that event."])
    notes.append("## Reading the weather")
    for title, passage in chapters["weather"]:
        notes.extend(["### " + title, passage])
    notes.extend(["[Met Office · Fronts](https://weather.metoffice.gov.uk/learn-about/weather/atmosphere/weather-fronts) · "
                  "[Cloud layers](https://weather.metoffice.gov.uk/learn-about/weather/types-of-weather/clouds/mid-level-clouds) · "
                  "[Rain and showers](https://weather.metoffice.gov.uk/learn-about/weather/types-of-weather/rain/rain-and-showers) · "
                  "[Fog](https://weather.metoffice.gov.uk/learn-about/weather/types-of-weather/fog)",
                  "[Local climate, estimates and tests](../../lab/weather/README.md)",
                  "The right page samples a generated atmosphere at fixed positions. The wording uses the simulated pressure trend, cloud sequence, rain and visibility. No measured forecast skill or real-world arrival time is implied."])
    notes.append("## Wind and leeway")
    for title, passage in chapters["wind"]:
        notes.extend(["### " + title, passage])
    notes.extend(["[Met Office · Wind direction and cups](https://weather.metoffice.gov.uk/guides/observations/how-we-measure-wind) · "
                  "[NASA Glenn · Drag equation](https://www1.grc.nasa.gov/beginners-guide-to-aeronautics/drag-equation/) · "
                  "[Model, controls and checks](../../lab/wind/README.md)",
                  "The live plate uses true bearings. The local wind is relative to land and the apparent wind subtracts velocity over ground. Leeway compares the bow with motion through water while making headway. The wind, bank shelter and drag coefficients are game estimates. The striped socks are qualitative cues."])
    notes.extend(["## Sea & Sky · field trials",
        "The tide log gives approximate geocentric lunar distance rounded to 1,000 km. The height and timing come from the harmonics, with no second correction for lunar distance.",
        "Today’s Almanac compares astronomy with the combined curve at one instant. The weather terms are model outputs. The time of peak excess can differ from the time of highest water. Replay has one measured trace. Each example below is a teaching diagram independent of the running world.",
        "[Met Office · Storm surge](https://weather.metoffice.gov.uk/learn-about/weather/types-of-weather/storms/storm-surge) · [Pressure, wind and limits](../../lab/tide/README.md)"])
    notes.extend(["## Sunlight aboard",
        "The solar spread reads the passage log. The clear reference includes direct and diffuse light on a horizontal surface. Panel power uses the moving hull, shade and cooling. The teaching plate shows equal energy before battery losses.",
        "[Panel model, assumptions and checks](../../lab/aquarius/power.md#sunlight-aboard) · [Faiman temperature](https://pvlib-python.readthedocs.io/en/stable/reference/generated/pvlib.temperature.faiman.html) · [PVWatts DC](https://pvlib-python.readthedocs.io/en/stable/reference/generated/pvlib.pvsystem.pvwatts_dc.html)"])
    trials = read("data/sea.json")
    assert list(trials) == list(chapters["sea"])
    for mark, page in chapters["sea"].items():
        model = trials[mark]["model"] + ".gd"
        test = "tests/" + trials[mark]["check"] + "_test.gd"
        for path in (model, test):
            assert (GAME.parent / path).is_file(), path
        assert page["question"] and page["plate"] and len(page["passages"]) == 2
        notes.extend(["### " + page["title"], *page["passages"], page["caption"],
            "**Try aboard** · " + page["question"],
            f'Bookmark `{mark}` · Plate `{page["plate"]}` · [Simulation](../../game/{model}) · [Regression](../../game/{test})'])
    notes.append("## How we know")
    for title, passage in chapters["methods"]:
        notes.extend(["### " + title, passage])
    notes.append("[Cartography](../../coast/upper/README.md) · [Survey and footpath map](../../coast/upper/shoreline.png) · [Energy and driving](../../game/README.md) · "
                 "[Notices](../../game/NOTICE.txt) · [Sky credits](../../game/almanac/night/NOTICES.md)")
    assert profiles.keys() == sources.keys() == tides.keys()
    for s in local.values():
        assert set(s['mentions']).union(s.get('counts',{})) <= profiles.keys()
    return {GAME / 'june.json': encode(cast),
            GAME / 'pages.json': encode(dict(chapters, birds=pages)),
            ROOT / 'research/guide.md': '\n\n'.join(notes)+'\n',
            ROOT / 'research/profiles.json': encode(profiles)}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    for path, body in build().items():
        if args.check:
            if not path.exists() or path.read_text(encoding='utf8') != body:
                raise SystemExit(f'Rebuild {path}')
        else:
            path.write_text(body, encoding='utf8')
