# After Hours 3.8.39 · desktop results

[Compare the artwork](../index.html#62-arcade) · [Graphics notes](README.md) · [All High measurements](desktop.csv)

## What to expect at 1440p

Start with **Settings → Performance → Graphics → High** to see the detailed road surfaces and reflections. Leave **3D Quality** on **Auto** for normal play. Try **Balanced** if you want more headroom and can accept softer surfaces. Press **I** to check the actual frame time. The tests below used a fixed render scale.

On the M5 Max, **High + RT** at full scale missed a steady 60 FPS. Daylight had the largest drops. The first daylight run averaged 73.3 FPS, yet the slowest 1% of frames took about 135 ms each on average.

## Gust Avenue

We ran the two Mac apps on the same M5 Max with macOS 27.3 and Godot 4.7.2, using Forward+ on Metal. Each launch had a fresh profile. Both the window and the rendered scene measured 2560 × 1440. VSync was on, with no game frame limit. RT here means the island shader tracing building proxies.

The [benchmark](../../../scripts/render_report.gd) moves the camera past live traffic and walkers. Each scene has at least 1.5 seconds of warm-up and six seconds of measurement. The command-line benchmark bypasses the usual street preload and holds resolution constant. Frame intervals include waits for the display.

| Scene | Version | FPS | Average ms | p95 ms | 1% low FPS |
| --- | --- | ---: | ---: | ---: | ---: |
| Day | 3.8.38 | 68.1 | 14.69 | 25.12 | 32.0 |
| Day | 3.8.39 | 52.6 | 19.01 | 29.46 | 13.3 |
| Sunset | 3.8.38 | 61.1 | 16.36 | 17.73 | 53.4 |
| Sunset | 3.8.39 | 52.3 | 19.14 | 21.61 | 36.7 |
| Rain at night | 3.8.38 | 55.5 | 18.01 | 19.89 | 47.0 |
| Rain at night | 3.8.39 | 53.6 | 18.66 | 21.22 | 42.0 |

Each cell is the median of that metric across trials A–C. The [CSV](desktop.csv) preserves launch order. The p95 column gives the time within which 95% of frames finished. The 1% low is 1,000 divided by the average duration of the slowest 1% of frames in milliseconds. At 60 FPS, the budget is 16.67 ms.

There was substantial variation on both builds. Daylight ranged from 54.3 to 80.2 FPS on 3.8.38 and from 47.7 to 73.3 on 3.8.39. System load changed during the tests. A fourth pair, kept separate as trial D, ran 3.8.38 first. It averaged 54.7, 55.4 and 57.0 FPS in scene order. Version 3.8.39 followed at 50.9, 51.3 and 52.8. The initial medians and trial D favor the previous build. They cannot isolate the cost of any one effect.

For an isolated example, the [gas rendering test](README.md#gas-in-three-dimensions) alternated visible and hidden effects on the same route. Five overlapping releases added a median 1.22–1.41 ms over the hidden controls in two runs.

## Balanced on 3.8.39

Three further [Balanced runs](balanced.csv) used the same street, timings and output window. The game rendered 1997 × 1123 internally, used FSR to upscale and disabled ray tracing. These runs took place after the High series under different system load. The table reports medians.

| Scene | FPS | Average ms | p95 ms | 1% low FPS |
| --- | ---: | ---: | ---: | ---: |
| Day | 119.5 | 8.37 | 9.31 | 78.2 |
| Sunset | 120.0 | 8.33 | 9.29 | 99.0 |
| Rain at night | 92.4 | 10.82 | 15.60 | 59.2 |

The first daylight pass averaged 64.1 FPS with a 1% low of 2.7 FPS. A lower render scale did not prevent early hitches.

Immediately after the Balanced runs, a separate High check (trial E) on 3.8.39 recorded 75.2 FPS in daylight, 67.2 at sunset and 65.6 in night rain. The 3.8.38 check followed at 59.5 FPS in daylight, 60.7 at sunset and 60.4 in night rain. These extra runs are excluded from the initial medians. System load varied, so a single peak is a poor predictor of an entire drive.

## Driving through night rain

The [endurance test](../../../tests/endurance.gd) warms up the streets, then moves a car through traffic at 43 m/s past the coast and into town. The test includes collisions, spray and repeated gas releases. Each lap lasts 120 simulated seconds. The output was 2560 × 1440 with a 60 FPS cap. The test driver also logged the window size, focus and quality settings every 12 seconds.

| Preset | Render scale | Lap 1 FPS | Lap 2 FPS | Samples with p95 above 25 ms | Worst sample p95 |
| --- | ---: | ---: | ---: | ---: | ---: |
| High | 100% | 50.55 | 48.55 | 16 of 20 | 71.58 ms |
| Balanced | 78% | 44.51 | 45.27 | 18 of 20 | 75.96 ms |

All four laps passed the stability checks. Each [12-second sample](drive.csv) records elapsed time inside the scripted update separately from the interval between frames. The update p95 stayed at or below 4.90 ms even during long frame intervals. A profiler would be needed to distinguish rendering, scheduling and display waits.

The windows ran in the background. High had Auto enabled, but the [frame pacing controller](../../../scripts/frame_pacing.gd) suspends adaptation without focus. All 20 High samples stayed at full scale. Balanced ran with Fixed. These runs leave performance with a focused window and Auto unmeasured. High ran first and each preset had one two-lap drive. Both exhibited stutter, and the sample is too small to rank the presets reliably.

## Release checks

- All 119 gameplay suites passed. The settings and coastal traffic tests were rerun after fixing a texture-loading warning and a shutdown warning in the tests.
- All 39 graphics suites passed on Metal Forward+ and again on OpenGL Compatibility. These checks use small render targets. The timing tables above come from separate 1440p runs.
- Both exported game packs passed **Wind Advisory**, **Pest in Peace** and **Dead Air** previews at 2560 × 1440. The Windows pack ran in Godot on macOS using Compatibility. The Windows VM stayed off, so native Windows execution and performance remain unverified.
- The Mac app passed strict code signature verification. The [release verifier](../3.8.33/verify_release.py) checked 8,561 files in each pack, matched game content across platforms and compared the Windows ZIP against its extracted files.
- Blender opened 68 source libraries with 11,351 objects, including 11,113 mesh objects. The offline gallery was checked at desktop and phone widths.

## Repeating the checks

Use PowerShell from the repository root. Supply `-GodotExe` with your local Godot 4.7.2 path if it differs from the [script defaults](../../../Test-GasCity.ps1). The test script creates separate profiles.

```powershell
pwsh -NoProfile -File ./Test-GasCity.ps1
pwsh -NoProfile -File ./Test-GasCity.ps1 -CheckGraphics forward_plus
pwsh -NoProfile -File ./Test-GasCity.ps1 -CheckGraphics gl_compatibility
pwsh -NoProfile -File ./Test-GasCity.ps1 -DriveLaps 2
python3 docs/graphics/3.8.33/verify_release.py --version 3.8.39
```

The verifier needs both local exports and the ZIP in `dist/`. The default lap check uses an 800 × 450 window. To repeat the 1440p drive on a Mac, run this after importing the project. Change `balanced=false` to `balanced=true` for the second preset. The example fixes the render scale so focusing the window cannot change it.

```sh
(
  mkdir -p .build-tools/test-runs || exit 1
  profile=$(mktemp -d "$PWD/.build-tools/test-runs/drive.XXXXXX") || exit 1
  saves="$profile/Library/Application Support/Godot/app_userdata/Gas City"
  mkdir -p "$saves" || exit 1
  printf '[graphics]\nbalanced=false\nauto_scale=false\n' > "$saves/graphics.cfg"
  export HOME="$profile" CFFIXED_USER_HOME="$profile"
  ".build-tools/native/Godot.app/Contents/MacOS/Godot" \
    --path "$PWD" --windowed --resolution 2560x1440 --audio-driver Dummy \
    --rendering-method forward_plus --max-fps 60 --quit-after 20000 \
    --script res://tests/endurance.gd -- --laps=2 --drive-windowed
)
```

For a fresh Gust Avenue report, run the following in a macOS shell from the repository root. The subshell keeps your saves and graphics settings separate. The app writes `render-report.txt` and three screenshots under the printed temporary directory. For Balanced, add the `saves`, `mkdir -p "$saves"` and `printf` lines from the drive test after creating the profile, with `balanced=true`.

```sh
(
  profile=$(mktemp -d) || exit 1
  mkdir -p "$profile/Library/Application Support" || exit 1
  echo "$profile"
  export HOME="$profile" CFFIXED_USER_HOME="$profile"
  "dist/Gas City - Metal HD 8.2.app/Contents/MacOS/Gas City" \
    --windowed --resolution 2560x1440 --audio-driver Dummy \
    --quit-after 18000 --log-file "$profile/engine.log" -- --benchmark --captures
)
```
