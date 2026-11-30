# Project Brief — Single design and task handoff record

Active game: **The Architects**. Creative direction lives in [`FOUNDATION.md`](FOUNDATION.md). This file **records** decisions and approvals; it never grants them. Only the user can approve scope, in their message in the current conversation. **Undecided = ask, don't choose.**

## Game decisions (user-confirmed only)

- **Game title:** The Architects (working title, see FOUNDATION D006)
- **Godot version (pin minor, e.g. 4.x):** 4.7 (built and tested with 4.7.2 stable). Chosen by Claude to match the reused SirensWentQuiet and Crusoe code (M001 authorised making practical technical choices); flagged for owner review.
- **Premise / core player loop:** See FOUNDATION. M001: a pure turn-based squad investigation of a farmhouse at night, ending in one encounter.
- **Perspective / art direction:** Rotatable, zoomable 3D tactical camera; realistic voxels in SirensWentQuiet colours, strong light and shadow (FOUNDATION D021, D022).
- **Confirmed mechanics and constraints:** None
- **Explicitly out of scope:** Undecided
- **Existing modules / boundaries:** `src/voxel` (grid, greedy mesher, shaders), `src/character` (SWQ sculpted humans), `src/world` (map build, lights, props, vegetation), `src/tactics` (grid, perception, combat rules, creature AI), `src/units`, `src/game` (mission scene, camera, overlay, settings), `src/ui`, `src/audio`, `src/common/asset_resolver.gd`. M002: `src/hq` (the station: layout, builder, props, Listening Room, figures, lighting, sound) and `src/town` (terrain data, mesher, models, scene, shaders).
- **Testing framework (GUT or GdUnit4) and commands:** For M001 neither: a small self-contained headless runner (owner asked to avoid comprehensive suites). Command: `godot --headless --path . --script tests/run_tests.gd`. Adopting GUT or GdUnit4 later is still open.
- **Target platforms:** Windows x64 for the M001 and M002 playtest builds (owner request). Runtime asset overrides cover Windows/Linux.
- **Asset override notes:** Runtime `custom/` folder overrides required; see `assets/README.md`

## Current approved development objective

**Status: Implemented, awaiting owner playtest.** This section records the approval; it is not an instruction to keep working.

- **User approval (reference / summary):** Owner's M002 mission brief in the conversation of 2026-11-30 ("M002 — The Old Station: Headquarters and Regional Visual Prototype"). It asked to proceed after a short preflight report, and to deliver committed source, a downloadable Windows x64 build and a GitHub Actions artifact. It does not authorise merging into `main`.
- **Objective (one by default):** M002. Two visual prototypes: The Old Station (the headquarters) and The Town (the regional map), opened from the main menu.
- **In scope:**
  - A believable former fire and police station with its interior, the Listening Room's visual concept, and a few existing characters for scale.
  - A coherent town and countryside, adapting SWQ's regional map technology, showing the station and the M001 farmhouse.
  - Rotate, zoom and pan; roof and wall visibility; day and night.
  - Environmental sound, replaceable through `custom/`.
  - The FPS display, efficient meshing and instancing.
- **Out of scope:** Headquarters management, construction, research, recruitment, personnel, strategic simulation, mission generation, Architect personalities, relic competition, Listening Room mechanics, civilian simulation, driving, expanded combat, story sequences. M001's gameplay is preserved.
- **Acceptance criteria / done when:** Both scenes load from the menu, and their camera and interface work; a Windows build artifact exists. Basic verification only (owner asked for no comprehensive testing).
- **Relevant module tests:** `tests/run_tests.gd` (M001's 151 checks plus 30 for M002): the station plan, the town's landmarks, water and roads, and smoke runs of both scenes (all views, day/night, tours).
- **Relevant integration/manual checks:** The owner's playtest: look, atmosphere, sound and FPS on real hardware. See `docs/M002_REPORT.md`.
- **Previous objective:** M001 — The First Encounter (approved 2026-11-29, delivered; see `docs/M001_REPORT.md`).

## Proposals awaiting user approval

None. Keep proposals clearly separate from confirmed decisions and active work. Do not promote them to tasks automatically.
