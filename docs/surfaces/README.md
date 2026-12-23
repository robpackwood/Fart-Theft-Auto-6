# Gas City surface studio

Open **Gas City - Surface Studio.blend** in `dist`. It starts on the reading room camera. In the Outliner, switch both the viewport and render visibility of one numbered collection at a time. The sets share an origin. The first four collections contain the quilt, pillow, bentwood chair and palm used by the walkable rooms. The hidden sample board contains all 27 packed materials. You can also browse them under **Current File** in the Asset Browser.

The packed RGB channels in each tile drive the game shaders. Inspect the nodes in Shading and read the baked output in the Image Editor with the Non-Color setting. The three channels have different jobs.

| Tile | Red | Green | Blue |
| --- | --- | --- | --- |
| complexion_field | pigment warmth | flecks | relief |
| jersey | dye variation | cotton knit | nap |
| weathering | runoff | salt | erosion |
| mineral | inclusions | pits | veins |
| walnut | tone | growth rings | pores |
| terrazzo | stone | fragments | surface wear |
| boucle | yarn tone | loops | nap |
| slate | beds | lichen | mica |
| glazing | glass distortion | streaks | dust |
| lawn | clumps | thatch | blades |
| macadam | aggregate | pores | relief |
| fissures | seam | broken edge | fatigue |
| concrete | brush lines | air voids | patina |
| enamel | chips | scratches | oxide |
| patina | pinholes | hand polish | verdigris |
| linoleum | marbling | cork flecks | scuff marks |
| spindrift | bubbles | wind streaks | foam residue |
| tideline | salt | runoff | colonies |
| shoal | caustic light | sand ripples | suspended flecks |
| rumple | creases | print wear | cloth grain |
| griddle | toast colour | pores | seasoning |
| awning | sailcloth yarn | faded patches | seam folds |
| clinker | fired clay | glaze | uneven face |
| pressed | brushing | wipe marks | dents |
| catseye | glass beads | road paint | broken edges |
| down | soft undercoat | barbs | shaft |
| vapor | cloud density | edge curls | dust |

The last thirteen tiles are 1536 × 1536 Cycles bakes. The house shader reads `patina` and `linoleum` from layers 0 and 1 of `heritage.res`. Keep this order when packing. The two **After Hours** collections include the deli counter pieces, sandwich and sign, and the ducks and fountain. Enable the collection in both the viewport and render. The game animates the meshes using part labels stored on the editable objects.

## How to rebuild

The scripts use Python 3.11 with Blender's bpy 4.5 and NumPy, plus a Godot 4.7.2 project with imported assets. Run from the project root. The local Mac tools are `.build-tools/native/model-arm/bin/python` and `.build-tools/native/Godot.app/Contents/MacOS/Godot`. The following commands use `python` and `godot` for those executables. Keep any hand-edited Blender files under separate names. Regeneration replaces the generated resources and the studio file.

```sh
python docs/surfaces/bake.py complexion
python docs/surfaces/bake.py jersey weathering mineral
python docs/surfaces/bake.py walnut terrazzo boucle
python docs/surfaces/bake.py slate glazing lawn
python docs/surfaces/bake.py macadam fissures
python docs/surfaces/bake.py concrete enamel
godot --headless --path . --script res://docs/surfaces/compile.gd -- complexion_field jersey weathering mineral walnut terrazzo boucle slate glazing lawn macadam fissures concrete enamel
python docs/surfaces/bake.py patina linoleum
python docs/surfaces/bake.py spindrift tideline shoal
python docs/surfaces/bake.py rumple griddle awning clinker
python docs/surfaces/bake.py pressed catseye down vapor
godot --windowed --path . --script res://docs/surfaces/pack.gd -- heritage patina linoleum
godot --headless --path . --script res://docs/surfaces/compile.gd -- spindrift tideline shoal rumple griddle awning clinker pressed catseye down vapor
godot --windowed --path . --script res://docs/surfaces/pack_buildings.gd
python docs/surfaces/deli.py
python docs/surfaces/ducks.py
godot --headless --path . --script res://docs/surfaces/fittings.gd -- --deli
godot --headless --path . --script res://docs/surfaces/fittings.gd -- --ducks
python docs/surfaces/fittings.py
godot --headless --path . --script res://docs/surfaces/fittings.gd
python docs/surfaces/window_sets.py 0 1 2 3 4 5 6 7
python docs/overnight/shops.py
godot --windowed --path . --script res://docs/surfaces/windows.gd
python docs/surfaces/studio.py
```

The raw tiles, per-recipe scenes, room layers and intermediate meshes stay in `.build-tools/surfaces`. Pass a room number to `window_sets.py` for rooms 0–7 or `docs/overnight/shops.py` for rooms 8–15. Run the packing command after updating any room. The foreground images need alpha coverage, and the rear layers are opaque. The shader moves the fabric from the Blender render inside the stationary washer seals. OpenGL uses a reduced set of independent texture samplers for distant walls and secondary ground detail.

## OpenGL building materials

On a 16-unit OpenGL device the city uses up to 13 texture slots per building shader. The remaining slots cover engine lighting and reflections. Unused sampler declarations can still occupy a slot. The tower shader derives four normals from the wall photos and binds a separate normal map only for brick.

Homes and furnished rooms share the seven 1024 × 1024 linear maps in `assets/materials/gl_buildings.res`. Rebuild that array after changing walnut, glazing, terrazzo, boucle, weathering, mineral or clinker. The packer reads the compiled maps and checks each saved mip chain. Forward+ keeps the individual full-resolution bakes.

Verify the bindings and draw all three materials with a graphics device.

```sh
godot --windowed --path . --rendering-method gl_compatibility --script res://tests/skyline_render.gd -- --expected-renderer=gl_compatibility
```

## Puff Street reflections

The aviators and car finishes sample the day and night reflections captured on Puff Street. These provide the offscreen buildings and sky when the camera turns. The shots are fixed at that street corner. Moving traffic and people are hidden during capture.

Run `docs/surfaces/block_light.gd` with Forward+ in a window. Use a project copy with an isolated user profile under its own `.build-tools/test-runs/` directory. The script checks that location before loading the game. Pass `-- --proofs` to save individual faces alongside the cubemaps. Check for `PASS puff_cubes`, inspect the twelve faces, then copy `puff_day.res` and `puff_night.res` from the profile’s game data directory into `assets/materials/`.

## Window views and verification

The four bungalow views come from cameras at the actual side windows. Each has a day and a night exposure. The glass shader projects those views using the camera direction and the position on the pane. They show fixed scenery. The high-rise lookout still uses its live exterior viewport.

Run these with a graphical renderer. The array packer checks the reloaded layers. The surface suite verifies RGB variation, mipmaps, valid model data and image coverage. Use a separate game profile for a recording run.

```sh
godot --windowed --resolution 1280x720 --audio-driver Dummy --path . --script res://docs/surfaces/yard.gd
godot --windowed --path . --script res://tests/surfaces.gd
godot --windowed --rendering-method gl_compatibility --path . --script res://tests/surfaces.gd
```

The game uses the compiled resources under `assets`. Blender, the intermediate files and the comparison viewer are only needed for development. For skin registration and body fitting, see the [head](../portraits/README.md) and [performer](../performers/README.md) build notes.
