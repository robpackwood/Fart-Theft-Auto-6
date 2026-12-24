# Chassis detail during a crash

| Before | With the new assemblies |
| --- | --- |
| ![BEAN-01 floor](belly-bean-before.jpg) | ![BEAN-01 exhaust and shaft](belly-bean.jpg) |
| ![Cirrus with exhaust](belly-pack-before.jpg) | ![Cirrus traction battery](belly-pack.jpg) |
| ![Sedan](belly-saloon-before.jpg) | ![Saloon components](belly-saloon.jpg) |
| ![Vortex](belly-coupe-before.jpg) | ![Vortex](belly-coupe.jpg) |
| ![Pickup](belly-frame-before.jpg) | ![Pickup axle](belly-frame.jpg) |

The [comparison camera](chassis_views.gd) holds the actual rolling car on its side at the same angle. Both columns use the same 3.8.32 bodies. The assemblies stay hidden during ordinary driving. Control arms and hoses are fixed to these assemblies during a crash.

| Blender file | Vehicles | Close triangles | Street triangles |
| --- | --- | ---: | ---: |
| [Floorpan](../sources/Floorpan.blend) | Sedan, older models, estate, cruiser and police utility | 18,500 | 3,372 |
| [DualBank](../sources/DualBank.blend) | Sport models, player coupe and interceptor | 22,628 | 4,556 |
| [TractionPack](../sources/TractionPack.blend) | Cirrus XL and Lil Rip | 17,564 | 3,004 |
| [LadderFrame](../sources/LadderFrame.blend) | Pickup and van | 19,048 | 3,760 |

[Build in Blender](../floorpan.py) with the project's Blender Python environment and [pack](../pack_floorpan.gd) using Godot headless. Short-range cavity is baked into the vertex colors. The game shares a single material, with the same rolled metal, road dirt and rubber response for both index buffers. The [tumbling suite](../../../tests/tumbling.gd) verifies the model assignments, axle spacing, clearance, resource sharing, street detail level and hidden state.
