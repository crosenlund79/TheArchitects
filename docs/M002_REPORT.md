# M002 — The Old Station: headquarters and regional visual prototype

2026-11-30 · Branch `claude/sweet-curie-yzsal5` (built on the visual refinement `eec62e9`, "Into the Shadows") · Godot 4.7.2 · Not merged into `main`.

These are visual prototypes. They contain no headquarters management, no strategic layer and no Listening Room mechanics. M001 is unchanged and can still be played from the menu.

## What was built

### The Old Station (menu → *Headquarters*)

A 1958 combined fire and police station on Main Street, which the organisation took over in the spring.
- **Building:** brick, 36 × 19 m, two storeys, a basement under the east wing, and a hose tower with the antenna mast.
- **Rooms:**
  - Two engine bays: the old pumper as it was found, and the workshop with the team's van.
  - The hose tower, with the antenna feed climbing the shaft.
  - The lobby, with its police counter.
  - The former police office: half of the furniture is still municipal property.
  - **The Listening Room**, in the old dispatch room.
  - An infirmary in the old interview room.
  - The armory and equipment store.
  - Holding cells: one of them is lined with foil.
  - Upstairs: the dormitory with a fire pole, the kitchen and common room, the operations room (a map table and the red-string board), a laboratory pieced together from school equipment, the founders' office, showers, and a second dormitory that nobody has touched yet.
  - Basement: the boiler room, the evidence archive, the civil-defence shelter, and **a bricked-up room** with a scorched ring on the floor, a chair facing the wall and a copper coil.
- **Roof:** the modified antenna (a lattice mast, a Yagi, a home-wound helical antenna and a red beacon), a dish aimed straight up with a folding chair beside it, a long-wire dipole, coax runs down the facade, and the old civil-defence siren.
- **The Listening Room:**
  - A 1970s dispatch console. Its CRTs and oscilloscopes are animated: a waterfall with a keyed carrier, a scrolling log, scope traces, a sweep display and spectrum bars.
  - Blinking indicator lamps, a reel-to-reel that turns while the signal is keyed, racks of receivers, and a patch panel with dangling cords.
  - Handwritten logs on the whiteboard and corkboard, a sleeping bag, a pizza box, an ashtray.
  - About once a minute the signal comes through the static.
- **People:** the four M001 hunters, off duty and unarmed:
  - Ade at the receivers, wearing headphones.
  - Ruth leaning over the map table.
  - Tomas at the van.
  - Harald at the kitchen table.
