# Gas City · After Hours 3.8.33

**Build 56** brings together two stages of the same graphics round. The first set of models and captures lives under `3.8.32`. This directory holds the final driving, pedestrian, passenger and street changes.

[Open the local gallery](../index.html) · [Compare stills on GitHub](gallery.md) · [How to run the tests](testing.md) · [Source and controls](../../../README.md)

| [BEAN-01 in rain](../index.html#chase-rain) | [Night offices](../index.html#night-block) |
| --- | --- |
| ![Chase camera after a wet turn](chase-rain.jpg) | ![Rooftops and lit offices](../3.8.32/night-block.jpg) |

## A short test drive

Start Free Roam and get in the blue car with **E** or **Triangle**. BEAN-01 is yours, starts empty and attracts no police for boarding it. Drive a couple of blocks, turn across an intersection, brake for a light and back away from a curb. Watch where the camera looks and how the tires follow the ground. At night, compare the brake lights against the wet street.

On foot, look for a pedestrian crossing on green near the plaza. Order a snack at a sidewalk stand with room in your gas tank. The vendor looks up and hands over a carton. In the Classic Run, [Dutch Oven](../3.8.32/pickup.md) starts its cabin challenge after the passenger reaches your car at the marked curb. [Barry’s rear-seat camera](booking.md) belongs to a separate job.

## Eight changes

| Area | Where to look | Models, comparisons and tests |
| --- | --- | --- |
| 1. Police vehicles | The cruiser, utility and interceptor each have their own body, lighting, door assemblies and interior. | [Motor pool](../3.8.32/patrol.md) · [Garage exit](departure.md) · [Pursuit spacing](../3.8.32/convoy.md) |
| 2. Street surfaces | Look for sealed cuts around manholes, aggregate under worn paint and two tracks through a braking turn. | [Pavement and tread prints](../3.8.32/paving.md) |
| 3. Traffic and occupants | Turn the wheel and inspect the cabin, mirrors, trim, lettering and tire sidewalls. Watch a driver glance into a bend. | [Interiors](../3.8.32/cabins.md) · [Body panels](../3.8.32/pressings.md) · [Optics](../3.8.32/optics.md) · [Mirrors](../3.8.32/rearview.md) · [Plates](registration.md) · [Rims](../3.8.32/castings.md) |
| 4. Suspension and collisions | All 15 designs have individual load and travel settings. A hit can fold the metal around a lamp or expose the underbody. | [Suspension](../3.8.32/ride.md) · [Wheel clearance](../3.8.32/wheel_travel.md) · [Traffic](../3.8.32/traffic_ride.md) · [Tire flex](../3.8.32/tread.md) · [Impacts](../3.8.32/bumper.md) · [Rollovers](../3.8.32/roll.md) · [Underbody](../3.8.32/underbody.md) · [Dents](../3.8.32/creases.md) |
| 5. Night skyline | Watch the furniture move against the back walls through a row of windows. Look up for new roof assemblies on 40 towers. | [Reflections](../3.8.32/reflections.md) · [Staff](../3.8.32/staff.md) · [16 interiors](../3.8.32/suites.md) · [Rooftops](../3.8.32/roofs.md) |
| 6. Light and motion | Headlights cast through mist. Each lamp has a separate reflection. Exhaust follows the outlets and water follows the wheels. | [Beams](../3.8.32/beams.md) · [Wet roads](../3.8.32/returns.md) · [Lamp damage](../3.8.32/circuits.md) · [Exhaust](../3.8.32/manifold.md) · [Wipers](../3.8.32/wipers.md) · [Spray](../3.8.32/sidespray.md) · [Spoke blur](../3.8.32/shutter.md) |
| 7. Intersections and sidewalks | Drivers pass under 100 signal heads at 25 junctions. Pedestrians check traffic before crossing. Six clerks work at 25 street kitchens. | [Crossings](crossings.md) · [Carts](kitchens.md) · [Counter service](service.md) |
| 8. Driving camera | The close view sits 3.17 m nearer at cruise and follows the turn. Replaying the same path at 30 and 120 Hz reduced the largest camera position difference from 306 mm to 2.1 mm. | [Replay and measurements](chase.md) |

### People up close

The seated rigs use [fitted arms and hands](../3.8.32/drivers.md), [clothing and belts](../3.8.32/commuters.md) and [directional gaze](../3.8.32/attention.md). Close-up comparisons cover [skin and neck transitions](../3.8.32/skin.md), [eye contact and expressions](../3.8.32/gaze.md), [light under hair](../3.8.32/hairshade.md) and [hairlines](../3.8.32/partings.md).

### Rendering and verification

The [material storage fix](../3.8.32/compatibility.md) keeps the OpenGL path within the driver’s uniform limits. Metal retains native instance uniforms. The [test runner](testing.md) uses disposable profiles. The game uses the included exported resources. [Editable Blender sources](../sources/) are available for rebuilding the artwork.

## Build 56 checks

| macOS · Metal Forward+ | Windows · OpenGL Compatibility |
| --- | --- |
| ![BEAN-01 and a passing car in the rain on Metal](release-mac.jpg) | ![BEAN-01 at the same junction with a passing SUV on OpenGL](release-win.jpg) |

Both captures come from the packaged game on Gust Avenue. The benchmark changes the time of day and weather while traffic and pedestrians keep moving. The images above are scaled down from 3840 × 2160.

- The [test runner](testing.md) passed 110 of 110 headless cases, 25 of 25 Metal graphics checks and 25 of 25 OpenGL graphics checks on Mac.
- The Windows x64 game ran from the extracted ZIP under Windows 11 ARM in Parallels. It completed daylight, sunset and rainy night with OpenGL 3.3 and exited successfully. The VM rendered at 3840 × 2160. It ran slowly and the quick test samples only six frames per scene. Native Windows performance remains unmeasured.
- Both game packs passed the file checks for all 8,347 entries. Game assets and compiled scripts match across platforms. The project settings differ by export target. The four files in the Windows ZIP match the unpacked distribution byte for byte.

To check local exports in `dist`, run [verify_release.py](verify_release.py) from the project root with Python 3.9 or newer. These checks use the Godot 4.7.2 file format and the game’s own build identifiers.

```sh
python3 docs/graphics/3.8.33/verify_release.py
```

### Mac performance

Each row reports one Gust Avenue run in frames per second. Both packages used the same Apple M5 Max with Metal Forward+, High + RT, VSync on and a 2560 × 1440 scene rendered to 3840 × 2160. Each scene has at least 1.5 seconds of warm-up followed by six seconds of measurement. The Windows VM remained running. Build 55 already included much of this round’s graphics work.

The first four runs used fresh profiles with captures during warm-up. The last four reused each build’s shader cache with captures off. For those runs, CPU idle is the mean of the host’s `iostat` readings over the last 22.5 seconds before the report was written. It describes the whole Mac and cannot isolate GPU load or the game’s thread timings.

| Build in run order | Daylight | Sunset | Rain at night | CPU idle |
| --- | ---: | ---: | ---: | ---: |
| 55 | 73.6 | 71.9 | 71.7 | — |
| 56 | 57.3 | 58.6 | 54.9 | — |
| 56 | 73.8 | 50.6 | 51.9 | — |
| 55 | 48.9 | 50.6 | 48.7 | — |
| 56 | 41.1 | 45.4 | 44.4 | 79% |
| 55 | 42.4 | 43.5 | 41.3 | 83% |
| 55 | 52.9 | 40.9 | 41.4 | 92% |
| 56 | 42.4 | 43.2 | 43.8 | 74% |

Averaging the 12 scene results per build gives **50.6 FPS for build 56** and **52.3 FPS for build 55**. Both ranged from about 41 to 74 FPS. The variation between runs makes the cost of the changes hard to separate from conditions on this Mac. To compare on another machine, use **Shift+B** on the title screen and keep display settings and background work consistent across runs.
