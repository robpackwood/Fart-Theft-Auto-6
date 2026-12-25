# Gas City • Blender detail pass

## Plan

1. Record the existing Mac build on the Gust Avenue benchmark at 2560 × 1440 and 1600 × 900. Capture matching in-engine views for visual comparisons. Use isolated game profiles.
2. Fit both playable leads to the title illustration. Sculpt the faces in Blender, refine skin relief and eyes, groom loose hair and improve its motion. Drape the shirts, keep the prints legible, and check the result at rest and in motion.
3. Add close-range vehicle detail to the wheels, lamps, body and seats. Preserve moving parts, paint choices and the distant fleet.
4. Model street-level architectural details for depth around windows and storefronts. Add weathering and keep the real entrances and signs clear.
5. Improve leaf shapes and variation in trees and grass, then add road wear, repairs and fine surface detail. Check daylight and wet roads at night.
6. Export game-ready meshes and Cycles texture bakes. Inspect matched shots, run focused regression tests, repeat the Mac benchmarks and verify the signed app and local notes. Keep the app at its existing path.

## Design constraints

Godot owns animation, dynamic lighting, the moving camera, weather and collisions. Keep baked detail independent of sun direction. Retain the existing skeletons, dark blue eyes, wardrobe changes, animated speech and facial expressions. Use the same cameras, settings and player poses on both sides of each comparison. Record any remaining performance or visual limitations alongside results.

## After Hours 3.5.4 on Mac

[Play the signed app](../../dist/Gas%20City%20-%20Metal%20HD%208.2.app) · [Compare 28 in-game views](../../dist/Gas%20City%20-%20Blender%20Details/index.html) · [See both walks](../../dist/Gas%20City%20-%20Blender%20Details/Sunset.mp4)

Use **P**, then **B** on an open stretch of pavement to see the two leads together in Photo Mode. Change the time of day to compare the warm evening light and night lighting. **F1** or **⌘⇧N** captures a local note. **Shift+F1** shows Controls.

In **Players**, choose **Title art** to check the original illustration against the 3D characters. **After** shows 3.5.4. **Before** shows 3.5.3 for the players and 3.5.1 for the vehicle and city views. The comparison frames come from Godot.

In 3.5.4, select **Her close-up** for a daylight view without sunglasses. The face sculpt narrows the sides of Heartbreaker’s nose and softens the cheek and jaw contours. The upper lash line follows the eyelid as she blinks. Her hair and brows are dark brown. Both grooms have more variation in the length and direction of the fine strands.

The new cut raises the front binding of The Finger’s shirt by 64 mm and Heartbreaker’s by 54 mm, measured in the standing pose before animation. The collar, chest prints and sleeve patterns are unchanged. The seated shirts start from a shorter pattern and have their own length adjustment.

The walking clip uses two staged tracking shots with the game's existing stride sampler, skeletons, hair motion, blink and expression controls. The shapes and lighting still differ from the illustration, especially in profile and direct sun.

The game keeps zero as the unselected or legacy save value. The wardrobe and radio portraits now resolve that value to The Finger at display time. This also covers the benchmark, which starts on the title scene before a career is selected. Choosing Heartbreaker still selects her own meshes, glasses and caller art. An unrelated pedestrian who wore lilac in the background of the close-ups now wears olive.

## Editable files

The [Blender source directory](../../dist/Gas%20City%20-%20Blender%20Details/Source) contains five files. Godot uses compact meshes and material maps. The Blender scenes expose the intermediate models in their working coordinate systems. They do not contain the whole game or its renderer.

| File | Contents |
| --- | --- |
| Leads.blend | Two fitted heads, expression keys, projection UVs and 4,865 styled hair guides. The existing body skeletons still drive the heads. |
| Cotton.blend | Two 22-frame cloth simulations, their collision forms and separate settled game fits. The finish wraps around horizontal slices of each dressed body. The inside turn sits against the waistband. The visible binding has about 5–9 mm median clearance before animation. |
| Garage.blend | Split-spoke sedan wheel and a center console with an ignition-controlled display, footwell and moving gauges. Keep the speed hand red `ff0000` and the tachometer hand green `00ff00` for the animation masks. The chart is baked by [navigator_bake.gd](../graphics/3.8.39/navigator_bake.gd). The near interior cuts out at 11 metres. Godot supplies the moving wheels, controls, lamps and upholstery. The touring and patrol seat assemblies own the front headrest posts. Keep those posts and all seat pockets out of the dashboard mesh. |
| Boulevard.blend | Stone window trim for 88 core lots, palm crown and ground cover. The trim is batched per lot and cuts out at 51 metres. |
| Materials.blend | Six Cycles node graphs and their packed RGB images. Inspect individual channels as non-color data. They carry pores and lines, cotton weave, rubber, stone, palm and road detail. |

The cloth solver runs offline. During play the lower binding moves with the pelvis while the panel and sleeve springs respond to walking, reaching and sitting. The close-up shots check the fit above both thighs. Extreme combinations of body twist and leg lift can still cause intersections.

## Measured performance for 3.5.1 and 3.5.2

