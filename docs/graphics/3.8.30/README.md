# After Hours 3.8.30 graphics

These are in-engine views of the game on Mac, captured at 2560 × 1440 with the Metal renderer. The comparison views use the same cameras in the old and new scenes. The game loads compressed Godot meshes on both platforms. Blender is only needed for editing.

## Hot Drop and Pizza Butt

| Original counter | New counter |
| --- | --- |
| ![Pizza pans in 3.8.29](pan-before.jpg) | ![Two cut pizzas with individually baked ingredients](pan.jpg) |

![Open Hot Drop order](hot-drop.jpg)

Walk up to the practice order to fold the lid. The box is closed when delivered and reopens on replay. It uses the street surface at both ends of the route. The same pepperoni pie is served at every Pizza Butt alongside a garden pizza. Only the active restaurant needs the two pans. Pickup distance, controls, prices and rewards are unchanged.

[Pizza models](../pies.py) use the shared [Blender fitting tools](../fixtures.py). The editable sources are in [sources](../sources). The baker traces short occlusion rays against Blender geometry, stores the results in vertex colours, and builds three meshes per item. The kitchen shader combines these with the existing baked crust, relish and enamel maps. The OpenGL path uses two texture units.

To reproduce the assets from the repository root, use Python with Blender 4.5's bpy, NumPy and SciPy, then the game's Godot 4.7 editor binary.

```sh
python3 docs/graphics/pies.py
godot --headless --path . --script res://docs/graphics/import.gd -- Pepperoni Garden BlackPan HotDrop Fold
```

The isolated `tootorial` and `counters` suites check pickup, delivery, replay, changing businesses and the deep dish purchase.
