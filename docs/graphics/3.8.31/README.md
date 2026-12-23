# BEAN-01 · After Hours 3.8.31

The blue car parked near the start is yours. Press **E** or **Triangle** to board it. In free roam you can drive away without a theft report. Hold **H** or **L3** at the wheel to call the patrol yourself.

| Previous sedan | BEAN-01 |
| --- | --- |
| ![3.8.30 sedan](original.jpg) | ![3.8.31 personal sedan](front.jpg) |

| Driving view | Looking back at the tail |
| --- | --- |
| ![Over the boot](drive.jpg) | ![Redesigned backlight, brake lights and diffuser](rear.jpg) |
| ![Triple projectors on a wet street](rain.jpg) | ![Stop lamps and number plate in the rain](night.jpg) |
| ![Open driver's door](open.jpg) | ![Seating, stitching and console](seats.jpg) |

[Front wheel close-up](rim.jpg) · [Editable Blender scene](../sources/Bean01.blend)

These are game captures. The daylight comparison uses the same street, lens, lighting and camera position. The earlier view comes from the 3.8.30 development project. The new views come from the exported 3.8.31 Mac pack in Godot 4.7.2 at 2560 × 1440 on Metal, scaled to 1280 × 720 for this page.

## Model and materials

The new body has sculpted arches, twin hood creases, a honeycomb grille, individual projector lenses, a six badge, a short spoiler, four exhaust tips and a diffuser. Its clearcoat follows the city lighting, weather, dents and all three repair shop paint choices. The running lights, indicators, brakes and reversing lights use the existing driving controls.

Only the player's car uses the new meshes. Its near body has 53,388 triangles across five surfaces. The street version has 9,800 and starts at 34 metres. The combined distant model has its own cache entry. The sedan's suspension, collision volume, tire material, steering pivots, riders, gauges and map display still work with the new cabin and wheels. The brake calipers stay on the knuckles. The steering rim follows the driver's hands.

## Rebuilding

Run these commands at the project root with Blender 4.5's `bpy` module, NumPy and Godot 4.7.2 on the path. The generator writes the Blender scene and intermediate geometry. Edit the generator before rebuilding to preserve changes.

```sh
python3 docs/graphics/bean.py
godot --headless --path . --script res://docs/graphics/pack_bean.gd
```

[Blender generator](../bean.py) · [Godot packer](../pack_bean.gd) · [Capture and entry check](../bean_views.gd)

The packer writes `assets/detail/bean01.res` and cuts both front doors into `assets/doors/11l0.res` and `11r0.res`. Model key 11 keeps the new art separate from stock sedans. The hinge, seated pose and handling use series 0. The five surfaces carry paint, glass, trim, projector and reverse lights, and stop lamps. Blender's vertex colour codes distinguish lamp functions in the game.

## Driving checks

- The ownership test checks keyboard and controller entry, existing heat, score, and pending calls. The wedding mission starts its scripted chase once you drive away.
- The Silent But Deli test faces a reachable car and boards it, then turns back to the shop from the same place. Walking through the doorway still works.
- The pursuit test pushes a stationary cruiser forward at 11 m/s with the throttle closed. Over the first second the cruiser travels 7.575 m at 20, 60 and 120 Hz. A separate approach from 90 km/h checks that the cruiser stops within arrest distance of a parked player without contact.
- The dispatch test includes a wet bridge turn, a dry bridge crossing, a blocked driveway and a stopped car by a corner post.
- Fleet and boarding tests cover both sides of all 12 vehicle designs, including the stock sedan and BEAN-01. They check the hinged parts against the parked headlamp geometry and verify that the door panels return to the cabin.
