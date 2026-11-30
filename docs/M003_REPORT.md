# M003 — Binding the Mystery

2026-11-30 · Branch `claude/sweet-curie-yzsal5` · Godot 4.7.2 · Not merged into `main`.

## The connected game

**Main Menu → New Game → The Old Station → the regional model → the region → the farmhouse → deploy → the mission → back to the station.**

- **New Game** opens the station at night, looking down into the Command Center.
- **The regional model** on the operations table opens the region map. Click it, or press **M**.
- **The region:**
  - Every place opens an investigation card with what the team knows.
  - **The farmhouse** card has **Deploy the team**, which starts the M001 mission unchanged.
- **Going home:**
  - The mission's end screen has **Return to the station**.
  - The pause menu has **Withdraw to the station**.
  - **Esc** on the map goes home as well.
- **What is left out:**
  - There is no persistent campaign yet, and results are not carried home.
  - **Continue** is not offered, because there is nothing to continue.
- **Prototypes submenu:** the standalone mission, both viewers and the visual lab.

![](m003/menu.jpg)
![](m003/loading.jpg)
![](m003/command_center.jpg)
![](m003/farmhouse_card.jpg)

## Object-dependent smoothing (`src/voxel/smooth_rules.gd`)

Smoothing is decided per component, from the model and the material of each part. The colour also counts, for black rubber.

- **Hard (greedy-meshed voxels):** brick, beams, window frames, tables, desks, shelves, cabinets, consoles, glass, lamps, paper, weapons.
- **Smoothed (selective surface nets):** upholstery, mattresses, cushions, cloth, foliage, pipes, cables, hoses, drums, tyres, vehicle bodywork, ceramics, CRT casings. Each is smoothed at a sharpness that keeps its shape.
- **People and creatures:** smoothed per body part, as before. Boots and straps stay crisp.
- **Mixed models:** one mesh with two surfaces, crisp parts and smoothed parts. Examples: office chairs (soft seat, hard base), sofas (soft cushions, hard feet), the van (rounded body, round tyres, crisp glass and lights).
- **Reach:** the rules apply to the station, the farm (M001) and the vehicles.
- **V:** switches to raw voxels in the viewers and the mission.

The rules also cut triangles. The station's merged furniture in the default look went from ~675 k to **225 k triangles**. Hard parts are greedy-meshed again, and hard props no longer carry per-voxel colour noise; the shaders add the grain.

| | | |
| --- | --- | --- |
| ![](m003/smoothing_kitchen.jpg) | ![](m003/smoothing_workshop.jpg) | ![](m003/smoothing_boiler.jpg) |

## The station

- **Lighting:** 56 practical lights. Each has a fixture you can see in the room.
  - Garage high-bays, workshop and corridor tubes, ceiling bulbs, enamel pendants over the tables, desk lamps, wall sconces, a picture light over the evidence board, the screens' glow, and lamps over the bay doors and the back door.
  - The unconverted rooms stay dark.
  - Lights are cheap clustered omnis with short ranges. Six may cast shadows, and Settings → Low turns those off.
  - Each light belongs to its floor and goes out with it in the cut views, so no light leaks through the floors.
  - Some lights stay on by day: corridors, basement, Listening Room, Command Center.
- **Visibility fixes:**
  - What hangs on walls (boards, maps, shelves, sconces, the foil) hides when that floor's walls are cut.
  - Ceiling fixtures and pipes hide when their ceiling is gone (cut views, roof off).
  - This removes the floating furniture.
- **The Command Center:**
  - **The evidence board:** a 5.6 m board of clippings, photographs, a survey map, a listening log, a chart-recorder strip and handwritten cards, with 3D pins and red threads. The picture is replaceable.
  - **The regional model:** a plaster-and-paint terrain model built from the real regional map. It has painted fields and woods, white blocks for the buildings and glass-headed pins, with a red pin on the farmhouse.

![](m003/hq_upper_night.jpg)
![](m003/hq_ground_night.jpg)
![](m003/evidence_board.jpg)

