# Gas City performance checks

## Street movement

Foot traffic uses a second 384 KiB static occupancy map with 42 cm
clearance. It covers both possible slide paths for a single step. Wider
actors use the car map or the full test. Both maps record new props and
keep conservative bits after a prop disappears. Cars can skip all bumper
tests only when the static map is clear and the swept bounds exclude every
other vehicle and pedestrian at their exact collision thresholds plus 1 cm.

Run `tests/broad_phase.gd` in an isolated Godot test profile to compare with
the full checks. 24,000 slides and 16,000 vehicle queries agreed, including
turns, mixed traffic, coast, bridges, oversized steps and dynamic props.

On an M5 Max, a local headless replay sampled every tenth step of a
2,400-step rainy endurance drive. Holding the inputs fixed, 24,673 walker
queries took a median 137.4 ms with the index disabled and 75.5 ms with
it enabled (three passes each, identical output vectors). This isolates
collision work and does not predict whole-frame speed.

## Startup

The splash screen transfers prefetched materials to the scene tree until
actor construction finishes. A trace of the Metal launch showed 39 portrait
resources (119.7 MiB on disk) being loaded again during setup. All 39 kept
their original instance IDs after the change. The two character selection
cards are still available on demand. Only GL queues its facade atlas.

Metal still prefetches in parallel. The compatibility path now yields between
batches on the main thread to avoid lock contention with GL texture uploads.
The 8 ms budget is checked between resources, so a single large load can
take longer. Run `tests/title_render.gd` with each graphics backend through
`Test-GasCity.ps1` to verify resource identity, release and the rendered UI.

## Menu rendering

The title covers the viewport, so suspend the 3D renderer while keeping
the full canvas animation, slideshow, settings and film. Resume 3D for the
street warmup, gameplay, diagnostics and scene teardown. The title only
releases a suspension it acquired.

In a fixed 2560 × 1440 menu view on the M5 Max, two 80-draw runs per state
with swapping disabled averaged 1.50 ms with just the camera mask and
0.24 ms with 3D suspended on Metal. OpenGL averaged 2.17 and 1.05 ms.
These are isolated draw times. The frame limiter is unchanged.
`title_render` checks the handoff on both backends. `render_report`
checks that the benchmark enters the street with rendering enabled.

## Hills

A 64 m grid stores the original ridge indices whose bounds intersect each
cell. Elevation and gradient still evaluate the same functions, in order.
No sampled height map or simplified mesh is used. The island suite checks
3,072 terrain points against full sums, including both sides of grid seams.

In three alternating runs over 200,000 seeded island positions, computing
height and the slope on raised terrain took a median 109.4 ms before and
76.8 ms after. The coastal drive suite also completed a full course.

## OpenGL vehicle materials

The vehicle factory declares the live controls for paint and lamp
materials. Keep the two update lists in actor_art.gd in sync with new
animated controls. The full shader key set still binds per-car damage,
registration and other instance data. Other materials retain full polling.

With 2,113 active draw entries, compatibility synchronization polled
1,573 uniforms per frame, down from 4,093. The median of three 240-call
idle runs fell from 398 to 172 microseconds. The lighting suite checks
weather and sky transitions. The optics suite reads back the actual
lights on close and street meshes on both renderers.
