# Gas City plates

Each car keeps the same registration and save ID. One indexed Blender mesh replaces the separate boxes, screws and floating labels. The plate, permit, twin lamps and text share a face that moves with the bumper and retains the number during an impact. The lettering uses a baked relief map on the sheet. The mounting screws, frame, rolled lip, hood and light diffusers have physical depth. A second, simpler mesh takes over as the car drives away.

| Earlier | Stamped |
| --- | --- |
| ![BEAN-01 before](stamp-before.jpg) | ![Stamped BEAN-01](stamp.jpg) |
| ![Daylight on the street](stamp-road-before.jpg) | ![Road distance](stamp-road.jpg) |
| ![Earlier evening light](stamp-night-before.jpg) | ![Separate lamp pools](stamp-night.jpg) |
| ![Earlier collision](stamp-dent-before.jpg) | ![After a rear collision](stamp-dent.jpg) |

![Estate permit](stamp-wagon.jpg)

## Production

- [Frame](../sources/Registration.blend) and [type dies](../sources/RegistrationDies.blend) use the project’s Barlow Condensed ExtraBold. The glyphs are triangular outlines in the source. [The builder](../registration.py) projects those outlines onto a 1024 × 1024 field with ink coverage, height and slopes.
- Run `python docs/graphics/registration.py` with Blender 4.5’s Python module, SciPy and NumPy. Then run `godot --headless --path . --script res://docs/graphics/pack_registration.gd`. The [packer](../pack_registration.gd) stores both levels of detail and the mipmapped atlas in one 1 MB resource.
- [The press](../../../scripts/registration.gd) selects the letter cells for each vehicle. [The material](../../../scripts/registration.gdshader) filters across the strokes at distance, varies the dirt by car, and pools light under the hood after sunset. The 2,292 triangle close mesh shares a surface with the 276 triangle distance mesh.

[Street camera](registration_views.gd) captured seven views at 2560 × 1440 on Metal and OpenGL. In the straight-on inspection, Metal submitted 1,185 draw calls for the scene, down from 1,193. Camera position and distance affect those totals. [Motor rendering](../../../tests/motor_render.gd) measures contrast in each letter cell and verifies the lamp contribution at fixed illumination. [Impacts](../../../tests/impacts.gd) checks the fleet’s IDs and verifies that a rigid plate survives repeated hits, restoration and suspension motion.
