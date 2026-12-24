# Wet-road light

The wet street mirrors each lamp from the viewer's angle. The driver's
brakes, the reverse pair, passing signals and patrol headlights can all
light the same intersection. A broken corner loses its own reflection.
Daylight suppresses the running lights and allows weaker glints during
braking, reversing and turns on wet roads.

[Camera sequence](beam_views.gd) from the release pack and development
build. Each pair uses the same road and viewing angle. The fourth angle
is after a strike on the left rear, and the fifth is after the rain stops.

| 3.8.31 | Individual reflections |
| --- | --- |
| ![](wet-asphalt-before.jpg) | ![](wet-asphalt.jpg) |
| ![](stoplight-before.jpg) | ![](stoplight.jpg) |
| ![](oncoming-before.jpg) | ![](oncoming.jpg) |
| ![](one-stop-before.jpg) | ![](one-stop.jpg) |
| ![](after-rain-before.jpg) | ![](after-rain.jpg) |

## Geometry and surface

[The placement code](../../../scripts/lamp_projection.gd) uses the body
pose for each emitter and the road incline for the virtual image.
The reflected source sits as far below the surface as the bulb sits
above it. The eye ray to this point meets the road at the peak glint.
Roughness broadens it along the line of sight. The diffuse patch at the
bumper stays put.

The street and the light share the Blender [aggregate](paving.md),
terrain basins, tire tracks and rain rings. The response tapers with
the water film as the road dries. [Depth clipping](../../../scripts/lamp_return.gdshader)
uses the actual surface from the camera. Objects above the street
occlude the light. A local tangent approximates the road at the car,
so a long glint can fade early at a steep crest or dip.

The reflections share one instanced draw for the ten nearest vehicles,
with up to eight sources per car. They use the existing tar and ripple
textures. The old player-only uniforms on road and paint materials have
been removed.

## Verification

[GPU checks](../../../tests/lamp_return_render.gd) place a black road at
three positions and inclines, sample the projected positions and switch
each circuit. On the level stretch the mean red channel of the right
glint measured 0.91 under braking, 0.44 at idle and 0.03 on dry road
under braking on Metal. OpenGL Compatibility reported 0.41, 0.06 and
0.00 in the same samples. A raised surface hid the reflection in all
three positions on both renderers. These are output pixel values.

[Electrical tests](../../../tests/lamp_power.gd) cover all fifteen
cars, including the position of the remaining reversing light after
damage, turn signals and restoration.
