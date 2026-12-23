# After Hours 3.8.30 · graphics tests

## What the measurements show

The new skyline adds 21 to 47 visible draw calls per night view in the measured routes. Even at the radio mast, the largest change in visible geometry in these night flights was under 5%. The tank and industrial yard cost more. At the pier the median visible count rose from about 266,000 to 350,000 triangles. [Dedicated shadow meshes](README.md#directional-shadows-at-the-waterfront) reduce the cost of the new artwork in all seven fixed-camera comparisons.

The slowest part of the release flight was the first second over the island. It dipped below 11 FPS in both runs. Averages alone hide that hitch. The Windows VM also stalled during the live traffic test. Those are the two places to investigate before another recording session.

## Moving cameras on Metal

Apple M5 Max, Godot 4.7.2, 2560 × 1440, High + RT, VSync off. The [route script](../waterfront.md) uses each exported game pack with the matching editor binary. Each trial includes a drive over the jump. Both final runs passed the landing and destruction checks.

| Camera | 3.8.29 FPS range | 3.8.30 FPS range | 3.8.30 p95 ms | 3.8.30 1% low FPS | Visible draws in 3.8.29 → 3.8.30 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Island at night | 42–110 | 46–47 | 56.2 | 6.8 | 1,323 → 1,360 |
| Bridge at night | 58–117 | 59.8–60.4 | 30.7 | 27.3 | 793 → 840 |
| Avenue at night | 66–129 | 62–63 | 29.2 | 28.5 | 619 → 640 |
| Radio mast | 85–178 | 80–85 | 22.1 | 33.2 | 216 → 254 |
| Tank in daylight | 65–148 | 48–54 | 30.4 | 19.9 | 131 → 186 |

The ranges show individual run averages. The other columns show medians across runs. See the [three baseline runs](previous-routes.txt) and [two release runs](release-routes.txt) for figures to two decimal places.

Background load changed substantially during this session. The Mac also ran Windows through Parallels, with about 5 GB of swap in use during spot checks. The earlier version alone varied from 65 to 148 FPS at the pier. This variability prevents a reliable estimate of the frame rate cost of the new art. The geometry counts and repeat comparisons at fixed viewpoints provide more useful evidence about individual changes.

## Release launchers

The built-in Gust Avenue test drives the same six-second camera path with traffic and pedestrians in each weather condition. VSync is on. The Mac uses Metal at a 2560 × 1440 render target. The Windows x64 game uses OpenGL 3.3 through Parallels at 3024 × 1701. The machines share an Apple M5 Max.

| Run | Daylight FPS | Sunset FPS | Rain at night FPS |
| --- | ---: | ---: | ---: |
| [Mac, fresh profile](mac-cold.txt) | 32.9 | 30.4 | 25.6 |
| [Mac, copied shader cache](mac-warm.txt) | 29.0 | 37.7 | 39.9 |
| [Mac, Windows game closed](mac-solo.txt) | 23.2 | 34.4 | 33.9 |
| [Windows 11 VM, both games running](windows-vm.txt) | 7.0 | 1.4 | 10.3 |
| [Windows 11 VM, Mac game closed](windows-solo.txt) | 6.9 | 9.4 | 11.0 |

The first Windows test overlapped Mac rendering and shader compilation. In the worst six-second segment the VM produced only ten samples. The repeat run with the Mac game closed still showed severe stutter in all three conditions. Closing the Mac game alone did not solve the problem. These measurements apply to this VM and shared-folder installation. Native Windows performance remains untested. The VM stayed running, with no changes to its configuration or the user’s game settings.

## Package and visual checks

The Mac signature passed deep, strict verification. All 132 entries in the local distribution manifest passed. The ZIP was unpacked in memory and compared byte for byte with the executable, game pack and both credit files. The Mac and Windows packs each have 8,270 entries. Only the project configuration differs. Both exclude development tests and notes.

The [tank](../index.html#pier-hero) and [night skyline](../index.html#night-raked) comparisons use the release game packs on Mac. The Windows checks included the OpenGL [freight lettering](../../../tests/freight_render.gd), [pier fittings](../../../tests/pier_apron.gd), [skyline materials](../../../tests/skyline_render.gd) and a mission camera run.
