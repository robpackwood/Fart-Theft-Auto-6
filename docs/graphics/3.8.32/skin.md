# Skin from the ear to the collar

These [inspection views](portrait_views.gd) use the live actors, their own clothes and the same daylight. The [seated camera](driving_views.gd) shows the same surface from outside the sedan. The car also includes the changes described in [Seated drivers](drivers.md).

| 3.8.31 | Repaired surface |
| --- | --- |
| ![Original profile](jaw-before.jpg) | ![Continuous neck and jaw](jaw.jpg) |
| ![Bands above the ear](temple-before.jpg) | ![Silver follows the hair](temple.jpg) |
| ![Lighting on the old nape](nape-before.jpg) | ![Blended hairline and neck](nape.jpg) |
| ![Neck below the ear](pedestrian-before.jpg) | ![Repaired skin triangles](pedestrian.jpg) |
| ![Original silver cut](grey-before.jpg) | ![Short fibres at the temple](grey.jpg) |
| ![Original driver's neck](driver-skin-before.jpg) | ![Daylight through the car window](driver-skin.jpg) |

## What changed

- The [Blender pass](../throats.py) found 997 inward-facing triangles on the two side walls below the ears over the 13 head assets. It slides the vertices along a welded copy of the skin, models the turn of the neck muscles towards the collar and transfers the correction to each expression. The [editable sections](../sources/Necks.blend) include the original surface, the correction and a speech key.
- A 48-direction visibility bake includes the whole head as an occluder. The repaired vertices carry the new visibility, transmission, curvature and expression normals. There are no extra texture slots, triangles or draw calls on the close model. Godot regenerates the simplified distance models.
- [Portrait shading](../../../scripts/portrait.gdshader) uses the wearer's arm colour under the scan's fine skin detail at the jaw and ear. The neck keeps a continuous grain across the atlas cut. Existing beard geometry and the face projection remain in place. Short hair now picks up silver along the filtered comb direction.
- [Skin lighting](../../../scripts/portrait_skin.gdshaderinc) uses the new visibility in place of the old neck seam. The underside of the chin receives less sky reflection.

## Rebuild and verify

Start with the [street heads](../../portraits/README.md) and the [fitted player heads](../../detail/README.md). Keep those intermediate meshes in their original locations. Run these two steps after rebuilding either set. Follow with [the hair bake](hairshade.md) to complete the game heads.

```sh
python -B docs/graphics/throats.py
godot --headless --path . --script res://docs/graphics/pack_throats.gd
godot --headless --path . --script res://tests/portraits.gd
```

The [packer](../pack_throats.gd) checks the installed face topology, upper head positions, animation channels and portrait coordinates before writing. The builder checks both neck walls in the rest, blink, smile and speech shapes. The [mesh tests](../../../tests/portraits.gd) repeat the rest and speech checks on the actual packed game surfaces. Run [portrait rendering](../../../tests/portrait_render.gd) and [driving poses](../../../tests/driving_pose_render.gd) on both Forward+ and Compatibility to verify the live materials.
