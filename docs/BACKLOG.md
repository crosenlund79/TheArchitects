# Deferred observations — not approved tasks

Record only observations found during approved work. An item here is **not** permission to implement or add to the current objective.

| Date | Observation | Context |
| --- | --- | --- |
| 2026-11-29 | Voxel grass tufts (4 cm voxels) read as dark sticks at tactical distance and cost ~0.5 M triangles; removed. Ground cover may need a different approach (ground texture, flat clumps, or shader grass). | M001 visual pass |
| 2026-11-29 | The hunters' sculpted figures (SWQ, 1.5 cm voxels) were not measured per figure. If they dominate frame time, consider a coarser LOD for distant/overview zoom. | M001 performance |
| 2026-11-29 | The creature's head reads as a long dark capsule from above. Its silhouette could be more distinct; the design is deliberately non-canonical. | M001 creature |
| 2026-11-29 | No measurement on real GPU hardware (container has no GPU). Moon shadow cascades over trees and the four flashlight spot shadows are the likely main costs. | M001 performance |
| 2026-11-29 | Runtime `custom/` overrides were tested in the editor with an injected folder, not yet in the exported `.exe`. | M001 delivery |
| 2026-11-29 | GitHub Actions warns that Node.js 20 actions (checkout/cache/upload-artifact v4) are being forced onto Node.js 24. | M001 CI |
| 2026-11-29 | The headless runner is self-contained; choosing GUT or GdUnit4 (guidelines/tests README) is still open. | M001 tests |
| 2026-11-29 | Distant-dog sound is a placeholder (SWQ's human imitation of a dog); hum and TV static are synthesised; the rifle shot is a pitched handgun. | M001 audio |
| 2026-11-30 | Pushing Git tags from this environment fails (connection dropped by the remote). The M002 starting checkpoint is the untouched branch `claude/visual-smoothing-test` (`eec62e9`); a local tag `checkpoint-m002-start-20261130` was not pushed. | M002 preflight |
| 2026-11-30 | The remote has four branches (`main`, `claude/m001-the-first-encounter`, `claude/visual-smoothing-test`, `claude/sweet-curie-yzsal5`), above the three-branch policy. The M001 branch is contained in the visual branch, which is contained in the M002 branch. Deleting branches needs owner approval. | M002 preflight |
| 2026-11-30 | The station takes ~30 s to build on a 4-core CPU without a GPU (people ~9.5 s, props ~4 s). Caching built meshes on disk (user://) would make later loads near-instant. | M002 performance |
| 2026-11-30 | The town terrain is one quad per 5 m column (~1 M triangles). Greedy-merging flat areas, or a coarser far LOD per chunk, would roughly halve it. | M002 performance |
| 2026-11-30 | The town map's buildings are regional-scale (0.5 m voxels, box trees). They do not match the tactical maps' detail; entering a location would need its own tactical map. | M002 town |
| 2026-11-30 | Most new M002 sounds are synthesised placeholders (ventilation, static, the signal, traffic, birds, crickets, bell, train horn). | M002 audio |
| 2026-11-30 | Godot warns about a few resources still in use at exit after the headless screenshot tools (no effect in play). | M002 tools |
| 2026-11-30 | M003: on this 4-core software renderer the first station load takes ~27–30 s of background building (people ~10 s, props ~7 s, structure ~7 s); return trips use session caches (~0.2 s of building). Persisting the built meshes to disk (user://) would make even the first load fast. | M003 loading |
| 2026-11-30 | M003: the station at night uses ~1,100–1,200 draw calls (56 lights, separate lamp instances, a few shadowed lamps re-rendering nearby cells). Merging the fixtures per room would cut this if real FPS is low. | M003 performance |
| 2026-11-30 | M003: `IBMPlexSans` ships only as a variable font upstream and carries the Reserved Font Name "Plex", so the game uses the unmodified variable font with FontVariation weights rather than cut static instances. | M003 branding |
| 2026-11-30 | M003: "Continue" is not offered: there is no saved campaign yet. | M003 menu |
| 2026-11-30 | M003: the farmhouse mission is the only deployable place; other places show investigation notes. Mission results are not carried back to the station (no campaign state). | M003 flow |
| 2026-11-30 | M003: smoothing rules are per model and material kind (and near-black colour for tyres and rubber). A material tag per voxel from the model builders would allow finer control. | M003 smoothing |