## Branding: "Analog Investigation"

- **Fonts:** Barlow Condensed (logo, headings, menu, location labels, mission titles), IBM Plex Sans (interface, buttons, descriptions) and IBM Plex Mono (frequencies, readouts, loading messages, FPS). All are bundled in `assets/fonts/` with their OFL licences. IBM Plex Sans uses the original variable font with Godot `FontVariation` weights, which respects its Reserved Font Name.
- **Theme:** one shared Theme resource, `assets/ui/architects_theme.tres`, rebuilt by `tools/branding/make_theme.gd`. It has variations for headings, titles, mono readouts, menu entries and paper cards, and uses your palette.
- **Logo:**
  - Barlow Condensed Bold with wide tracking.
  - Above it, a thin sage receiver trace that breaks into a short keyed burst.
  - One evidence-red point marks the burst, with a dashed hairline to the first A (a hidden connection).
  - Replaceable through `custom/graphics/branding/logo.png`. It is also the boot splash.
- **Main menu:**
  - The logo over a slowly drifting survey-contour background, with an oscilloscope trace that keys a burst now and then.
  - Condensed menu entries, a paper page from the listening log, and a mono receiver status line.
  - Faint static under the night forest.
- **Loading screen:**
  - Charcoal, the logo, and an animated receiver waveform.
  - Real stage messages ("Raising the walls …", "Scanning the region …", "Establishing contact …").
  - A progress rule, which sweeps when progress can't be measured.

## Loading

The heavy work runs on worker threads, and the main thread waits for it frame by frame. So the loading screen animates while voxels are generated and meshed, instead of sitting over a frozen window. Nodes are assembled outside the scene tree and added when done.

Built meshes are cached for the session:
- the station's chunks, ground, prop models and merged furniture;
- the people's sculpted and smoothed parts;
- the region's terrain and models.

Coming home is therefore quick. Measured on this machine (4 cores, software renderer):

| Transition | Building time | Frames drawn meanwhile |
| --- | --- | --- |
| New Game → station (first) | ~27 s | ~1,280 |
| Station → region (first) | ~4 s | ~150 |
| Region → farmhouse (first) | ~6 s | ~300 |
| Mission → station (cached) | **~0.2 s** | — |

The M002 station also took ~27 s here, but with the window frozen.

## Verification

- **Tests:** `godot --headless --path . --script tests/run_tests.gd` → **191 passed, 0 failed**. That covers M001 and M002 plus new checks: the smoothing rules, and the connected loop from New Game to the station and back.
- **Exported build:** the exact Windows pack (`--export-pack "Windows Desktop"`) was run from outside the project with `-- --smoke`. It played the whole loop with no errors.
- **CI:** the Windows `.exe` is built by CI. It was not launched on Windows here.

## Known issues and limitations

- **No GPU here:** real FPS is unmeasured. Please check with **F3**.
- **The station at night:** ~1,100–1,200 draw calls. This is the place to look first if FPS is low.
- **First station load:** ~27 s here. It should be much faster on a desktop CPU, and later visits are quick. Persisting the meshes to disk would also make the first load fast.
- **No campaign state:** the mission's outcome is not remembered.
- **Places:** only the farmhouse can be deployed to. The others are informational.
- **Branch count:** the remote still has four branches. The M001 and visual branches are contained in this one, and deleting them needs your approval.

## Significant creative decisions (yours to change)

1. **Opening:** New Game opens at night, looking into the Command Center. HQ is home: warm, lived-in light against the dark field.
2. **Clues:**
   - The evidence board's story ties to the setting: a family missing with the lights on, radio hams hearing a ticking signal every 23 minutes from a bearing behind the ridge, the bricked-up basement room, "Alignment 30 Nov?".
   - The regional model is an architect's plaster model, not a hologram.
3. **The logo's motif:** a keyed burst in a quiet signal, and a red point connected to the title.
4. **Map labels:** in condensed capitals. Places in town appear only when you zoom in; the station and the farmhouse are always shown.
