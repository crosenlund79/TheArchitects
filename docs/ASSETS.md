# M001 replaceable assets — logical names

The contract itself is in [`assets/README.md`](../assets/README.md). This page lists what M001 actually loads, so you can replace any of these files without rebuilding the game.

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

**Where the template sounds come from.** Most are converted from the SirensWentQuiet sound library: its audio inbox recordings and its generated `template_` sounds. The hum and TV static are synthesised. `tools/audio/import_audio.py` documents every source and rebuilds the templates.

## Graphics

| Logical name | Use |
| --- | --- |
| `ground/ground` | The 44 × 44 m map's ground, one pixel per 0.1 m (440 × 440 PNG). Without an override, the game paints it in code. |

Voxel models (house, props, characters, trees) are built in code. Replacing them with files is not part of M001.
