# Experiment — map-wide visual pass (selective smoothing in the playable map)

2026-11-29 · Branch `claude/visual-smoothing-test`. **Not merged.** The original M001 visuals are one key away in game (**V**), and preserved in Git (`claude/m001-the-first-encounter`, commit `2d4000e`). The choice persists in settings; experimental is the default.

## What changed per asset type

All smoothing is variant E (`SelectiveMesher`): constrained elastic surface nets. The surface never leaves the original voxels' cells, so nothing melts or loses thin parts. Colour stays per voxel, so materials don't bleed into each other.

| Asset type | Treatment |
| --- | --- |
| **Hunters** | Moderate selective smoothing per body part. Smooth: skin and head 0.1, hands 0.25. In between: arms 0.35, cloth 0.45–0.55. Sharp: boots 0.95, dark straps and belts 0.85. The game's character shader is kept: night rim, x-ray silhouette behind walls, hit flash. The rim is reduced to 30% on smoothed meshes; otherwise it spread over every rounded surface as a blue sheen. |
| **Creature** | Heavy organic smoothing (sharpness 0.05; 12 relaxation passes). |
| **Weapons** | Unchanged: sharp, manufactured. |
| **Buildings** (house, shed, porch, fences, woodpile, kennel) | Unchanged greedy-meshed voxels. Sharp architecture was the goal, and smoothing them per face would multiply their triangles. |
| **Furniture and yard props** | Smoothing by material: upholstery and cloth 0.28, wood 0.75, metal and ceramics 0.7, lamp glass 0.6. Laundry sways in the wind. |
| **Vehicles** | Bodywork 0.55, tyres 0.3 (rounder), lights 0.8. |
| **Trees** | Smoothed from **2× coarser** voxels: natural rounded canopy masses and trunks, and fewer triangles than before. Bushes are smoothed at full resolution. Wind sway and see-through near the camera are kept. |
| **Ground** | Unchanged; the map is flat. |

New shader `voxel_smooth.gdshader` (props, vehicles, trees, creature):
- Matte by default (roughness 0.92, specular 0.18); metals and ceramics a little glossier.
- Flat facet normals on sharp parts, smooth normals on organic ones.
- Keeps lamp glow, wind, see-through foliage and hit shake.

## Performance work (both looks benefit)

| | M001 as delivered | Visual pass, original look | Visual pass, experimental look |
| --- | --- | --- | --- |
| Start view: primitives / frame (all shadow passes) | 11.4 M | 7.3 M | **6.7 M** |
| Start view: draw calls | 1,082 | 601 | **598** |
| Inside the house: primitives / draw calls | 12.8 M / 1,386 | 9.0 M / 863 | **8.3 M / 861** |
| World chunk meshes | 90 | 29 | 29 |
| Vegetation, main pass | 2.06 M tris | 2.06 M | 1.47 M |

All figures are from the software renderer here. Please read real FPS with F3.

1. **Lamp and flashlight shadows no longer render the trees.** The trees' shadow proxies sit on render layer 2. Lamps, headlights and flashlights use `shadow_caster_mask = 1`; only the moon casts tree shadows. This was most of the frame's primitives.
2. **Static props merged.** About 70 prop instances became one mesh per look and shadow setting (4 meshes). Lamps keep their own instances so their glow follows the switches.
3. **World chunks 32³ → 64³ voxels** (90 → 29 meshes).
4. **Both looks are built once at load and cached in memory.** Nothing is rebuilt during play, and V only swaps meshes and visibility. Load time rises by about 3–5 s on a 4-core CPU: props and hunters are built in GDScript and threaded. The experimental look keeps its own copies of the meshes in memory.

## Known concerns

- **No GPU here:** real FPS, especially with four shadowed flashlights and SSAO, must be judged on the owner's machine.
- **Tree shadows in torchlight:** trees no longer throw shadows from the flashlights or the yard lamp, only from the moon. The forest edge is rarely in the beams, but it is a visual compromise.
- **Load time:** smoothing in GDScript is fine for this map. Larger maps would want pre-baked meshes on disk or a native mesher.
- **Character joints:** characters stay part-based. E keeps joints aligned within half a voxel, but a skinned single mesh would be the long-term route.
- **Hunter materials:** sharpness is guessed from body part and colour. A material tag per voxel from the sculptor would be cleaner.

## Screenshots (software-rendered, both looks of the same moment)

| Experimental | Original |
| --- | --- |
| ![](img/pass_squad_close_exp.jpg) | ![](img/pass_squad_close_orig.jpg) |
| ![](img/pass_encounter_exp.jpg) | ![](img/pass_encounter_orig.jpg) |
