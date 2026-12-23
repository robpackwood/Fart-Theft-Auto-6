# Seated drivers

The [inspection camera](driving_views.gd) looks across the car at the driver's silhouette and over a shoulder as the wheel turns. The comparison includes the earlier [interior and dashboard changes](cabins.md). The wheel stays in place, so the changed reach is visible at the same camera coordinates.

| 3.8.31 | Seated fit |
| --- | --- |
| ![Driver close to the wheel](reach-before.jpg) | ![Shoulders and elbows behind the wheel](reach.jpg) |
| ![Upper arm in the original seat](hands-before.jpg) | ![Shaped forearm and turned sleeve](hands.jpg) |
| ![Heartbreaker seated](driver-before.jpg) | ![Heartbreaker with the new seated arm rig](driver.jpg) |
| ![Steering](turn-before.jpg) | ![Turning the pickup](turn.jpg) |
| ![Earlier driver's side window](sleeve-before.jpg) | ![Tattoo and shoulder behind the pillar](sleeve.jpg) |
| ![Original traffic arm](column-before.jpg) | ![Traffic driver at the wheel](column.jpg) |
| ![Original V12 reach](elbow-before.jpg) | ![V12 seat and forearm](elbow.jpg) |

## Fit and motion

The collar moved 225 mm back in cabin space. The steering spindle, dash, windshield and pedals stayed put. The player car, classic bench, civilian buckets, sport shells, estate and police vehicles share a front seat reference in Blender. The classic's seat pleats curve behind the shirt.

The [arm builder](../forearms.py) uses the [Human Base Meshes source and existing on-foot fitting](../../performers/README.md). It samples the forearms in Blender and carries their asymmetry into the driving pose. A separate return closes the underside of each cotton cuff. Jackets have their own knit cuffs and an inner wrist. Forty ordered vertices on each wrist meet the hand mesh. The hand stays wrapped around the turning wheel.

The [seated shader](../../../scripts/rider_clothes.gdshader) solves the elbow position from the shoulder, wheel angle, upper arm and forearm lengths. The two arm sections swivel about the elbow, and the wrist takes up the remaining twist. This works on a shared mesh with per-car steering. The leads retain their ink, wristbands and the watch dial driven by the game clock. Front passengers keep their hands in their laps.

## Rebuild and verify

Use Godot 4.7.2 and the Blender 4.5 Python environment with the same local source bundle as the [body builder](../../performers/bake.py). The [editable seated geometry](../sources/Drivers.blend) contains the sleeve and forearm panels. Godot attaches each pair of hands and the wrist accessories when preparing the cached poses.

```sh
godot --headless --path . --script res://docs/graphics/seat_pose.gd
python -B docs/graphics/forearms.py
godot --headless --path . --script res://docs/graphics/pack_forearms.gd
for kit in traffic_cabins bean patrol
do
    python -B docs/graphics/$kit.py
    godot --headless --path . --script res://docs/graphics/pack_$kit.gd
done
```

- [Seating tests](../../../tests/traffic_cabins.gd) probe both backrests on each of the 15 designs and check the actual spindle centre after moving the seat.
- [GPU tests](../../../tests/driving_pose_render.gd) read the silhouette at five steering angles for both leads and a traffic driver on Metal and OpenGL. Each sample follows the shoulder, elbow, wrist and wheel contact. The test also checks for open wrist seams.
- [Character tests](../../../tests/principals.gd) verify the seat belt, aviators, faces, driver changes and clothes. [Boarding](../../../tests/boarding.gd) checks that doors operate on both sides of the fitted cars.
