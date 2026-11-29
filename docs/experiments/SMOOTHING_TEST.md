# Experiment — smooth voxel rendering (C vs D)

2026-11-29 · Branch `claude/visual-smoothing-test` (from M001) · An experiment, not a milestone. M001 is unchanged apart from small additive hooks.

**Open the lab:** main menu → **Visual lab: smoothing test**.

**Layout:**
- Columns: **A** baseline cubes | **C** bevel + smooth normals | **D** surface nets.
- Rows: hunter (animated), creature (animated), armchair, rock with ground, farmhouse corner.

**Controls:**
- `1`–`5`: focus a row.
- `Space`: idle / walk.
- `L`: night / day.
- `T`: wireframe.
- `P`: crowd stress test, 48 static hunters of A, C or D.
- Camera: the game's (WASD, Q/E, wheel, drags), with zoom allowed down to 1.6 m.
- `Esc`: back to the menu.

The panel shows FPS, draw calls, primitives, and each variant's triangles and build time.

## What each variant is

| | Geometry | Shading | Cost |
| --- | --- | --- | --- |
| **A** | One quad per exposed voxel face; flat normals; corner AO (SWQ's character mesher). | | Baseline. |
| **C** | **Identical to A**. | Per-vertex smooth normals from blurred occupancy, plus a shader bevel: near a convex voxel edge the normal leans outward, so each block catches light like a rounded block. Slight edge darkening, fading out with distance. | Same triangles as A. A slightly heavier fragment shader. |
| **D** | Naive **Surface Nets** on the occupancy blurred with [1 2 1] (iso 0.5). One vertex per surface cell. | Normals from the density gradient. Colour from the nearest painted surface voxel. AO from the density just outside the surface. | About the same triangles as per-face A (−6% hunter, −50% rock, −40% corner). |

| Triangles | A | C | D |
| --- | --- | --- | --- |
| Hunter (15 parts) | 44,880 | 44,880 | 42,140 |
| Creature | 7,704 | 7,704 | 6,516 |
| Armchair | 3,188 | 3,188 | 2,868 |
| Rock | 9,452 | 9,452 | 4,678 |
| House corner | 15,548 | 15,548 | 9,480 |

**Build times are prototype GDScript and not representative.** C's smooth normals take ~9 s of thread time per hunter because the gradient is resampled per face corner without caching. D takes ~4–7 s. A cached or native implementation would be tens of times faster. Either way, meshes are built once and cached, as M001 already does.

**FPS was not measured on a GPU.** Use the panel and the `P` crowd test on your machine.

## First observations (software-rendered screenshots)

- **C:** keeps the silhouette, faces, glasses, hair strands and every thin part exactly. It only changes how light rolls over the surface, and reads as "voxels, but less harsh". It works unchanged with the animated part-based rigs and with destruction: the geometry is the same voxels, so a carved voxel simply re-meshes. At tactical distance it is very close to A. The difference shows at mid and close zoom, and in low, raking light.
- **D:**
  - **Organic forms:** looks good on the rock, terrain and creature. These read more natural and mature.
  - **Characters:** they become soft "clay figurines". Small details blur (faces, buttons, tears). Thin parts thin out or melt (fingers, gun barrels).
  - **Architecture and furniture:** at 0.1 m voxels this breaks down. Two-voxel walls bend, sills and mullions dissolve, chair legs vanish.
  - **Animation:** each body part becomes a separately rounded blob, so joints show seams or gaps unless the rig is reworked. One skinned mesh would be needed.
  - **Destruction:** needs blur-aware re-meshing across chunk borders.
- **Recommendation:**
  - **C** as the default look for characters, buildings and props.
  - **D** only where shapes are naturally organic (terrain, rocks, maybe creatures and vegetation).
  - A **hybrid** (C everywhere, D for terrain and rocks) looks like the most practical path.
