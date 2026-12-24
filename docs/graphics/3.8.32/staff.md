# Night staff

Two dressed residents now cross some illuminated suites. The camera
sees each crossing between the back wall and the desks. The glass,
furniture, roller blinds and mullions occlude the walkers. Each suite has
an independent schedule, pace and direction. A crossing fades out before
the figure would be just a few pixels high.

These are side views of the animated Blender rigs projected at corridor
depth. They add movement to the exterior view, not interactive NPCs.
The build packs 48 poses in four new layers of the existing mipmapped
room texture. The additional GPU storage is 6 MiB. The animation uses
two filtered samples at visible figures. Time in the shared shader
drives the walk.

| A single suite | In another building view |
| --- | --- |
| ![](office-library0.jpg) | ![](office-library3.jpg) |
| ![](office-library4.jpg) | ![](office-canteen2.jpg) |

[Camera script](staff_views.gd) · [Editable rigs](../sources/Shift.blend)

The camera script fixes the time of the corridor animation in the
capture process. Live gameplay uses the shader clock. The same game
calculations select occupants, pace, windows and light switches. The
shader rounds the wall normal to a cardinal direction before converting
it to a suite address to avoid neighboring panes selecting different
rooms from floating point rounding.

## Rebuilding and checking

1. Generate the dressed motion scene with the [performer workflow](../../performers/README.md).
2. Run `python docs/graphics/shift.py` in the Blender 4.5 Python environment.
   Each 41-bone rig measured a 1.453 m stride using its planted feet.
3. With the tower Cycles passes present, run
   `godot --path . --script res://docs/graphics/night_floors.gd` on a GPU.
4. [The skyline test](../../../tests/skyline_render.gd) reads both directions
   over seven positions and verifies the corridor is empty between walks.
   This passed on both Metal and OpenGL Compatibility.

Motion comes from Gas City's existing retargeting of the 100STYLE Dataset
by Ian Mason, CC BY 4.0. See the [motion notes](../../motion/README.md)
and [game credits](../../../assets/ART-CREDITS.txt).
