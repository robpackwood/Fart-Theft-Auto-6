# Water displaced by the tires

The leading wheel pushes a sheet out from the sidewall. Grooves on the
trailing tire throw water aft. Reversing changes which pair trails. On
a slide each wheel gets the tangent to its own arc. The working brake
lamp on that side warms nearby mist. Water continues to lift out of
puddles for a while after the rain stops.

[Same street cameras](water_views.gd) on the prior export and current
game. The squall and storm runs use 23 m/s. The script also includes a
10 m/s drizzle pass, a reversing car and drying pavement.

| 3.8.31 | Water at the tire footprint |
| --- | --- |
| ![Storm](throw-before.jpg) | ![Tread and side spray](throw.jpg) |
| ![Braking](spray-before.jpg) | ![Brake light in mist](spray.jpg) |
| ![After rain](rain-wake-before.jpg) | ![Water still in the ruts](rain-wake.jpg) |
| ![Chase](road-view-before.jpg) | ![Visibility at speed](road-view.jpg) |

[Blender launch field](../sidespray.py) builds two irregular sheets,
82 droplets and nine mist patches. [SideSpray.blend](../sources/SideSpray.blend)
includes a 120 Hz reference flight. Run [the packer](../pack_sidespray.gd)
in headless Godot. The game uses the 500 launch vertices in a shared
390-triangle mesh and calculates flight under gravity and drag. Each
launch samples the asphalt's world-space pool function across the tire
footprint. Fine grit is averaged out. This approximates water pickup
without draining or permanently altering the road.

* [Cadence](../../../tests/sidespray.gd) measured 140 releases over
  19 metres at 20, 60 and 120 Hz in either direction. One batch of
  112 slots is shared across all cars. Outside 14 m only trailing wheels
  emit. Beyond 33 m the effect stops.
* [Readback](../../../tests/sidespray_render.gd) finds a pool and a
  damp patch on the roadway using the shared water function. At 104 ms
  the integral of spray opacity over the test image was 1,205 versus
  75 pixel equivalents on Metal and 1,205 versus 110 on OpenGL.
  The same pool at low speed produced 228 and 227 respectively.
  Neither renderer left visible spray at 636 ms in that test.
* [Weather](../../../tests/weather.gd) checks residual film and
  [recycling](../../../tests/recycle.gd) stresses the fixed batches.
