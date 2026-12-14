# The Price of a Wish

An original story-driven 2D apothecary game for **Fourmula**.

This package contains the **complete source of the first playable campaign**, including artwork and audio. It is a foundation to develop further, rather than a claim that the final semester submission or a commercial release is finished.

## Run it

1. Extract the complete archive.
2. Install the standard, GDScript edition of Godot 4. The package was tested in **Godot 4.7.2**, using the Compatibility renderer. No .NET SDK is required.
3. In Project Manager, choose **Import**, select `project.godot`, then **Import & Edit**.
4. Wait for asset import to finish, then press **F5**.

All required runtime assets are included. The campaign runs locally without an account, backend server, model API or paid AI service. Python is only used by optional authoring helpers; it is not needed to play or edit the game in Godot.

## The current campaign

You inherit your aunt Liora's shop and her ledger. Three people visit repeatedly: **Mira**, a singer afraid of being heard; **Elias**, a clockmaker living with grief; and **Sable**, a courier learning the limits of responsibility.

| Chapter | Visits | Dramatic purpose |
| --- | --- | --- |
| I — Small Mercies | 1–3 | Meet the customers and make the first gifts. |
| II — The Cost of Kindness | 4–6 | See consequences from earlier decisions and unlock two ingredients. |
| III — What We Choose to Keep | 7–9 | Help each person make a lasting choice and reach a campaign ending. |

Every visit has two questions, three specifically authored potion outcomes, an ordinary-conversation route, and a fallback for other valid recipes. There are **36 specifically authored visit outcomes**, plus a mismatch outcome for each visit. Fifteen consistent recipes cover every pair of the six ingredients. Returning introductions react to recorded previous choices. The final page has three overall endings, with a separate closing result for each customer.

This is a shared story with conditional passages, rather than an entirely different set of levels for every choice. Conversation choices reveal information. The potion/advice decision determines the recorded outcome. Characters currently have one portrait each, with subtle floating animation; they do not yet have separate expression or lip-sync frames.

## Controls

- Mouse: buttons, ingredient selection, brewing and delivery.
- Hover over a jar: read its gift and price; the notes remain available without hovering.
- Mouse wheel: scroll longer dialogue, journals and books.
- Click dialogue or press Enter: reveal all text.
- Escape: close the current book/dialog or return to the main menu.

Read the request and ask questions, choose two different ingredients, brew once, and deliver once. A valid brew is not necessarily helpful for the person. Before brewing, you may instead choose an ordinary conversation. There is no countdown or combat.

## Progress and economy

- Progress saves automatically on meaningful state changes and when returning to the menu.
- A pending item and a displayed outcome can both be resumed safely.
- Each delivery is recorded once. Advancing twice or delivering twice is blocked by the campaign state.
- The cabinet starts with seven of each ingredient; one unit of each is replenished between visits, capped at twelve. Ingredients unlock by chapter.
- Coins are earned through visits. Margin notes provide contextual guidance, drawers add stock, and the lantern adds atmospheric particles. Upgrades are optional, one-time purchases, and never block story routes.
- A best score and audio preferences are kept separately from the campaign.

## Source map

| File or folder | Purpose |
| --- | --- |
| `project.godot` | Project settings and startup scene. |
| `scenes/main.tscn` | Root scene; the screen hierarchy is built by `main.gd`. |
| `scripts/main.gd` | Menus, shop UI, dialogue, books, settings and ending screen. |
| `scripts/story.gd` | Content loading, returning dialogue and ending selection. |
| `scripts/crafting.gd` | Recipe lookup, stock validation and item creation. |
| `scripts/campaign.gd` | Consequence resolution, progression and purchases. |
| `scripts/save_state.gd` | Save schema, validation, writing, backup and reading. |
| `scripts/ambience.gd` | Rain and floating light particles. |
| `data/story.json` | Editable ingredients, recipes, chapters, questions, branches and endings. |
| `assets/art` | Separate background and transparent character artwork. |
| `assets/audio` | Original synthesized ambience and interaction sounds. |
| `assets/fonts` | Included DejaVu fonts and licence. |
| `tests` | Campaign logic tests and screen interaction checks. |
| `docs` | Authoring helpers, development notes and actual game screenshots. |

