# After Hours 3.8.42 Beta · Build 65

[Compare the scenes](../index.html#65-slider-crossing) · [Graphics notes](README.md) · [Frame times](desktop.csv) · [Run from source](../../../README.md)

![Gust Avenue from the packaged Mac game during the day, at sunset and in rain at night](gust-avenue.jpg)

## What to try first

- **The Finger** — Start on foot and press **P**, then **C**. Use **Q** or **E** to change expressions, **L** to change the lens and **H** to hide the guides. **K** sets golden hour, **N** switches day and night and **R** toggles rain. Press **P** to go back.
- **BEAN-01** — Brake near a wet crosswalk. Check the red lamps, the edge of the rear glass and the paint around the license plate. Watch where the reflections meet the wheels.
- **Downtown** — Look up over the roof extensions. Watch the crane hooks move and the offices light up a few rooms at a time before 7 pm. Take the elevated train across town to check the rails in motion.

![The Finger in the two release packs in daylight, at sunset and in night rain](photo.jpg)

The [photo test](photo.gd) started a fresh story with The Finger, switched to the telephoto lens and exercised the expression, time and rain controls. These are crops of the exported game at 1920 × 1080. The Mac pack in Metal is above and the Windows pack in Compatibility is below. The second row has less light on the edges of the hair at night.

## Picking a preset on Mac

Start with **High** and **Auto**. Auto keeps the 3D view within a 2560 × 1440 pixel budget on larger displays and can step down to keep up with the scene. The interface scales separately. **Fixed** with High lets the 3D view fill the native resolution. That costs more on a large display.

Try **Balanced** if busy streets feel uneven. On Metal, press **Q** at the title menu to switch between High and Balanced. The latter starts with a smaller 3D view and reduces shadows, reflections and anti-aliasing. **Shift+B** at the menu runs the street benchmark. **I** toggles live statistics.

![High at left and Balanced at right, showing the laundromat and the blue car](presets.jpg)

Look at the ring on the **SPIN** sign and the railing behind it. High, on the left, keeps the small curves and diagonals smoother. Balanced, on the right, picks up brighter reflections in the rear panel and the road but loses some detail in the rain. These are matching crops at the original pixel size.

## Gust Avenue benchmark

Each value below is the median of three runs of the Mac apps on this Apple M5 Max, macOS 27.3.0, Godot 4.7.2 and Metal. The versions took turns on High. The tests used a 2560 × 1440 window, VSync on, the in-game frame limit off and a separate test profile for each run with a shader cache from the corresponding preparation run. High rendered at 2560 × 1440 with ray tracing for island building proxies. Balanced rendered at 1997 × 1123 with those rays off.

Each camera pass takes six timed seconds after at least 1.5 seconds of warmup. These runs used `--benchmark --captures`, which bypasses the normal startup camera sweep. The camera follows the same path each time with live traffic. Image readback occurs before timing. Lower frame times are better. The 1% low converts the average duration of the slowest 1% of frames to FPS.

| Build and preset | Gust Avenue | Average FPS | 95th percentile | 1% low FPS |
| --- | --- | ---: | ---: | ---: |
| 3.8.41 High | Daylight | 64.3 | 17.29 ms | 54.7 |
| 3.8.41 High | Sunset | 62.0 | 17.94 ms | 53.4 |
| 3.8.41 High | Rain at night | 63.3 | 17.17 ms | 55.8 |
| 3.8.42 High | Daylight | 60.2 | 20.45 ms | 45.8 |
| 3.8.42 High | Sunset | 61.4 | 18.29 ms | 51.4 |
| 3.8.42 High | Rain at night | 58.9 | 18.19 ms | 51.4 |
| 3.8.42 Balanced | Daylight | 115.4 | 9.72 ms | 94.6 |
| 3.8.42 Balanced | Sunset | 114.8 | 9.76 ms | 64.4 |
| 3.8.42 Balanced | Rain at night | 90.3 | 15.71 ms | 59.4 |

On High, the beta’s median FPS fell 6.4% in daylight, 1.0% at sunset and 7.0% in rainy night driving relative to 3.8.41. Both versions slowed across the trials. Daylight ranged from 59.6 to 77.1 FPS in 3.8.41 and from 54.2 to 66.2 in the beta. The spread is larger than the gap between medians. These runs show the cost of each build on this Mac during testing. They cannot isolate the cost of a single graphics effect.

The three Balanced trials followed the High runs. Their medians were 115.4 FPS in daylight, 114.8 at sunset and 90.3 in rain. The lower 3D resolution and lighting changes leave more room for traffic. High remains the default for detail.

The first launch from the Mac ZIP used a fresh profile with other test jobs active. It showed much longer pauses, including a 1% low of 3.9 FPS in daylight. The timed runs above used prepared caches with the other test jobs stopped.

## Four minutes through town in night rain

The [endurance test](../../../tests/endurance.gd) drove the same two-minute route twice at 2560 × 1440, with a 60 FPS cap and 3D scale 1.0. This was the development build with per-frame timing enabled and the headless test suite running alongside it. The test moves the camera and car along a fixed path. Its results are separate from the short release-pack benchmark.

| Lap | Average FPS | Median frame | 95th percentile | Slowest frame | Frames over 50 ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| First | 55.29 | 16.68 ms | 27.99 ms | 1174.84 ms | 62 |
| Second | 52.84 | 18.59 ms | 23.57 ms | 55.87 ms | 3 |

The largest pause was on entry to the route. Another took 824 ms during the first few seconds. Both laps completed with stable vehicle and pedestrian counts and zero orphaned nodes in the periodic samples. First visits to busy areas can still hitch. A smooth second lap is no guarantee of 60 FPS.

## Continuing a game from 3.8.41

![A restored Battle of the Buns checkpoint with Metal on the left and Compatibility on the right](continue.jpg)

The [save check](continue.gd) wrote a separate test save in each previous desktop pack. It finished Wind Advisory in 73.6 seconds, spent part of the reward and saved at step three of Battle of the Buns. Both beta packs selected **Continue** and resumed Park & Toot with Heartbreaker wearing her aviators, $935, the upgrade, the item and the best time intact. Neither needed the backup save.

To repeat the check use a fresh home directory under `.build-tools/test-runs/` for each pair. Pass the absolute path to the script with Godot's `--script` and the release PCK with `--main-pack`. On macOS set both `HOME` and `CFFIXED_USER_HOME` to the test home. Run the old pack with `--headless -- --seed-previous`, then the beta with a graphical window and `-- --skip-warmup`. Keep the same test home between those two runs.

## Release checks

All 119 headless tests passed, along with 42 graphical tests in Forward+ and 42 in Compatibility. Additional Metal checks covered the presentation rate of a simple window and the placement and operation of traffic lights. The graphical runs used this Mac. The [test launcher](../../../Test-GasCity.ps1) creates disposable profiles. From PowerShell, run each of these separately.

```powershell
./Test-GasCity.ps1
./Test-GasCity.ps1 -CheckGraphics forward_plus
./Test-GasCity.ps1 -CheckGraphics gl_compatibility
./Test-GasCity.ps1 -CheckJunctions
./Test-GasCity.ps1 -CheckPresentation
```

If Godot is installed outside the project's build tools, pass the path to its executable with `-GodotExe`.

The clean Godot 4.7.2 import preserved all 716 script and shader IDs. The Mac and Windows release packs contained the same 8,569 entries. A clean export of commit `84c6172` matched 8,565 entries byte for byte, including `project.binary`. Godot assigned new internal IDs to the opening, main scene, sedan and pedestrian. Their 328 nodes, resources and references matched after accounting for those IDs.

To repeat that last comparison, run [dump_scenes.gd](dump_scenes.gd) as an external script against each pack. Use one disposable test profile as described above, passing `-- ship` for the distributed pack and `-- git` for the clean export. Run `python3 docs/graphics/3.8.42/compare_scenes.py PATH` with the folder containing the eight `.tscn` dumps as `PATH`. The [comparison](compare_scenes.py) follows the resource references by declaration order and checks all other text, including mesh buffers. Use this only to diagnose clean imports. The two desktop releases must still match directly.

The [pack checker](../3.8.33/verify_release.py) reads the bundled game data, build number, version and beta label. With both ZIPs and their unpacked games in `dist`, run these from the project root on a Mac.

```sh
python3 docs/graphics/3.8.33/verify_release.py --version 3.8.42 --both-zips
codesign --verify --deep --strict "dist/Gas City - Metal HD 8.2.app"
(cd dist && shasum -a 256 -c GasCity-3.8.42-Beta-SHA256.txt)
```

The extracted Mac app ran all three views at the top of this page with a new profile. The app has an ad hoc signature and no Apple notarization. macOS may prompt or block a downloaded copy. The native launch check was on Apple silicon.

The Windows ZIP contains the x64 executable, pack and credits. Its game data ran under Godot's Compatibility renderer on this Mac. Windows startup, drivers and controller support still need a native PC check.

The embedded film is the two-minute cut from build 64. The Metal playback test on the Mac release data reached the end at 120.06 seconds and restored the menu. Both packs passed the playback control, caption, early exit and story-state checks. Automated playback used the dummy audio driver.
