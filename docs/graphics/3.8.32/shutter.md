# Wheels in motion

A short exposure follows each visible wheel's own angle, turning rate,
radius, steering axis and road travel. Applying the handbrake can leave
a still rear wheel alongside a turning front wheel. At a stop no shutter
geometry is drawn. The [same cameras](shutter_views.gd) work with the
previous export. For this comparison both columns use the new Blender
rims and game lighting to isolate the effect at 24 m/s.

| Before shutter | With shutter |
| --- | --- |
| ![Player car](shutter-before.jpg) | ![Player car](shutter.jpg) |
| ![Front three-quarter angle](quarter-before.jpg) | ![Front three-quarter angle](quarter.jpg) |
| ![Police wheel](steel-turn-before.jpg) | ![Police wheel](steel-turn.jpg) |
| ![Broadside](crossing-car-before.jpg) | ![Broadside](crossing-car.jpg) |

[Blender measurements](../orbits.py) cast 224,640 rays against the
fifteen high-detail castings. Run after the [casting builds](castings.md)
to regenerate [axial depths](../../../scripts/spoke_depths.gd). The
[shutter](../../../scripts/spoke_shutter.gdshader) uses those depths
to follow the dished face in perspective. It integrates 21 positions
over 1/165 second, capped at 0.715 radian. The source is the current
opaque frame. Red caliper paint is masked separately. The renderer
cannot recover highlights or parts hidden behind the current spokes.
The effect fades for edge-on wheels and from 12 to 18 m. At most 24
visible faces share one draw.

[Wheel travel](../../../tests/wheel_travel.gd) checks near-side
selection, lockup, reverse travel and parking across all fifteen designs.
[GPU comparison](../../../tests/shutter_render.gd) measures 6,468 points
on each of seven rotating wheels, including both sides of the car and
oblique views. It compares one frame with the average of 21 individual
rotations. Mean absolute brightness error inside the annulus fell by
32–62% on Metal and 27–70% on OpenGL with the same camera positions.
The test also checks the average in linear light.
