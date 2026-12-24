# Rearview and cabin motion

| 3.8.31 on Metal | Revised cabin on Metal |
| --- | --- |
| ![Original tag](alpine-before.jpg) | ![Printed card on a double cord](alpine.jpg) |
| ![Sedan mirror](rearview-before.jpg) | ![Hinged mirror from the driver's side](rearview.jpg) |
| ![Original blue coupe](inside-before.jpg) | ![BEAN-01 cabin](inside.jpg) |
| ![Sedan from the hood](throughglass-before.jpg) | ![Sedan with the driver behind the glass](throughglass.jpg) |

[Matching in-game camera positions](mirror_views.gd) use a fixed seed, a parked vehicle and 2560 × 1440 at capture. The [night view](mirror-night.jpg) looks from the driver's seat in the blue car.

The glass samples the game's city reflections through an approximation of the rear window, pillars and head restraints. The reflected city responds to position, direction and time of day. The mirror has no second viewport and cannot show individual cars behind the player.

The Blender assembly includes a small two-sided printed pine, crimp, eyelet, twisted hanging cord, silvering and a hinged housing. Civilian cabins have individual headliner mounts. All versions use one additional surface for the glass and hanging parts, with a coarse distance mesh and a 13 m cutoff. Both sets use a shared shader.

[Cabin motion](../../../scripts/cabin_motion.gd) samples the change in world velocity. It integrates two swing angles and twist in steps no larger than 1/180 s, including the effect of banking. A car returning from outside the update range drops its old velocity. [Motion checks](../../../tests/cabin_motion.gd) cover braking, turning across the angle wrap, settling, varying frame rate and hard contact. The [interior checks](../../../tests/traffic_cabins.gd) trace sight lines from both seats through the assembled meshes on all 15 designs.

## Rebuild

Run with Blender 4.5's Python module and Godot 4.7.2. [Rearview.blend](../sources/Rearview.blend) and [TrafficCabins.blend](../sources/TrafficCabins.blend) contain the editable parts.

```sh
python docs/graphics/traffic_cabins.py
godot --headless --path . --script res://docs/graphics/pack_traffic_cabins.gd
python docs/graphics/rearview.py
godot --headless --path . --script res://docs/graphics/pack_rearview.gd
```
