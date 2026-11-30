THE ARCHITECTS - prototype build
  M001 "The First Encounter" (tactical mission)
  M002 "The Old Station" (headquarters) and "The Town" (regional map)
  M003 "Binding the Mystery" (one connected game)

Run TheArchitects.exe. New Game opens the station; the region model on
the Command Center's table opens the map; the farmhouse can be deployed to;
the mission's end screen and pause menu lead back to the station. The
standalone prototypes are under Prototypes in the main menu.

Diagnostic: "TheArchitects.exe -- --smoke" plays the whole loop unattended,
prints the load times and quits.

Replacing sounds and graphics without rebuilding
------------------------------------------------
Put your own files in the "custom" folder next to the .exe, using the
logical names listed in docs/ASSETS.md in the source repository
(create sub-folders as needed), e.g.

  custom/audio/ambient/forest_bed.ogg      (night forest bed, loops)
  custom/audio/ambient/dog_1.ogg           (distant dog)
  custom/audio/weapon/rifle.ogg            (rifle shot)
  custom/audio/hq/signal_1.ogg             (the signal in the Listening Room)
  custom/audio/town/day_bed.ogg            (the town by day, loops)
  custom/graphics/ground/ground.png        (440 x 440 ground image)
  custom/graphics/branding/logo.png        (the logo)
  custom/graphics/hq/evidence_board.png    (the evidence board, 2800 x 950)

Sounds: .ogg (Ogg Vorbis) or .wav. Graphics: .png.
Changes take effect when the game is restarted. A missing or broken file
falls back to the built-in sound.

Controls: press H in the game. F3 shows the frame rate. Esc returns to
the menu from the headquarters and the town.
