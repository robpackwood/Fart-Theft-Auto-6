# Windscreen contact

The nearby player, traffic and police cars now run their own electric
wipers. Rain intensity and road speed set the interval. Cars on the
street start at different times. The last stroke finishes if the engine
is abandoned or rain stops. Water collects first in the parts of the
sweep that were cleared longest ago. Outside the wipe, beads and streams
stay on the glass. The wagon keeps its separate rear motor and heater.

[Street views](wiper_views.gd) show the first outward stroke on the
player car, three short arms on the broad 4×4, the old saloon with its
crossed fixed arms removed and the wagon from the side. The same
cameras open the 3.8.31 pack. The moving effect also depends on time.

| 3.8.31 | 3.8.32 |
| --- | --- |
| ![Blue car](swept-before.jpg) | ![Cleared arcs](swept.jpg) |
| ![4×4](triple-before.jpg) | ![Three pivots](triple.jpg) |
| ![Saloon](old-saloon-before.jpg) | ![Replacement linkage](old-saloon.jpg) |
| ![Wagon](seal-pass-before.jpg) | ![Side view](seal-pass.jpg) |

## Geometry and checks

* [Pane scan](pane_scan.gd) exports the actual triangles from fifteen
  windshields in vehicle coordinates. Run in an isolated copy of the
  game. It also rebuilds the two old saloons' cut door panels. Copy
  `paneNN.f32` from that test profile into `.build-tools/graphics/blades/`.
* [Blender build](../blades.py) makes one [tension arm and blade](../sources/Wiper.blend)
  at 1,872 and 468 triangles. It casts rays against each windshield and
  stores signed offsets and slopes at 192 × 96. Across 38,130 sample
  contacts on 31 moving arms the largest measured interpolation error
  was 0.33 mm before packing. The blade conforms to the surface in the
  vertex shader. One batch per nearby car is visible inside 29 m.
* Run [pack_blades.gd](../pack_blades.gd) with rendering enabled to
  validate and save the layer array. [Motion tests](../../../tests/windscreen.gd)
  check 20, 60 and 120 Hz, both halves of a moving door, stops,
  weather changes and traffic timing. [GPU tests](../../../tests/wipers_render.gd)
  look down each pane normal and check 620 points on the rendered
  silhouettes per renderer, at rest, mid-stroke, full lift and return.
* Glass uses an analytic last-pass time. It does not simulate each drop
  flowing into its neighbors. The wiper blades stay in place when a door
  opens, even on the wagon's three separate body panels.
