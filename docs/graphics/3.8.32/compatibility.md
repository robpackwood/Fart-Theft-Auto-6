# Object materials on OpenGL

On the M5 Max, Godot 4.7.2 reported a limit of 4,096 items when loading the 3.8.31 city with OpenGL. This was already below the project setting of 65,536. The [Compatibility renderer's storage allocator](https://github.com/godotengine/godot/blob/4.7-stable/drivers/gles3/storage/material_storage.cpp#L1079-L1084) caps the allocation at the driver limit. A higher project setting can't lift it.

The engine reserves space for a whole group of values per geometry. Even assigning a value to a name removed from the shader triggered the error in a 410-object GL test. The first backtrace pointed to window batching because that was when queued rendering work ran. Removing windows would have left the underlying problem in place.

## Adding a per-object value

Include `res://scripts/object_values.gdshaderinc` and use `OBJECT_VALUE` in place of an instance uniform. Use `OBJECT_SLOT(7)` after the variable name if different surfaces on the mesh need to agree on a slot. Use `ObjectValues.write(mesh, name, value)` and `ObjectValues.read(mesh, name)` from game code.

- Metal keeps native instance uniforms. Headless gameplay tests use the native node storage too.
- OpenGL uses a shallow material copy only for surfaces that consume a value set on the object. The copy shares textures and the shader. The rendering override leaves the original material accessible to weather, vehicle and lighting controllers. If a mesh changes its material, write its object values again.
- Shared material updates propagate before drawing. Tree exit releases the draw copies. Re-entering rebuilds the bindings from the node. Hidden vehicles can still change livery, take damage and move their windows.

## Forward+ capacity

With the full city loaded, adding eleven civilian cars for the close-up wheel gallery pushed Metal past its original instance capacity. [Forward+ uses the project limit for its storage buffer](https://github.com/godotengine/godot/blob/4.7-stable/servers/rendering/renderer_rd/storage_rd/material_storage.cpp#L1391-L1397). The project now requests 131,072 entries. The OpenGL path still uses material overrides.

The same 29 daylight and wet evening views passed on the Mac with the increase. Re-run the stress grid on both renderers before changing this limit or adding more per-object effects.

## Verification

Run `tests/object_values.gd` on each renderer with a graphics device. The test reads all 6,400 cells of a two-color grid, updates a subset of the cells and the shared material together, reattaches the grid and checks teardown. Both surface and full material overrides are covered.

The full city OpenGL check on Mac rendered the cruiser from seven angles through a door swing, sunset, rain and both emergency flashes with no allocation errors. A separate city sample tracked 1,907 objects and 254 original materials. A 300-iteration timing measured 0.295 ms per idle synchronization on this machine. That timing excludes drawing, scene creation and changing values. It is not a Windows frame-time estimate.

The patrol test fixes its viewport at 432 × 270. Its checks for the door lettering, shield and alternating light colors use rectangles in those coordinates.

## Switching drivers

| Before switching fix | After switching fix |
| --- | --- |
| ![Purple default after a swap](driver-refit-before.jpg) | ![Navy sleeves and fitted grip](driver-refit.jpg) |

Both shots use OpenGL on the Mac after changing leads in the same sedan. Assigning the same material a second time had cleared its per-draw binding, which lost the shirt dye, arm fit, skin tone and steering controls. The cabin now changes the base material only when it changes identity. A different base triggers rebinding even when the stored values stay the same. The grid test changes meshes and cycles base materials within one frame. The driver test refits both sleeve meshes on the same vehicle.