## Editing story content

Back up `data/story.json`, then edit it in a text editor. Every visit has a chapter, customer portrait ID, title, unique story flag, introduction, two questions, returning-dialogue conditions, outcomes and a fallback. Each outcome stores narrative text, a route flag, score, trust, harm and coins.

For example, Mira's first `truthfire` result stores `mira_1 = fire`. Her second visit checks that value to mention the damaged relationship. The later chapters record new flags; they do not overwrite the older visit flags. The journal preserves the complete outcome history.

Recipe ingredient order does not matter. The matching IDs are defined in `recipes`. To add a character, include a transparent portrait PNG under `assets/art`, use that portrait ID in the visit, and update the final customer summary in `main.gd`. To add chapters, update the chapter and visit data, review the title-menu description and extend the tests. Change the save schema version and provide migration logic if an existing player's campaign becomes incompatible.

The optional `docs/build_content.py` reproduces the initial JSON catalogue. Running it overwrites manual edits to `story.json`, so choose one authoring method at a time. `docs/build_assets.py` regenerates only code-native icons and synthesized audio, not the illustrated background or portraits.

## Saves

Godot stores files under `user://`, separately from the source project. Use **Project → Open User Data Folder** in the editor to find the location on your laptop.

- `wish_save.json`: current campaign.
- `wish_save.json.bak`: previous save after a replacement.
- `preferences.json`: audio settings.
- `best_score.json`: highest completed campaign score.

The writer uses a temporary file and keeps a backup before replacement. Missing, malformed or incompatible campaign files produce a readable message rather than being silently loaded or reset. To recover a backup, close the game, keep a copy of both files, and copy the `.bak` file to `wish_save.json`.

## Checks

From the project directory, with Godot available in your terminal:

```sh
godot --headless --path . --script res://tests/test_campaign.gd
godot --headless --path . --script res://tests/test_ui.gd
```

The first suite covers recipes, locked ingredients, stock, duplicate actions, all authored routes, ending reachability, returning dialogue, purchases and save recovery. The second uses actual button callbacks through the nine-visit campaign. Tests use separate save names and clean up their files; they do not overwrite the player's campaign. When run with a graphical display, the UI suite also records real screenshots under `docs/screenshots`. Audio playback is skipped in headless tests.

## Optional Windows export

Running in Godot does not require export templates. To make a separate `.exe` later:

1. Install export templates matching your Godot version through **Editor → Manage Export Templates**.
2. Open **Project → Export** and select the included **Windows Desktop** preset.
3. Create a `Builds` folder beside the source folder, choose an output path, and export the project.
4. Keep the executable, generated `.pck` and any other generated build files together.
5. Test the exported build on your laptop. Include `GODOT_LICENSE.txt` and the font licence with a distributed build.

The preset includes JSON content and excludes authoring documentation and tests. A Windows export has not been run in this package's Linux test environment, so the verified deliverable is the playable Godot source project.

## Next development milestones

1. Play the complete campaign on the team's laptop; note confusing choices and small text.
2. Review the story and choose which outcomes the team wants to rewrite or expand.
3. Add character expression frames, a richer brewing sequence and more responsive sound.
4. Add more visits and world events using the existing content structure.
5. Improve save-slot selection, keyboard navigation and accessibility.
6. Prepare the semester demonstration and revise the report to describe the actual engine and behaviour.

The initial UML/report remains a proposal. Its earlier Unity/C# suggestion should be updated to Godot/GDScript when the team prepares its next report revision. This package does not silently replace that report.

## Team and asset credits

Fourmula: Ei Thadar Aung, May Myat Mon, Yoon Ei Phyu and Yoon Nadi Naing.

Code and original story were prepared with AI assistance. Four generated background/portrait assets use the team's apothecary concept as the reference. The source PNGs are included separately; no dialogue or buttons are baked into the background. See `docs/ART_GUIDE.md`. The music and sound effects are original procedural synthesis, included as WAV files. Godot and DejaVu retain their own licences, included in this package.
"# the-price-of-a-wish" 
