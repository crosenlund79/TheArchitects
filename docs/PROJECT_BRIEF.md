# Project Brief — Single design and task handoff record

Active game: **The Architects**. Creative direction lives in [`FOUNDATION.md`](FOUNDATION.md). This file **records** decisions and approvals; it never grants them. Only the user can approve scope, in their message in the current conversation. **Undecided = ask, don't choose.**

## Game decisions (user-confirmed only)

- **Game title:** The Architects (working title, see FOUNDATION D006)
- **Godot version (pin minor, e.g. 4.x):** 4.7 (built and tested with 4.7.2 stable). Chosen by Claude to match the reused SirensWentQuiet and Crusoe code (M001 authorised making practical technical choices); flagged for owner review.
- **Premise / core player loop:** See FOUNDATION. M001: a pure turn-based squad investigation of a farmhouse at night, ending in one encounter.
- **Perspective / art direction:** Rotatable, zoomable 3D tactical camera; realistic voxels in SirensWentQuiet colours, strong light and shadow (FOUNDATION D021, D022).
- **Confirmed mechanics and constraints:** None
- **Explicitly out of scope:** Undecided
- **Existing modules / boundaries:** `src/voxel` (grid, greedy mesher, shaders), `src/character` (SWQ sculpted humans), `src/world` (map build, lights, props, vegetation), `src/tactics` (grid, perception, combat rules, creature AI), `src/units`, `src/game` (mission scene, camera, overlay, settings), `src/ui`, `src/audio`, `src/common/asset_resolver.gd`.
- **Testing framework (GUT or GdUnit4) and commands:** For M001 neither: a small self-contained headless runner (owner asked to avoid comprehensive suites). Command: `godot --headless --path . --script tests/run_tests.gd`. Adopting GUT or GdUnit4 later is still open.
- **Target platforms:** Windows x64 for the M001 playtest build (owner request). Runtime asset overrides cover Windows/Linux.
- **Asset override notes:** Runtime `custom/` folder overrides required; see `assets/README.md`

## Current approved development objective

**Status: Implemented, awaiting owner playtest.** This section records the approval; it is not an instruction to keep working.

- **User approval (reference / summary):** Owner's M001 mission brief in the conversation of 2026-11-29: "This mission authorizes implementation of M001 only." It explicitly requested the Windows x64 build, the GitHub Actions artifact and the branch `claude/m001-the-first-encounter`.
- **Objective (one by default):** M001 — The First Encounter. A playable visual and tactical prototype.
- **In scope:** One night-time farmhouse map; four realistic voxel hunters; one hidden creature; pure turn-based movement, line of sight, shooting, health and damage, enemy turn; working lights, switches and flashlights; tactical camera with house cutaway; soundscape with replaceable audio; restrained HUD; main menu (Play, Settings, Exit); FPS display; Windows build.
- **Out of scope:** Everything in FOUNDATION outside M001: strategic layer, research, progression, Architects, Resonance, Listening Room, additional missions, advanced AI and destruction.
- **Acceptance criteria / done when:** The game starts; the scene loads; the camera works; hunters move; turns advance; basic combat works; a downloadable Windows build exists.
- **Relevant module tests:** `tests/run_tests.gd`: combat numbers, grid, doors, sight, light, asset resolver, and a mission smoke run.
- **Relevant integration/manual checks:** The owner's playtest: visuals, lighting, sound, feel and performance on real hardware. See `docs/M001_REPORT.md`.

## Proposals awaiting user approval

None. Keep proposals clearly separate from confirmed decisions and active work. Do not promote them to tasks automatically.
