# M001 — The First Encounter: mission report

2026-11-29 · Branch `claude/m001-the-first-encounter` · Godot 4.7.2 · Not merged into `main`.

## What was built

This is a playable Windows prototype. A small rural map (44 × 44 m) at night contains:
- an ordinary farmhouse: five furnished rooms, a porch, working doors and windows (one of them broken);
- a tool shed, a woodpile, a garden and a dog kennel with a snapped chain;
- an estate car with its door open and dome light on;
- the hunters' pickup with its headlights on;
- woodland all around.

**The squad.** Four realistically proportioned voxel hunters, each with a different silhouette and weapon (two hunting rifles, a pump shotgun, a revolver). Each carries a working flashlight. They have walking and idle animation, plus two poses: low ready and shouldered aim.

**The creature.** One unidentified creature: a tall, emaciated thing that moves low on four limbs. It starts unseen in the dark bedroom.

**Turns.** Play is purely turn-based throughout, with no real-time mode. Ambience and cosmetic animation continue while you think, but nothing tactical happens until you give an order or end the turn.

**Lighting.**
- Moonlit exterior; warm practical lamps; a flickering TV and kitchen bulb.
- Light switches (and doors) work when a hunter stands next to them.
- Rooms with their lights off are close to black.
- **Light matters in play:** a lit creature can be seen from far away, an unlit one only up close. A hunter with the flashlight on is also seen from much farther away.

**Camera.**
- Pan, rotate, zoom.
- The view goes from a steep overview to a low close-up.
- A house cutaway hides the roofs and cuts the walls at waist height.
- Trees between the camera and its focus dissolve.

**Sound.**
- A night forest bed and wind.
- Owls, distant animals and a far-off dog.
- House creaks; fridge, freezer and bulb hum; TV hiss.
- Footsteps by surface, doors, switches, guns, the creature, and one sting with a slow drone when it is first seen.
- There is no music.
- Every sound can be replaced via `custom/audio/`, without rebuilding.

**Interface.**
- Hunter cards (health, actions left, flashlight state), turn banner, message line, cursor tooltips (move cost, hit chance, interaction).
- Flashlight and End turn buttons, a controls card, a pause menu, the end screen.
- A main menu with Play / Settings / Exit.
- An F3 readout of FPS, frame time, draw calls and primitives.

**Build.** GitHub Actions runs the headless tests, exports `TheArchitects.exe` (Windows x64) and uploads it as an artifact.

Software-rendered screenshots (no GPU here; colours and shadows look the same on a GPU, but anti-aliasing will be smoother):

| Start | Squad |
| --- | --- |
| ![start](m001/start.jpg) | ![squad](m001/squad_close.jpg) |
| **House cutaway** | **Encounter** |
| ![inside](m001/inside.jpg) | ![encounter](m001/encounter.jpg) |

## Basic controls

| Input | Action |
| --- | --- |
| Left click hunter, `1`–`4`, `Tab` | Select a hunter |
| Left click floor | Move. Blue area = 1 action, amber = 2 actions (dash) |
| Left click the creature (when seen) | Shoot. Uses the hunter's remaining actions |
| Left click a door or light switch | Open, close or switch it. Free, but you must stand next to it |
| `Shift` + left click | Turn to face that point (free) |
| `F` | Flashlight on/off (free) |
| `Enter` | End turn (the turn also ends by itself when no hunter has actions left) |
| `W A S D` / arrows, right-drag | Pan |
| `Q` / `E`, middle-drag | Rotate |
| Mouse wheel | Zoom |
| `C` | House cutaway: auto / on / off |
| `F3` | FPS and render statistics |
| `H` | Controls card |
| `Esc` | Pause menu (settings, restart, main menu, exit) |

## Reused technology (R006, brief)

| Source | Reused | Notes |
| --- | --- | --- |
| **SirensWentQuiet** (`exp013/every-shot-counts`) | `HumanoidSculpt`, `HumanoidBody`, `HumanoidRig`, `EliRig`, `EliSculpt`, `VoxelRig`, `VoxelArt`, character and x-ray shaders, `AssetResolver`, the night environment palette, the cutaway idea, the glass and ground shaders (adapted), the Windows export workflow, the Inter font. Audio converted from its sound library. | Copied without its survival game. Small patches: no stand-in looks, no legacy blocky figure, no `Tuning` dependency. |
| **Crusoe** (`claude/amazing-cannon-4vwj08`, "Performance First") | Greedy `VoxelMesher` (merges coplanar faces; per-voxel grain moved to the shader), `VoxelGrid`, `voxel_model` shader (wind sway), `downsample()` LODs. Pattern: one MultiMesh per vegetation model with low-detail shadow proxies. | Added a `skip` material for chunk borders and render layers, emissive voxels, and see-through foliage. |
| **VoxelRacing** | Lessons only: shadows, SSAO and many small objects cost more than voxel counts; keep lights mostly unshadowed. | Its countryside kit was not copied; the vehicles are new models built with the shared prop builder. |
| **HyperCars** | Nothing (a 2D predecessor). | — |
| **_StarterGodotPack** | Conventions already in this repo (asset override contract, tests, guidelines). | — |

New for The Architects: the chunked world voxel store with occupancy flags, the farm builder and props, the tactical grid derived from voxels, perception (light and line of sight), combat rules, creature AI, the camera, the HUD and the soundscape.

## Performance approach and known concerns

