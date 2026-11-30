THE ARCHITECTS - prototype build
  M001 "The First Encounter" (tactical mission)
  M002 "The Old Station" (headquarters) and "The Town" (regional map)

Run TheArchitects.exe and choose from the main menu.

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

Sounds: .ogg (Ogg Vorbis) or .wav. Graphics: .png.
Changes take effect when the game is restarted. A missing or broken file
falls back to the built-in sound.

Controls: press H in the game. F3 shows the frame rate. Esc returns to
the menu from the headquarters and the town.