Gust Avenue on the Apple M5 Max, Godot 4.7.2, Metal Forward+, High + RT, 100% 3D scale, VSync on. The launcher verifies the actual viewport size. Both comparison profiles use The Finger, including the 3.5.1 control. The tests use separate profiles and leave the player's resolution and saved settings alone.

| Render size | Lighting | 3.5.1 FPS | 3.5.2 FPS | 3.5.2 p95 frame time |
| --- | --- | ---: | ---: | ---: |
| 1600 × 900 | Daylight | 60.0 | 60.0 | 17.02 ms |
| 1600 × 900 | Sunset | 60.0 | 60.0 | 17.08 ms |
| 1600 × 900 | Rain at night | 60.0 | 60.0 | 17.04 ms |
| 2560 × 1440 | Daylight | 59.8 | 53.2 | 21.22 ms |
| 2560 × 1440 | Sunset | 45.5 | 45.7 | 30.46 ms |
| 2560 × 1440 | Rain at night | 43.5 | 45.0 | 25.28 ms |

Each value describes one six-second pass after warm-up with moving traffic. At 1440p the daylight run lost 6.6 FPS and sunset had some slower frames. The small differences in the other averages are within normal run-to-run variability. Earlier measurements reached a different VSync ceiling and are excluded. The 900p run shows a stable 60 FPS on this setup. It cannot measure performance above that ceiling.

## Rebuild the art

Use the project’s Godot 4.7.2 executable and Python with Blender 4.5, NumPy and SciPy. These commands assume the local portrait inputs from [the portrait pipeline](../portraits/README.md) through the cover and style passes. Run from the project root with the Godot resources already imported. Rebuilding replaces the generated resources listed below.

```sh
godot=".build-tools/native/Godot.app/Contents/MacOS/Godot"
blender_python=".build-tools/native/model-arm/bin/python"
mkdir -p assets/detail
"$blender_python" -B docs/detail/players.py
"$godot" --headless --path . --script res://docs/detail/faces.gd
"$godot" --headless --path . --script res://docs/detail/pattern.gd
"$blender_python" -B docs/detail/drape.py
"$blender_python" -B docs/graphics/3.8.39/gathers.py
"$godot" --headless --path . --script res://docs/detail/knit.gd
"$blender_python" -B docs/detail/parts.py
"$blender_python" -B docs/detail/blocks.py
"$godot" --headless --path . --script res://docs/detail/parts.gd -- console clover
"$blender_python" -B docs/graphics/3.8.39/window_irons.py
"$godot" --headless --path . --script res://docs/graphics/3.8.39/pack_irons.gd
"$blender_python" -B docs/detail/surfaces.py
"$blender_python" -B docs/graphics/paving.py
"$godot" --windowed --resolution 432x270 --path . --script res://docs/surfaces/compile.gd -- --detail follicle twill touring limestone pinnae tar
"$godot" --path . --windowed --audio-driver Dummy --script res://docs/portraits/callers.gd
```

The original wheel and palm meshes remain in the Blender scenes for the gallery. Follow the [Street Details rebuild instructions](../overnight/README.md) for the current wheels and palms.

The cumulative materials file is the last bake, `.build-tools/detail/tiles/tar.blend`. Publish it as `Materials.blend` alongside `players/Leads.blend`, `pattern/Cotton.blend` and the two files in `parts/`. Check all five using `"$blender_python" -B docs/detail/verify.py "dist/Gas City - Blender Details/Source"`.

## Reproduce the checks

Run the headless `detail`, `principals`, `performers`, `photo`, `wardrobe`, `boarding` and city suites with the regular isolated test launcher. The `surfaces` and render suites use a live graphics device. Windows, outdoor lighting and the street remain dynamic under rain.

For the comparison, use separate project copies in `.build-tools/native/detail-control` and `.build-tools/native/qa`. Set window mode to 0 only in the test copies. The capture launchers expect each project’s user data inside its own `.build-tools/test-runs/` tree. Use `atelier-control` and `atelier-final` as the two disposable home directories, including a Library/Application Support folder. Set HOME and CFFIXED_USER_HOME for each child process, leaving the normal game profile alone.

- Use `--windowed --resolution 1600x900 --disable-vsync --script res://docs/detail/views.gd -- --skip-warmup all fit` for screenshots and save stdout as `details.txt`. The comparison can also capture only the named cameras in gallery.html with the additional `fit pair` switches.
- Use `--windowed --resolution 1600x900 --script res://docs/detail/measure.gd -- --benchmark 1440p`, then repeat with `900p`. Save stdout as `1440p.log` and `900p.log`. The control project selects actor 1 after loading the main scene so the benchmark cannot show the old tracksuit.
- Use `--windowed --resolution 1600x900 --disable-vsync --fixed-fps 30 --script res://docs/detail/views.gd -- --skip-warmup tracking` for the two walks. Encode `walk%03d.jpg` at 30 fps into `Sunset.mp4`. Run the movie pass separately from the benchmark.
- Use `python3 docs/detail/gallery.py tailored final fitted` to package the 3.5.4 shots from `tailored`, archived 3.5.2 benchmark results from `final` and previous 3.5.3 player shots from `fitted`.
