# Tower suites

A bank of panes now looks into one of 16 rooms. As you move along the
building the desks move across the back wall. From below, the view carries
up into a lit ceiling with its own panels and fixtures. The two walls to
either side have separate doors and fittings. Each office address uses
the same layout on every visit.

| Room | 3.8.31 | New |
| --- | --- | --- |
| Recording studio | ![](studio-suite-before.jpg) | ![](studio-suite.jpg) |
| Bridge model shop | ![](model-shop-before.jpg) | ![](model-shop.jpg) |
| Partner’s desk | ![](partners-before.jpg) | ![](partners.jpg) |
| Gym | ![](gym-suite-before.jpg) | ![](gym-suite.jpg) |
| Indoor garden | ![](sky-garden-before.jpg) | ![](sky-garden.jpg) |
| Color grading | ![](grading-before.jpg) | ![](grading.jpg) |
| Restaurant | ![](dining-before.jpg) | ![](dining.jpg) |
| Photo studio | ![](photographers-before.jpg) | ![](photographers.jpg) |
| Sidewalk view | ![](tower-street-before.jpg) | ![](tower-street.jpg) |

[Matched camera positions](annex_views.gd) · [Blender rooms](../sources/Annex.blend) · [Wall pairs and ceiling plans](../sources/Envelope.blend)

The extra 16 passes, four pairs of sides and eight ceilings use 22 new
768 × 384 layers with mipmaps, about 33 MiB of additional GPU storage.
The existing glass shader selects the surface with a ray in room space.
The near furniture is premultiplied before filtering. An occupied room
also has [animated staff](staff.md). The furniture and wall detail are
baked for this exterior view. These rooms have no traversal or collisions.

## Rebuild

Run `night_floors.py`, `tower_rooms.py`, `office_planes.py` and
`shift.py` in `docs/graphics` with Blender 4.5 Python. Keep the motion
source described in the staff notes available. With a live rendering
driver run `godot --path . --script res://docs/graphics/night_floors.gd`.
The readback test in `tests/skyline_render.gd` passed on Metal and OpenGL.

## Motion checks

[Camera paths](window_motion.gd) use the same 2560 × 1440 views of the
3.8.31 export and development build on Metal. Each path measures 66
frames resized to 192 × 108. For each of 979,200 samples, count a pixel
only if its brightness jumps over 0.25 then reverses by over 0.25 on
the next frame.

| Path | 3.8.31 count | New count | Largest change in mean brightness, new |
| --- | ---: | ---: | ---: |
| Sidewalk | 0 | 0 | 0.00029 |
| Skyline | 0 | 0 | 0.00032 |
| Fast pass by glass | 1548 | 1330 | 0.00119 |
| Stationary by glass | 0 | 0 | 0.00000 |
| Slow pan by glass | 0 | 0 | 0.00039 |

Fast motion across high-contrast mullions also registers. This test
flags large full-frame jumps and helps locate changes. It cannot
exclude fine shimmer. The largest individual return during the fast
pass went from .629 to .803. Both static runs peaked at .003.
