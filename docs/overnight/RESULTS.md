# Gas City 3.8.18 · Street Details

[Play the Mac build](../../dist/Gas%20City%20-%20Metal%20HD%208.2.app) · [Compare the graphics](../../dist/Gas%20City%20-%20Street%20Details/index.html) · [Watch The Final Cut on iPhone](../../dist/Gas%20City%20-%20The%20Final%20Cut%20-%20iPhone.mp4)

## What to look for

Start on [Gust Avenue](../../dist/Gas%20City%20-%20Street%20Details/index.html#avenuewalk). Drag the divider and watch the grates, painted curbs, palm fronds, shop glass and blue sedan. **Full size** opens a 2560 × 1440 frame. These are captures from the game. The original is 3.8.0, and the gallery also includes views captured as each upgrade landed.

| Where to look | Changes |
| --- | --- |
| [Vortex V12 in the rain](../../dist/Gas%20City%20-%20Street%20Details/index.html#stormnose02) | All 11 vehicle types gained new wheel assemblies, optics or body fittings. The V12 has a continuous running light around the bumper. |
| [Outer districts](../../dist/Gas%20City%20-%20Street%20Details/index.html#site07bay) | New wall materials, recessed frames and roof edges across 1,834 buildings. The residential pass covers 220 houses. |
| [Gust Avenue at sunset](../../dist/Gas%20City%20-%20Street%20Details/index.html#avenuegoldhigh) | Eight baked shop interiors, animated fittings, 29 restaurant exteriors, redesigned lighting, traffic signals and wind-responsive trees. |
| [Windward](../../dist/Gas%20City%20-%20Street%20Details/index.html#windwardhead) | Both trains, ten stations, columns, sleepers and overhead spans. Watch the doors slide and the cab wipers run in the rain. |
| [Suspension bridge](../../dist/Gas%20City%20-%20Street%20Details/index.html#suspendapproach) and [river landings](../../dist/Gas%20City%20-%20Street%20Details/index.html#tenderhull) | Steel, stone and lighting on 17 bridges. Fourteen landings have moored boats that follow the water. |

The [offline gallery](../../dist/Gas%20City%20-%20Street%20Details/index.html) has 993 comparison pairs in 86 collections. [All 49 Blender scenes](../../dist/Gas%20City%20-%20Street%20Details/Source) opened with geometry and no unpacked dependencies. Blender and Cycles were used during development. The game loads prepared meshes and textures. [Rebuild instructions](README.md) include the caveat about regenerating bevel colors.

## What was checked

- Build 41 is locally signed for Apple silicon and Intel Macs. Tests ran on Apple silicon with isolated saves. Automatic resolution settings are unchanged.
- [Gameplay and rendering](Regression-3.8.18.txt) passed 90 of 92 headless suites on the full run and all 92 including focused reruns. Nine graphics suites plus a separate intersection test passed on Metal. The skyline rerun exited cleanly after the first process stalled on exit.
- Restored Flo’s extermination voicemail, adjusted the sprint arm swing and stopped title music before two geometry tests release their scenes.
- Verified the 1,986 gallery images and tested the offline interface in WebKit at desktop and phone widths.
- The [trailer](film/README.md) was captured earlier in the work and does not show every later graphics update. Its two-minute iPhone copy is 74.5 MB, down from 422.5 MB. It retains 1080p30 and the original stereo AAC track. Apple’s AVFoundation [decoded it completely](film/iPhone.txt) on the Mac. No physical iPhone was tested.

## Driving performance

The M5 Max ran each signed build twice at 2560 × 1440, High + RT, with VSync on. The table shows the mean of the two runs in each scene. The last column gives a sense of how uneven the slowest frames felt in the new build.

| Gust Avenue | 3.8.0 FPS | 3.8.18 FPS | 3.8.18 FPS in each run | 3.8.18 mean 1% low |
| --- | ---: | ---: | --- | ---: |
| Daylight | 66.3 | 63.7 | 44.1 and 83.3 | 40.0 |
| Sunset | 45.2 | 65.8 | 60.7 and 70.8 | 33.5 |
| Night rain | 61.5 | 44.0 | 41.6 and 46.5 | 27.0 |

Rain was the weakest condition on both updated runs. The next performance check should focus on the rainy drive. Daylight varied widely, even on the same build. These short [driving results](Paired-3.8.18.txt) include live traffic, VSync and system activity. They do not isolate the cost of each model.

## Fixed camera comparison

The [24-view comparison](Street-3.8.18.txt) uses the same eight camera positions in each lighting condition, the same traffic steps and two runs per build. The average of the frame-time medians fell from **19.48 to 18.11 ms** overall. Rain rose from **18.56 to 19.10 ms**. The timing difference varied between runs. Offscreen draws exclude presentation and most gameplay, so use the driving results above to judge play.

The updated views sent **21% fewer visible primitives** to the renderer with about **1.6% fewer draw calls**. Maximum reported texture memory rose from 3,698 to 3,901 MiB, and buffers rose from 486 to 545 MiB. These counters cover only the renderer.

In an additional [moving camera check](Route-3.8.18.txt) without display presentation, median rain draw calls rose from 1,051 to 1,109 even as rendered primitives dropped from 1.51 million to 1.16 million. The large rain slowdown from the signed driving test did not repeat here. These measurements do not establish one cause for the slower drive.