- **Outside:** Main Street, a phone booth, a hydrant, parked cars, street lamps, the blue police lamp, the parking lot and the back yard.
- **Views (1–5 / C):**
  - Exterior.
  - Roof off.
  - Upper floor, ground floor, basement: each slices the walls a little above that floor and hides what stands above it.
  - By day, a cut view lets the sun into the rooms (a doll's house view). At night the rooms keep their own lamplight, and the unconverted rooms stay dark.
- **Other controls:** **N** day/night, **Tab** a tour of the rooms with captions, **V** smoothed/original look, **F3** FPS.

### The Town (menu → *The Town*)

A 3 × 2.4 km county around a small town. It has:
- **The town:** a street grid with Main Street, the town hall and its square, St. Brendan's, shops, houses, a school, the county hospital, the rail depot, the cannery, warehouses, a grain elevator, a water tower, a gas station and a diner.
- **The land:** the river with the old mill and its weir, Wren Lake with its cabins and boathouse, the Pine Ridge transmitter (a 110 m mast with red lights), farms with barns and silos, woods, the closed Harmon quarry, the closed Starlite drive-in, a chapel and cemetery, the empty Holloway place in the north woods, and power pylons running to the substation.
- **Our places:** The Old Station sits on Main Street. The M001 farmhouse is in its clearing in the western woods. Both are marked by a pulsing amber ring.
- **Counts:** 477 buildings, ~20,900 trees, 243 street lamps.
- **Viewing:**
  - The camera runs from a 2.6 km overview down to a street-level view, and the focus follows the ground.
  - **N:** day or night. At night windows light up, and the town glows.
  - **Tab:** visit the places of interest. **O:** overview. **L:** labels (labels for places in town hide when you are far out).
  - Clouds drift across the map, casting shadows.

### Menu, sound

- **Menu:** M001, Headquarters, The Town, the visual lab, Settings, Exit.
- **Station sound:** ventilation, radio static and the receivers, the boiler, distant traffic by day, wind; a dog, an owl and the old forest bed by night; relay clicks, creaks, cars passing, and the signal.
- **Town sound:**
  - By day: a nature bed, wind, birds, cars, a dog, and the church bell.
  - By night: crickets, the forest, owls, a train horn, and odd far-off noises.
- **Replacing sounds:** every sound can be replaced through `custom/audio/`. The new names are in [`ASSETS.md`](ASSETS.md).

## Screenshots (software renderer; colours and shadows match a GPU)

| | |
| --- | --- |
| ![](m002/hq_street_day.jpg) | ![](m002/hq_listening_room_night.jpg) |
| ![](m002/hq_upper_floor_day.jpg) | ![](m002/hq_ground_floor_night.jpg) |
| ![](m002/hq_basement_day.jpg) | ![](m002/hq_exterior_night.jpg) |
| ![](m002/town_overview_day.jpg) | ![](m002/town_centre_night.jpg) |
| ![](m002/town_station_day.jpg) | ![](m002/town_farmhouse_m001_day.jpg) |
| ![](m002/town_wren_lake_day.jpg) | ![](m002/town_countryside_day.jpg) |

## Reused SirensWentQuiet technology

| From SWQ (`exp013/every-shot-counts`) | Used for |
| --- | --- |
| `RegionMapMesher` | **Adapted** into `TownMesher`, rescaled from 25 m to 5 m columns and meshed in parallel chunks: one top quad per column, corner AO, side lips and strata, road strips, and a water mesh with depth, shore and falls. |
| `RegionTerrain` (data model) | **Followed** by `TownTerrain`: height/cover/road/water arrays, authored polylines plus noise, building and tree placements. The layout itself is new: a small town instead of SWQ's coastal city. |
| `map_common` / `map_surface` / `map_water` shaders | **Adapted** into `src/town/shaders/`: drifting cloud shadows, the ragged fog edge, the fog floor beyond the map, column edges and strata, the water. The ice was removed and a pulsing marker ring added. |
| The cloud noise texture, the region-view lighting approach | Reused as is. |
| Characters (`HumanoidRig` etc., via M001) | The station's people, with new held poses (`StationFigure`). |
| Sound library | The town's daytime nature bed and day wind. |

From M001 and the visual refinement:
- The world voxel store and chunk meshing, the greedy mesher, `PropKit`.
- Selective smoothing (props, smoothed in parallel; the large vehicles from 10 cm voxels).
- The world, glass and ground shaders. They gained a brick material, a doll's-house shadow switch and a ground-image origin.
- The tactical camera (now configurable), the asset resolver, and the settings.

## Performance approach

- **Built once at load, nothing rebuilt during play.**
  - The station's 149 prop models are built and smoothed on all cores.
  - The town's terrain chunks and 40 building/tree prototypes are built in parallel.
- **Station:**
  - The structure is 81 k triangles. Per-voxel colour noise was moved to the shaders so the greedy mesher can merge faces: it was 1.7 M before.
  - Props are merged per level and per 8 m cell, so lamp shadows and culling only touch nearby cells. Lamps and glowing equipment keep their own instances.
  - The sun uses 2 shadow splits. Only 5 practical lights cast shadows.
- **Town:**
  - One MultiMesh per building prototype.
  - Trees are in 400 m tiles with box-canopy stand-ins beyond 650 m, and the stand-ins cast no shadows.
  - The terrain receives shadows but casts none.
  - The sun's shadow distance follows the zoom.
  - Cars, lamps and graves vanish beyond 900 m.
- **Measured here** (software renderer, all shadow passes included):

  | View | Primitives / frame | Draw calls |
  | --- | --- | --- |
  | Station, exterior by day | 2.0 M | ~600 |
  | Station, exterior at night | 3.1 M | ~920 |
  | Station, close room views | 0.6–1.3 M | — |
  | Town overview | 2.0 M | ~370 |
  | Town, centre or station close-up | 0.6–0.8 M | — |

- **Build time here (4 cores, no GPU):**
  - The station: ~30 s. Of that, ~9.5 s is sculpting and smoothing the four people, and ~4 s is the prop models.
  - The town: ~6 s.

## Known performance concerns

1. **No GPU here.** Please read real FPS with **F3** on your machine, especially:
   - the station at night (draw calls ~900);
   - the town overview with the trees.
2. **Station load time:** about 30 s here, mostly the people and the props. Caching the built meshes on disk is the obvious next step if it bothers you; it is not done.
3. **Town terrain:** ~1 M triangles (one quad per 5 m column, as in SWQ). Merging flat areas would roughly halve that.
4. **Night draw calls in the station:** each shadowed lamp re-renders its nearby prop cells. Settings → Low turns practical-light shadows off.

## Provisional creative decisions (yours to change)

1. **Setting and look:**
   - The station dates from 1958 and was closed in 1991.
   - The organisation's equipment is 1980s: CRTs, reel-to-reel, receivers.
   - The season is autumn.
2. **Names:** the town is deliberately unnamed. Wren Lake, Pine Ridge, St. Brendan's, Harmon quarry, the Starlite drive-in and the Holloway place are placeholder names.
3. **Mystery accents:**
   - The bricked-up room in the basement, with its scorched ring, chair and coil.
   - The foil-lined cell.
   - The dish aimed straight up.
   - The signal: a keyed, regular carrier, shown on the waterfall and heard through the static about once a minute.
   - The transmitter on the ridge.
   These suggest a mystery without explaining it.
4. **People at the station:** the four M001 hunters, as stand-ins for the organisation's members.
5. **Visual style of the town map:** a diorama in the voxel style.
   - Terraced 5 m columns, blocky 0.5 m buildings, and box trees in muted autumn colours.
   - Up close it is clearly a map, not a tactical environment.
6. **Placeholder sounds:** most new sounds are synthesised, and the signal is a placeholder. Every one of them can be replaced (see [`ASSETS.md`](ASSETS.md)).

## Controls

| | Headquarters | Town |
| --- | --- | --- |
| Pan / rotate / zoom | W A S D or right-drag / Q E or middle-drag / wheel | same |
| Tilt | R / F | R / F |
| Views | 1–5 or C (exterior, roof off, upper, ground, basement) | O (overview) |
| Day / night | N | N |
| Tour | Tab (rooms, with captions) | Tab (places) |
| Other | V smoothing, H help, F3 FPS, Esc menu | L labels, H help, F3 FPS, Esc menu |
