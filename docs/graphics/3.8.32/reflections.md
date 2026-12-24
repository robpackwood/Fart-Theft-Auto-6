# Reading the opposite tower

The upper outline, terrace elevation and ground height now come from the
same floor plans as the visible buildings. A view through a recess can
reach the next block. The world-space tracer is shared by tower glass,
paint, train windows, water and several other reflective surfaces.

Direct and reflected windows now use the same suite addresses, number of
bays, lighting schedules, color temperatures and power state. The small
image in a reflection approximates blinds, desks, chair backs and the
ceiling light. It doesn't render furniture a second time. Balanced mode
projects one neighboring wall and keeps a simplified distant pattern for
unmapped lots. Street furniture and the small buildings in the original
downtown grid still use simplified proxies.

## Measured checks

- [Island checks](../../../tests/island.gd) compare the two extra planes in
  the existing floating point grid with 1,828 floor plans, including 309
  recessed upper sections and 503 office buildings. They cost 288 KiB
  on the GPU and require no additional sampler.
- [A GPU test](../../../tests/reflected_floors.gd) projects a 14-storey
  building with a setback, cuts power and restores it. It checks 720
  positions against the directly visible wall. The final traced test
  found 226 lit samples and 494 dark on both renderers. The silhouette
  matched on both. Two samples on Metal were dimmer than the threshold
  and none were brighter. OpenGL matched all 720. The lamps run during
  readback, so the test allows a small margin during transitions.
- The skyline, street and motor rendering suites passed under Metal and
  Compatibility on macOS. The GL tower still fits the 13-slot ceiling
  in the graphics tests.

The [camera script](tower_views.gd) compares 3.8.31 with this build. Pass
`--no-rays` after Godot's argument separator for the fourth view.

| Camera | Before | After |
| --- | --- | --- |
| Office corner | ![](tall-reflection-before.jpg) | ![](tall-reflection.jpg) |
| Across a dark floor | ![](curtain-wall-before.jpg) | ![](curtain-wall.jpg) |
| Up from street level | ![](above-crest-before.jpg) | ![](above-crest.jpg) |
| Rays off | ![](balanced-reflections-before.jpg) | ![](balanced-reflections.jpg) |
