# Cast wheels and working surfaces

| Before the wheel bake | After bake and new metal |
| --- | --- |
| ![Player front wheel](machined-before.jpg) | ![BEAN-01 hub and caliper](machined.jpg) |
| ![Utility hub](machined-suv-before.jpg) | ![Alloy, dome and track](machined-suv.jpg) |
| ![Vortex](machined-v12-before.jpg) | ![Bronze spokes](machined-v12.jpg) |
| ![Patrol hub](machined-police-before.jpg) | ![Recessed steel](machined-police.jpg) |
| ![Coupe in rain](machined-night-before.jpg) | ![Wet spokes and caliper](machined-night.jpg) |

Both columns are [Metal renders](rim_views.gd) made after the tread adjustment. The wheel samples use the same car, street, viewpoint and weather. The editable [civilian wheel sources](../sources/Wheels.blend), [BEAN-01](../sources/Bean01.blend) and [patrol cars](../sources/MotorPool.blend) contain the two mesh distances. The [finish shader](../../../scripts/rim.gdshader) now uses the city's daytime and nighttime reflection maps. The mapped scene is an approximation. Reflected highlights soften with the finish and screen footprint.

[Blender](../wheel_finish.py) casts 48 rays around each split normal in the local frame of the part. The two distances on fifteen designs plus a separate caliper used 6,411,696 rays. The cast shadow of one spoke on another turns with the rim, while the shadow of the arch stays up. A machined band follows the radius of the swept rotor, skipping cooling holes. The fixed saddle gets paint, enamel and metal shading, independent of the tail lights.

To rebuild, run the normal [wheel](../../overnight/README.md), [player](../bean.py) and [patrol](patrol.md) Blender exporters. They write exposure bytes alongside each triangle stream. To recalculate shading alone with all three sets of intermediates available, run `python docs/graphics/wheel_finish.py` in the Blender Python environment. Then run Godot headless on `docs/overnight/pack_wheels.gd`, `docs/graphics/pack_bean.gd` and `docs/graphics/pack_patrol.gd`.

Both mesh distances store the exposure in existing vertex colors. The [fleet checks](../../../tests/fleet.gd) verify open faces and deep recesses on all thirty handed meshes and the caliper, bolt rotation independent of the saddle, and the paint material. The [GPU test](../../../tests/tire_render.gd) also checks that the steel age on the rim survives changes to the adjacent tire surface.
