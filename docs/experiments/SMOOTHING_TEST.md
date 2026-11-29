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

---

# Follow-up — Variant E: controlled / selective smoothing

2026-11-29 · Same branch. **The lab columns are now A | D | E.** C was dropped from the lab after the owner's review; its code is kept. The crowd test (`P`) cycles A / D / E.

## What E does

1. **Surface Nets on the unblurred voxels.** D smoothed the voxels before meshing; E meshes the original voxels. Flat faces stay flat and convex edges get a one-voxel chamfer. Each surface quad belongs to exactly one voxel.
2. **Constrained, material-weighted relaxation** (after Gibson's *constrained elastic surface nets*):
   - Each vertex moves toward its neighbours for 10 passes, scaled by the material's smoothness, and is **never allowed to leave its own voxel cell**.
   - So the surface stays within about half a voxel of the original cubes. Thin parts cannot melt or vanish (straps, frames, chair arms, the creature's limbs), and silhouettes are kept.
3. **Sharpness per material:**

   | Asset | Smooth (low sharpness) | In between | Sharp |
   | --- | --- | --- | --- |
   | Hunter | Skin, head 0.1; hands 0.25 | Arms 0.35; cloth 0.45–0.55 | Boots 0.95; very dark straps, belts, soles 0.85 |
   | Creature | 0.08 | | |
   | Rock and ground | 0.12 | | |
   | Armchair | | Upholstery 0.4 | Wood and metal 1.0 |
   | House corner | | Concrete foundation 0.6 | Trim, frames 1.0; walls 0.9; floor 0.95 |

   The hunter's values are approximated per body part and by colour.
4. **Colour per voxel, not blended between vertices.** Each quad takes its own voxel's colour. Skin, cloth, leather and metal stay separated as crisply as in A, with no muddy bleeding. This fixes D's blotchy look.
5. **Material:**
   - Matte: roughness 0.93, specular 0.16.
   - Smooth normals on organic parts. Sharp materials blend toward the flat facet normal, so manufactured edges read crisp.
   - AO from the solid fraction around each vertex.

## Results

| Triangles / prototype build ms | A | D | E |
| --- | --- | --- | --- |
| Hunter | 44,880 / 160 | 42,140 / 5,670 | 44,428 / 760 |
| Creature | 7,704 / 19 | 6,516 / 300 | 7,682 / 87 |
| Armchair | 3,188 / 7 | 2,868 / 134 | 2,972 / 33 |
| Rock | 9,452 / 24 | 4,678 / 513 | 6,126 / 118 |
| House corner | 15,548 / 30 | 9,480 / 556 | 13,098 / 126 |

- **Cost:**
  - Same triangle count as A. The fragment shader is about as light as A's: one extra derivative normal.
  - Builds about 7× faster than D; still un-optimised GDScript, done once and cached.
  - FPS on a GPU not measured: use the panel and the `P` crowd test.
- **Hunter:**
  - Clearly better than D: no wax, no blotches, faces and features stay readable, boots and straps stay crisp.
  - Compared with A, the coat and limbs read as soft cloth and flesh instead of stair-stepped blocks.
  - Still recognisably voxel, because colour stays per voxel.
  - Best seen at mid and close zoom. At tactical distance it is close to A, with slightly softer silhouettes.
- **Animation:** it works with today's part-based rig unchanged; each body part is meshed separately, as in A. The surface stays within half a voxel of A's, so joints line up as they do in A. There are no D-style rounded gaps.
- **Environment:**
  - Rock and terrain benefit most: natural, rounded forms with readable moss and stone colours.
  - The house corner keeps every frame and sill. Mostly sharp by design, it looks nearly like A, with a faint softening.
  - The armchair gets softened upholstery and keeps its shape.
- **Creature:** keeps all limbs and a more organic body. Its per-voxel colour noise is still visible, a source-colour issue rather than a meshing one.
- **Production practicality:**
  - Pre-generate and cache at load: the meshes are deterministic from voxel data.
  - Fully compatible with the current character rigs.
  - Destruction would need re-meshing a chunk plus one voxel of border, like A.
  - Needs a per-material sharpness table. For characters, a per-voxel material tag from the sculptor would beat today's colour heuristics.
  - Runtime generation in GDScript is fine for small pieces. For whole map chunks it would want threading or a native port.

![A D E hunters](img/hunters_close_day.jpg)
![E close](img/hunter_E_zoom_day.jpg) ![D close](img/hunter_D_zoom_day.jpg)
![chair and rock](img/chair_rock_day.jpg) ![corner](img/corner_day.jpg) ![creature](img/creature_day.jpg)
