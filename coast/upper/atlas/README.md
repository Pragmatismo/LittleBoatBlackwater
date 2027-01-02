# Upper Blackwater development atlas

![Overview of shoreline zones and candidate stops](overview.webp)

Open **Blackwater.html** from a local checkout in a browser. Everything is embedded. GitHub shows the HTML source. This is a working list for photo reviews and playtests, with provisional pins and fictional game roles. It gives no information about real access or safe navigation.

Select a zone or its row to frame the sites. Scroll to zoom and drag to move. **Fit** returns to the cluster and **All zones** shows the playable rectangle. Smaller labels appear on closer inspection. The sidebar lists every site even where labels would overlap. **Stop notes** brings the three game berths, possible stops and ideas attached to landmarks together.

Score the stretch of coast separately from individual features. Follow the [shoreline rubric](../../../TODO.md#shoreline-detail) from 0 (mapped for review) to 4 (finished). A score of 0 can include missing scenery. Zone 08 covers reaches 08, 09 and 10 together. Keep individual reach checks in TODO. The boundaries follow gaps between feature groups, often mid-channel. Inland extensions close the polygons at the game limits.

## Updating the register

1. Choose a site to edit its name, role, score and notes. Use **＋ Pin** then click the map for a new entry. A landmark or place can also appear in stop notes.
2. **Export notes** saves the entire register. Browser storage is local and can override a freshly pulled atlas. Import the repository copy of sites.json to reset it after exporting any work you want to keep. Import replaces all local edits.
3. Review the JSON diff and merge any other changes before replacing sites.json. Each site row holds name, game X and Z in metres, type, score, optional notes and an optional shared stop flag. Preserve badge positions. Run `python3 coast/upper/atlas/build.py` with NumPy and Pillow with WebP support. Commit the register and rebuilt HTML together. Update the corresponding summary in TODO when a review changes scores.

The [game bounds and berths](../../../game/blackwater.gd), [waterfront models](../../../game/view/upper_front.gd), [terrain and structures](../README.md), and [tidal exposure grid](../habitats.md) supply the map. Pins outside explicit model positions represent review areas, including the inland direction of Goldhanger. Confirm footprints, names and approach views before placing scenery. See [credits](../../../game/NOTICE.txt).

Waterfront references include the [Queen’s Head](https://thequeensheadmaldon.co.uk/), [Fish on the Quay](https://camra.org.uk/pubs/fish-on-the-quay-maldon-142933), [Basin Road listing for the Jolly Sailor](https://www.maldon.gov.uk/download/downloads/id/10373/ndr_property_list.pdf), [Blackwater Sailing Club](https://blackwatersailingclub.org.uk/Contact-Us), [Goldhanger Sailing Club](https://www.goldhangersailingclub.org.uk/) and [Harlow Blackwater Sailing Club](https://www.harlow-blackwater-sailing-club.com/).

The [former Jolly Sailor at the Hythe](https://www.squaremeal.co.uk/restaurants/fish-on-the-quay_22069) is recorded as Fish on the Quay. Keep the separate Basin Road pub in zone 04.
