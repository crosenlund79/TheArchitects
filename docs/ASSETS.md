# Replaceable assets — logical names (M001, M002)

The contract itself is in [`assets/README.md`](../assets/README.md). This page lists what the prototypes actually load, so you can replace any of these files without rebuilding the game.

**How to replace an asset.** Put your file in `custom/` next to `TheArchitects.exe`, or in the project's `custom/` folder when running from the editor.
- **Path:** `custom/audio/<logical name>.ogg` (or `.wav`), or `custom/graphics/<logical name>.png`.
- **When it takes effect:** after restarting the game.
- **If the file is missing or broken:** the packaged `template_` file is used instead, and a warning is logged.
- **Loops:** sounds marked *loop* are looped automatically.
- **Numbered sets:** a name like `owl_1 … owl_3` is a set. The game picks a random file each time and never plays the same one twice in a row. Replace any or all of them.

## Audio

| Logical name | Use | Notes |
| --- | --- | --- |
| `ambient/forest_bed` | Night forest bed (whole map, menu) | loop |
| `ambient/wind` | Low wind under the forest bed | loop |
| `ambient/tension` | Low drone after the creature is first seen, fades out after ~45 s | loop |
| `ambient/owl_1..3` | Owls beyond the tree line, every 25–60 s | |
| `ambient/dog_1..2` | Distant dog barking, every 45–110 s | **placeholder** (SWQ "human bark like a dog", muffled) |
| `ambient/wildlife_1..2` | Distant animals (wolf howls), every 70–160 s | |
| `ambient/disturbance_1..2` | Odd distant noises, every 60–140 s | |
| `ambient/creak_1..4` | House creaks somewhere inside, every 20–55 s | |
| `ambient/hum` | Electrical hum: fridge, freezer, kitchen bulb | loop, synthesised placeholder |
| `ambient/tv_static` | The TV's hiss while it is on | loop, synthesised placeholder |
| `step/wood_1..4`, `step/outdoor_1..4` | Hunter footsteps indoors / outdoors | |
| `step/creature_1..4` | Creature footsteps (played at pitch 0.75) | |
| `door/open_1..2`, `door/close_1..2` | Doors | |
| `switch/toggle` | Light switches, flashlight | |
| `weapon/rifle`, `weapon/shotgun`, `weapon/revolver` | Shots | |
| `impact/flesh`, `impact/wood`, `impact/ground` | Hits and misses | |
| `creature/vocal_1..4` | The creature's voice (played at pitch ~0.7) | |
| `creature/knock_1..2` | Knocks while it prowls unseen | |
| `creature/attack`, `creature/hurt`, `creature/death` | Combat | |
| `hunter/hurt`, `hunter/death` | Combat | |
| `stinger/reveal` | The first sighting of the creature | |
| `ui/click`, `ui/turn` | Interface | |

### M002: the headquarters and the town

| Logical name | Use | Notes |
| --- | --- | --- |
| `hq/vent` | Ventilation hum through the station | loop, synthesised placeholder |
| `hq/radio_static` | Radio static in the Listening Room (3D) | loop, synthesised placeholder |
| `hq/signal_1..3` | The signal coming through the static, every 35–70 s | synthesised placeholder |
| `hq/relay` | Relay clicks in the dispatch console | synthesised placeholder |
| `ambient/traffic_far` | Distant traffic (station by day, town by day) | loop, synthesised placeholder |
| `town/day_bed` | Daytime countryside bed | loop, from SWQ "Natural ambiance 1" |
| `town/wind_day` | Daytime wind | loop, SWQ `template_wind_day` |
| `town/crickets` | Night crickets | loop, synthesised placeholder |
| `town/car_pass_1..2` | A car passing | synthesised placeholder |
| `town/birds_1..3` | Bird calls by day | synthesised placeholder |
| `town/bell` | St. Brendan's bell, now and then by day | synthesised placeholder |
| `town/train_horn` | A train on the line south of town, at night | synthesised placeholder |

The station and town also reuse `ambient/hum`, `ambient/tv_static`, `ambient/wind`, `ambient/forest_bed`, `ambient/dog_1..2`, `ambient/owl_1..3`, `ambient/creak_1..4`, `ambient/wildlife_1..2` and `ambient/disturbance_1..2`. `tools/audio/synth_m002.py` rebuilds the M002 templates.

**Where the template sounds come from.** Most are converted from the SirensWentQuiet sound library: its audio inbox recordings and its generated `template_` sounds. The hum and TV static are synthesised. `tools/audio/import_audio.py` documents every source and rebuilds the templates.

## Graphics

| Logical name | Use |
| --- | --- |
| `ground/ground` | The 44 × 44 m map's ground, one pixel per 0.1 m (440 × 440 PNG). Without an override, the game paints it in code. |

| `branding/logo` | The Architects logo (menu, loading screen). Transparent PNG, any size (template 2142 × 571). Rebuilt by `tools/branding/make_logo.py`. |
| `hq/evidence_board` | The Command Center's evidence board, 2800 × 950 PNG for a 5.6 × 1.9 m board. Its pins and red threads are 3D and placed by `src/hq/evidence_pins.gd`; if you replace the picture, the pins stay where the template's items were. Rebuilt by `tools/branding/make_evidence_board.py`. |
| `hq/ground` | The ground around The Old Station, one pixel per 0.1 m (680 × 480 PNG, from x −14 m, z −6 m). Without an override, the game paints it in code. |

Voxel models (house, station, props, characters, trees, town buildings) are built in code. Replacing them with files is not part of M001–M003.

**Not replaceable at runtime:** the boot splash (`assets/graphics/branding/splash.png`) is shown by the engine before any game code runs, so it is baked into the build. The fonts are bundled in `assets/fonts/` (SIL Open Font License, licences next to the files).
