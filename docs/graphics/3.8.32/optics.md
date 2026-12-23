# Civilian lighting and mirrors

| 3.8.31 | New assemblies |
| --- | --- |
| ![Previous sedan](projector-before.jpg) | ![Projector glass and clear indicator](projector.jpg) |
| ![Previous pickup](pickup-before.jpg) | ![Stacked pickup lamps](pickup.jpg) |
| ![Braking, turning and reversing](brakes-before.jpg) | ![Separate brake, reverse and turn chambers](brakes.jpg) |
| ![Old mirror](mirrors-before.jpg) | ![Lamp fitted on the mirror](mirrors.jpg) |
| ![V12 with inner trim outside the car](v12-before.jpg) | ![V12 with the intake clear](v12.jpg) |
| ![Open V12 in 3.8.31](vortex-door-before.jpg) | ![Open V12 showing the repeater](vortex-door.jpg) |

[Inspection cameras](optics_views.gd) use the game on Metal. The mirror camera follows the new position of the mirror. The other angles use the same framing across builds.

## Construction

The eight modern civilian series keep five material slots and a simpler street model. Blender forms the chambers on the car's curved bumper, including convex glass, metal retaining rings and the return around the fender. Dedicated amber indicators sit beside the white lamps, stop lights and reverse lights. Both mirrors have repeaters. An extra high stop light sits on the rear glass above the spoiler or on the cab of the pickup. The V12 keeps a thinner lining inside its recessed side intake.

The [stamped body panels](pressings.md) share the same hard points as the light units. The [editable scene](../sources/Coachwork.blend) has reference panels and fittings for the eight chassis. From the project root, run the following in order with Godot 4.7.2 and Blender 4.5's Python module.

```sh
godot --headless --path . --script res://docs/overnight/coach_patterns.gd
python -B docs/overnight/coach.py
python -B docs/overnight/coach_cavity.py
godot --headless --path . --script res://docs/overnight/pack_coach.gd
cp .build-tools/overnight/coach/Coachwork.blend docs/graphics/sources/
```

The [optics generator](../../overnight/optics.py) writes lens coordinates alongside the triangle stream. In [the shader](../../../scripts/coach_led.gdshader) each curved lens has its own coordinate system for the reflector, shield and clear cover. The integer nearest U/4 selects the lamp function. Island zero preserves the colour tags on the simple street bodies, BEAN-01 and the police fleet. No new texture sampler or draw is required. The packer regenerates both door cuts for every body it changes.

## Regressions

- [GPU readback](../../../tests/optics_render.gd) measures dipped beams, indicators, brake lights, high stops and reverse lights through the full body. It checks for unintended changes in the opposite signal or the white beam. Tested on Metal and Mac OpenGL.
- [Boarding](../../../tests/boarding.gd) verifies the lamp triangles, colours and lens coordinates on both sides of each hinge. [Cabin tests](../../../tests/traffic_cabins.gd) measure the clearance between the V12 trim and paint on both sides.
- The first inspection caught a V12 guide changing colour with the turn signal. Its curved sweep now has a dedicated daylight map. The mirror centres follow the sloping door edge so the hinge carries each entire assembly.
