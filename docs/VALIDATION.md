# Validation of version 0.1

Test environment: Godot 4.7.2 stable, Linux, Compatibility renderer. The actual game was rendered with Mesa software OpenGL in a local test display. Screenshots in `docs/screenshots` are captures of the running Godot game, not generated interface mockups. Some screenshots use test-fixture coin balances to check purchases.

- Campaign suite: **296 checks passed**. Covers all authored potion/advice routes through all nine visits, three ending outcomes, returning dialogue conditions, recipe order, stock, locked ingredients, duplicate actions, save round trips, corrupted save rejection and upgrade costs.
- Screen interaction suite: **29 checks passed**. Exercises real Godot button callbacks for choosing ingredients, brewing, delivery, continuing a pending save, buying the correct upgrade, completing a nine-visit campaign, later ingredient unlocks and toggling audio preferences.
- Actual title, gameplay, consequence, recipe, later-customer and ending screens were visually inspected at 1280 × 720.
- All four illustrated assets are present. The three character portraits contain alpha transparency. All fonts, SVG ingredient icons and WAV audio files are included locally.

The checks use dedicated save filenames and remove their own test data. Sound is skipped in headless runs. The WAV files were structurally validated; perceived volume and comfort should also be reviewed on the team's speakers or headphones.

Not yet verified: a standalone Windows executable, different laptop graphics hardware, sustained performance across devices, a full accessibility review, character expression animation, and playtesting by people unfamiliar with the story. These are next development tasks, not completed results.
