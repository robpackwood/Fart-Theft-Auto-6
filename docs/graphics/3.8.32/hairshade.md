# Light under the hair

[HairShade.blend](../sources/HairShade.blend) shows the contact and sky samples on all 13 heads. The [Blender builder](../hairshade.py) traces the fitted hair and the fine strand layer independently of the skin. The two fields measure light lost in the first 26 mm and sky blocked within 94 mm. Samples use a cosine distribution at each welded vertex. Filtering follows connected skin across UV seams. The lower section gets less weight where the hair can swing away from the neck.

The 26,299,240 rays are an offline operation. Each character keeps the combined visibility in the existing skin cavity component. Faces on foot and in the car share this result. The broad shadow persists after the most detailed hair disappears at distance. It follows the head and expressions, with no extra runtime texture or draw. It does not track the shadow of each moving strand.

Heartbreaker's [material](../../../scripts/portrait.gdshader) retains more of the cheek and nose detail from the portrait study. Very fine surface relief fades with screen coverage. A broader highlight along the side of the nose, a small groove above the lip and less light under the upper lip help the moving face hold its shape. The two [lighting paths](../../../scripts/portrait_skin.gdshaderinc) keep the aviators and the same expression rig.

## In game

These [live game views](portrait_views.gd) include the [neck](skin.md) and [eye](gaze.md) changes.

| 3.8.31 | 3.8.32 |
| --- | --- |
| ![Daylight](heartbreaker-before.jpg) | ![Daylight](heartbreaker.jpg) |
| ![Hairline and cheek](brunette-before.jpg) | ![Hairline and cheek](brunette.jpg) |
| ![Smile](joy-before.jpg) | ![Smile](joy.jpg) |
| ![Night](evening-before.jpg) | ![Night](evening.jpg) |
| ![Short fringe](fringe-before.jpg) | ![Short fringe](fringe.jpg) |

## Rebuild and check

Start with the [neck intermediates](skin.md). Run the following after the head and hair meshes have been fitted. The packer checks the original cavity values, skin vertex tags and 13 sets of animation data against the unshaded intermediates before saving.

```sh
python -B docs/graphics/hairshade.py
godot --headless --path . --script res://docs/graphics/pack_throats.gd -- hairshade
godot --headless --path . --script res://tests/portraits.gd
```

The packed mesh checks require over 1,000 shaded crown vertices per head. Run `portrait_render`, `eye_render` and `driving_pose_render` on a GPU for both rendering methods. The smile check samples both sides and the centre of the moving mouth at rest, during a half smile, at full smile and on return to rest.
