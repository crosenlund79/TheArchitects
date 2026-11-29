# The Architects

A turn-based voxel tactical strategy game set in a supernatural mystery. Working title. It is a non-commercial hobby project (see [FOUNDATION](docs/FOUNDATION.md)).

**Current milestone: M001 — The First Encounter.** This is a playable prototype for checking how the game looks and plays. Four hunters explore a farmhouse and its woodland at night, and an unidentified creature is hiding there. Everything is turn-based. See [the M001 report](docs/M001_REPORT.md).

## Play

- **Windows:** download the latest `TheArchitects-M001-windows-*` artifact from the [Windows build workflow](../../actions/workflows/windows-build.yml), unzip it and run `TheArchitects.exe`.
- **From source:** run the project with Godot **4.7** (developed with 4.7.2). The main scene is the menu.
- **Controls:** press **H** in game. The basic controls are listed in the report.

## Develop

| Path | What it is |
| --- | --- |
| `src/voxel/` | Voxel grid, Crusoe's greedy mesher, shaders (world, models, ground, glass, characters) |
| `src/character/` | SirensWentQuiet's sculpted voxel humans: `HumanoidSculpt`, `HumanoidRig`, `EliRig` and `EliSculpt` |
| `src/world/` | The farm map: layout, structure builder, props, vegetation, vehicles, doors, lighting, ground |
| `src/tactics/` | Tactical grid, perception (light and line of sight), combat rules, creature AI |
| `src/units/` | Hunters, the creature, their figures and weapons |
| `src/game/` | Mission scene, tactical camera, floor overlay, settings |
| `src/ui/`, `src/menu/`, `src/audio/` | HUD, menu, soundscape |
| `src/common/asset_resolver.gd` | Replaceable assets from `custom/` (see [`assets/README.md`](assets/README.md), [`docs/ASSETS.md`](docs/ASSETS.md)) |
| `tests/run_tests.gd` | Headless tests: `godot --headless --path . --script tests/run_tests.gd` |
| `tools/` | Developer tools: screenshot scripts, build benchmark, audio import |

Development rules are in [`CLAUDE.md`](CLAUDE.md) and [`docs/GODOT_CLAUDE_GUIDELINES.md`](docs/GODOT_CLAUDE_GUIDELINES.md). Decisions are recorded in [`docs/PROJECT_BRIEF.md`](docs/PROJECT_BRIEF.md).

**Operating principle:** Build what's needed. Test it. Preserve what works. Report what was discovered. Then stop.
