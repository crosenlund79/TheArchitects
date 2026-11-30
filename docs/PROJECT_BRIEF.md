# Project Brief — Single design and task handoff record

Active game: **The Architects**. Creative direction lives in [`FOUNDATION.md`](FOUNDATION.md). This file **records** decisions and approvals; it never grants them. Only the user can approve scope, in their message in the current conversation. **Undecided = ask, don't choose.**

## Game decisions (user-confirmed only)

- **Game title:** The Architects (working title, see FOUNDATION D006)
- **Godot version (pin minor, e.g. 4.x):** 4.7 (built and tested with 4.7.2 stable). Chosen by Claude to match the reused SirensWentQuiet and Crusoe code (M001 authorised making practical technical choices); flagged for owner review.
- **Premise / core player loop:** See FOUNDATION. M001: a pure turn-based squad investigation of a farmhouse at night, ending in one encounter.
- **Perspective / art direction:** Rotatable, zoomable 3D tactical camera; realistic voxels in SirensWentQuiet colours, strong light and shadow (FOUNDATION D021, D022).
- **Confirmed mechanics and constraints:** None
- **Explicitly out of scope:** Undecided
- **Existing modules / boundaries:** `src/voxel` (grid, greedy mesher, shaders), `src/character` (SWQ sculpted humans), `src/world` (map build, lights, props, vegetation), `src/tactics` (grid, perception, combat rules, creature AI), `src/units`, `src/game` (mission scene, camera, overlay, settings), `src/ui`, `src/audio`, `src/common/asset_resolver.gd`. M002: `src/hq` (the station: layout, builder, props, Listening Room, figures, lighting, sound) and `src/town` (terrain data, mesher, models, scene, shaders). M003: `src/voxel/smooth_rules.gd` (object-dependent smoothing), `src/game/game_flow.gd` (the connected game, static state, no Autoload), `src/common/bg.gd` (background builds), `src/ui/loading_screen.gd`, `src/ui/ui_style.gd` + `assets/ui/architects_theme.tres` (branding), `src/hq/evidence_board.gd`, `src/hq/region_model.gd`.
- **Testing framework (GUT or GdUnit4) and commands:** For M001 neither: a small self-contained headless runner (owner asked to avoid comprehensive suites). Command: `godot --headless --path . --script tests/run_tests.gd`. Adopting GUT or GdUnit4 later is still open.
- **Target platforms:** Windows x64 for the M001–M003 playtest builds (owner request). Runtime asset overrides cover Windows/Linux.
- **Asset override notes:** Runtime `custom/` folder overrides required; see `assets/README.md`

## Current approved development objective

**Status: Implemented, awaiting owner playtest.** This section records the approval; it is not an instruction to keep working.

- **User approval (reference / summary):** Owner's M003 mission brief in the conversation of 2026-11-30 ("M003 — Binding the Mystery: Visual Identity, Art Direction & Connected Gameplay"). It asked to proceed after a short approach report, and to deliver committed source and a Windows build. It does not authorise merging into `main`.
- **Objective:** M003. Four visual and integration objectives, bundled by the owner:
  - object-dependent smoothing;
  - the headquarters' lighting and Command Center;
  - the connected flow from HQ to the region to the farmhouse mission and back;
  - branding (fonts, palette, logo, main menu, loading screen).
- **Out of scope:** HQ construction, personnel, relationships, evidence management, research, faction simulation, campaign progression, new weapons or combat, action-economy changes, Listening Room mechanics.
- **Acceptance criteria / done when:**
  - The connected loop works.
  - The branding is in the menu, the loading screen and the interface.
  - The loading screen animates during heavy builds.
  - A Windows build exists.
  - Basic smoke verification only.
- **Relevant module tests:** `tests/run_tests.gd`, 191 checks, including the smoothing rules and the connected loop.
- **Relevant integration/manual checks:** The owner's playtest. See `docs/M003_REPORT.md`.
- **Previous objectives:** M001 — The First Encounter; M002 — The Old Station (visual prototypes).

## Proposals awaiting user approval

None. Keep proposals clearly separate from confirmed decisions and active work. Do not promote them to tasks automatically.
