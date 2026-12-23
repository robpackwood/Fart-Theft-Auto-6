# Gas City · Street Light

[Launch After Hours 3.6.0](../../dist/Gas%20City%20-%20Metal%20HD%208.2.app) · [Compare with 3.5.4](../../dist/Gas%20City%20-%20Street%20Light/index.html) · [Watch the walk cycles](../../dist/Gas%20City%20-%20Street%20Light/Stride.mp4)

## On the Mac

Start with **High** and **Auto**. Fullscreen Metal can allocate a 3840 × 2160 drawable even when launched with a smaller requested window. Auto now fits the initial 3D image into a 1440-line and 3,686,400-pixel budget. It uses the existing spatial upscaler on a larger output and can lower resolution further if frame times stay high. The interface still uses the display resolution. High with Fixed restores native resolution. Lowering the resolution of the actual window to 2560 × 1440 avoids the cost of enlarging the 3D scene. The quality preset, frame limit, player selection and story saves keep their existing formats.

Press **I** to see the live frame time. On foot, **P** enters Photo Mode and **B** brings up the two-player pose where there is room. **F1** or **⌘⇧N** captures a local note. **Shift+F1** opens Controls.

## In the game

- The head pipeline fits the neutral mesh and expression keys in the same space. Changes include cheek and jaw profiles, the eyelids and nose, swept hair, the long side part and tapered ends. The close groom uses 2,408 and 2,457 guides for The Finger and Heartbreaker respectively. The radio portraits use the same revised heads.
- The walking pose transfers more of the captured shoulder roll. The clearance solver tests the palm against both the rotating thigh and the upper body. The jersey folds under a turning shoulder and a rising hip. A separate crease travels along each loose cuff. These effects use the existing springs and [licensed motion clips](../motion/README.md).
- The light response changes with cloud cover, evening and rain. High uses four blended shadow cascades, allocating the first to approximately the nearest ten metres. Multisampling and FXAA work together on Forward+. The renderer keeps full-resolution contact occlusion and shortens the range of indirect light filtering.
- Building materials vary along the brick beds. Additional ironwork is instanced in upper window openings. The road blends a rotated patch of aggregate with its corresponding reoriented normal, while the sidewalk shows different pours and mineral deposits. Wind, backlight and aging foliage vary across the canopy. Puddle impacts have two wave directions, different speeds and a softer crest.
- The sedan has revised paint, wheel hardware, a backlit center display and instrument details. The map on the console is a static insert. The new meshes and shaders reuse the [existing licensed library](../../assets/ART-CREDITS.txt).

## Reproduction

Use the [Blender and Godot build steps](../detail/README.md) with the current generators. The modified sources are in [players.py](../detail/players.py), [blocks.py](../detail/blocks.py) and [parts.py](../detail/parts.py). Reopen the five distributed Blender scenes with the local Blender Python runtime and run `docs/detail/verify.py "dist/Gas City - Street Light/Blender" --iron` for the mesh, key and packed-image checks.

Use a frozen 3.5.4 project and the current tree as separate QA projects under `.build-tools/cinema/control` and `.build-tools/cinema/current`. Both must include the imported resources and the same capture scripts. Set the QA window mode to windowed. For each invocation create a distinct profile with its own `Library/Application Support` under that project's `.build-tools/test-runs/<tag>`. Set both HOME and CFFIXED_USER_HOME to that profile. Retain stdout and stderr as `results.txt`. All tests must finish without script or shader errors. The comparison uses these runs.

| Project tags | Script | Extra engine switches | After the argument separator |
| --- | --- | --- | --- |
| before, final | docs/cinema/views.gd | --windowed --resolution 2560x1440 --disable-vsync | --skip-warmup all fit |
| live | docs/cinema/play.gd | --windowed --resolution 2560x1440 --disable-vsync --fixed-fps 60 | --skip-warmup |
| motion | docs/cinema/views.gd | --windowed --resolution 1600x900 --disable-vsync --fixed-fps 30 | --skip-warmup tracking |
| baseline, perf2 or atlas, confirm | docs/detail/measure.gd | --windowed --resolution 2560x1440 | --skip-warmup --benchmark 1440p |

The first two rows run for both projects. Only the new project needs the motion run. Encode the 300 walk frames at 30 fps as H.264 with a 4:2:0 pixel format in `dist/Gas City - Street Light/Stride.mp4`. For the fullscreen strip run the installed Metal executable with `-- --skip-warmup --benchmark --captures`, directing HOME and CFFIXED_USER_HOME to `.build-tools/test-runs/cinema-display` under the project and the engine log to `app.log` inside that profile. This strip expects a 3840 × 2160 display. Then run `python3 docs/cinema/showcase.py baseline,perf2 atlas,confirm`. The script copies the original 2560 × 1440 PNGs without editing them. The gallery also reuses the Cotton and Materials scenes from the 3.5.4 source folder. Use `swift docs/cinema/verify.swift` to exercise the local page in WebKit.

The 51 pairs include three free-roam views taken with the normal camera, a fixed sequence of key inputs and the HUD enabled. Other cameras and expressions are staged in Godot. The tracking clip uses the animated models and a moving camera. Rain and idle motion may differ between captures. The original title image is an illustration. The real-time heads, strand geometry and garment simulation still have visible limits in close-up.

## Performance

Results below are the medians of two native runs on the Apple M5 Max. Both use Godot 4.7.2, Metal Forward+, High with shader-based building reflections, VSync on and no explicit frame limit. Each route measures six seconds per lighting condition after warm-up. Use the gallery to inspect all individual runs, including frame times and 1% lows.

| Native 2560 × 1440 | 3.5.4 FPS | 3.6.0 FPS |
| --- | ---: | ---: |
| Daylight | 76.1 | 72.7 |
| Sunset | 62.2 | 62.4 |
| Rain at night | 61.8 | 57.9 |

The unchanged build ranged from 68.7 to 83.5 FPS in daylight. That variability limits conclusions about small changes. Neither version maintained a 60 FPS minimum.

### Installed build

The [release report](../../dist/Gas%20City%20-%20Street%20Light/Fullscreen/Report.txt) records a separate run on the same Mac in fullscreen. The verified output was 3840 × 2160 with a 2560 × 1440 scene. The initial uncapped-resolution test rendered all 8.29 million pixels and dropped below 30 FPS. The Auto preset now starts at 3.69 million pixels on that display.

| Condition | Average FPS | 1% low FPS | p95 frame time |
| --- | ---: | ---: | ---: |
| Daylight | 66.4 | 57.5 | 16.61 ms |
| Sunset | 60.9 | 54.2 | 17.71 ms |
| Rain at night | 58.5 | 52.8 | 18.31 ms |

Build 19 passed local code signature verification and the installed F1, Escape, Command-Shift-N, screenshot and note checks in a disposable profile. It is locally signed for testing on this Mac. Apple notarization is disabled in the export preset.
