# Eye contact and expressions

A single eyeball centre left some residents staring above the camera and others looking down. Fit each cast head and the two lead variants in millimetres relative to the inner and outer corners. Preserve the original brow locations, individual iris colours and the aviators. Both renderers now use the same opening and closing motion. The cheeks rise with the lower lids in a smile, the eyes pick up smaller highlights and pedestrians hold a gentler resting expression. The mouth lining now stays inside the chin of the narrow-jawed speaker.

## Game cameras

The first column uses the 3.8.31 pack. The second includes the [neck and complexion work](skin.md). [Camera positions](portrait_views.gd) and the time of day are fixed.

| 3.8.31 | 3.8.32 |
| --- | --- |
| ![Original iris fit](gaze-before.jpg) | ![Blue irises and upper lid occlusion](gaze.jpg) |
| ![Rest](poise-before.jpg) | ![Rest](poise.jpg) |
| ![Smile](sharedsmile-before.jpg) | ![Smile](sharedsmile.jpg) |
| ![Narrow jaw](listener-before.jpg) | ![Recessed lining and new fit](listener.jpg) |
| ![Resident](streetcast-before.jpg) | ![Resident in daylight](streetcast.jpg) |

## Verification

Run `tests/eye_render.gd` in a graphical Godot process. The test substitutes colour keys after production shader deformation and iris lookup. It temporarily hides accessories to inspect the eyes behind glasses. It measures both margins of each open eye, iris position, complete closure during a blink and any lining visible below the mouth. All 52 eyes passed on Mac Metal and OpenGL. Both also passed `portrait_render` and `driving_pose_render`. Headless checks passed for `portraits`, `cast`, `principals`, `wardrobe` and `performers`.