**What was done** (lessons from the earlier projects):
- No node per voxel. The house is meshed in 32³-voxel chunks (90 meshes, ~194k triangles), built once on the WorkerThreadPool.
- Props share meshes.
- The trees are 9 MultiMeshes plus low-detail shadow proxies (Crusoe).
- Vegetation started at 55 M triangles. Cut to ~2 M by sculpting foliage as solid clumps, using fewer trees and 2× LODs away from the clearing.
- Voxel grass tufts were removed: they looked like sticks and cost ~0.5 M triangles.
- Omni shadows use dual paraboloid.
- Only a few lights cast shadows: moon, four flashlights, one headlight, and up to four practicals. The "Low" preset turns practical-light shadows off.
- No per-frame tactical work. Visibility, light levels and reach are recomputed only on steps, switches, doors and turns.
- The map builds in about 3 s on a 4-core CPU.

**Not measured on real hardware.** This environment has no GPU; screenshots were rendered with a software rasteriser. The frame statistics there were about **11–13 M primitives per frame including all shadow passes, and 850–1,400 draw calls**. Please check FPS with `F3` on your machine. If it is low, try **Settings → Graphics: Medium or Low** and tell me which views drop.

**Likely hotspots, in order:**
1. Moonlight shadow cascades over the trees.
2. The four flashlight spot shadows.
3. The sculpted characters (1.5 cm voxels; very detailed, not yet measured per figure).
4. SSAO.

## Provisional decisions to evaluate in playtesting

1. **Action economy:** 2 actions per hunter. Move ≤ 6 cells per action, so dashing uses both. Shooting uses all remaining actions. Doors, switches, the flashlight and turning to face are free.
2. **Weapons:**

   | Weapon | Aim | Optimal range | Beyond optimal range | Damage | Other |
   | --- | --- | --- | --- | --- | --- |
   | Rifle | 72 | 12 cells | −2 per cell | 4–6 | |
   | Shotgun | 74 | 4 cells | −6 per cell | 5–8 | +10 adjacent; loses damage beyond 5 cells |
   | Revolver | 66 | 6 cells | −3 per cell | 3–5 | +5 adjacent |

   Modifiers: **−20** if the target is in cover, **−10** if it is unlit (seen only at close range). Hit chance is clamped to 5–95%.
3. **Health:**
   - Hunters: 9, 11, 8 and 8 HP.
   - Creature: 16 HP; 2 actions, moving 7 cells per action. Its attack does 3–5 and ends its turn.
4. **Seeing in the dark:**
   - The creature is seen when lit (light ≥ 0.22) and in line of sight within 22 m, or within 2.6 m in the dark.
   - It sees hunters within 7 m in the dark, or within 22 m if they are lit or have a flashlight on.
   - Turning flashlights off is therefore a real choice.
5. **Creature behaviour:**
   - While unaware, it prowls the dark, knocks, and may switch off a lamp in its room.
   - It becomes aware when it sees a hunter, hears a shot or is hurt.
   - Once aware, it closes in on the nearest hunter through the dark.
6. **A hunter's move stops** the moment the creature comes into view.
7. **Doors** open automatically when walked through. Closed doors block sight but not pathing.
8. **Cover** is a simple check: anything solid at knee-to-chest height within 1.2 m of the target, on the line of fire.
9. **Camera:** the pitch follows zoom (−30° close, −62° far). The cutaway is automatic when the selected hunter is inside or the camera looks closely at the house.
10. **Sound listener** sits at the camera focus, not the camera, so you hear the squad's surroundings.
11. **Visual:**
    - The moon is brighter than "near total darkness" so the yard reads; only rooms with lights off approach black.
    - The hunters have a faint cool rim light for readability.
    - The tactical overlay is drawn unshaded so it reads in the dark; it reveals nothing about the creature.
12. **Placeholder sounds:**
    - The "distant dog" is SWQ's human imitation of a dog, muffled. It is uncanny, but please replace it.
    - The hum and TV static are synthesised.
    - The rifle is a pitched-down handgun recording.
13. **Engine pin and tests:**
    - Godot 4.7: chosen to match the reused code.
    - Headless self-contained test runner instead of GUT or GdUnit4.

## Verification

**Automated** (`godot --headless --path . --script tests/run_tests.gd`): **all passed** (151–155 checks; the count varies with how many shots the smoke run needs), locally and in CI. They cover:
- combat numbers;
- the grid on a synthetic world (walls, doors, diagonals, budgets, occupied cells);
- line of sight and light (walls shadow, flashlight cones);
- the asset resolver (override wins, missing or invalid falls back, PNG/OGG, root selection);
- a mission smoke run: the scene builds, the house is reachable, a hunter moves and spends an action, a switch toggles, the turn passes through the creature's turn to round 2, a lit creature is seen, shots end the hunter's actions, the creature dies and victory ends the mission.

**Manual, in software rendering:** screenshots of the yard start, a close-up of the squad, the house cutaway with the creature revealed, and the encounter close-up (`docs/m001/`).

**Build:** the workflow run exported `TheArchitects.exe` and uploaded it.

**Not verified:**
- Real-GPU frame rate.
- Audio playback: the container has no sound device; only loading and fallback were tested.
- Mouse feel.
- **The exported build's runtime `custom/` override.** Tested in the editor with an injected folder, not in the `.exe`. To check it: put an `.ogg` at `custom/audio/ambient/forest_bed.ogg` next to the `.exe` and restart.

## Out-of-scope findings

These are recorded in [`BACKLOG.md`](BACKLOG.md). Nothing was done about them.
