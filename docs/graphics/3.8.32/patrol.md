# Air Police motor pool

![A pursuit on wet pavement](convoy.jpg)

Three working cars in a staged night run. The test places the units on the avenue and advances the game's pursuit steering, wheels and emergency lights before taking the picture. The camera here is for inspection.

## Matched street views

| 3.8.31 | New Blender vehicles |
| --- | --- |
| ![Original marked sedan](patrol-before.jpg) | ![Cruiser with twin projectors, steel wheels and an alley lamp](patrol.jpg) |
| ![Original marked utility](patrol-suv-before.jpg) | ![Utility with roof rails, steps and a raised push bar](patrol-suv.jpg) |
| ![Original marked coupe](patrol-gt-before.jpg) | ![Low interceptor with forged rims and cooling slots](patrol-gt.jpg) |

The starting images use the Mac 3.8.31 pack. The second column uses the development project on the same Metal renderer at 2560 × 1440. The [capture script](patrol_views.gd) uses matching positions, times and camera angles. On the three front views total scene draw calls changed from 1,001 to 1,004, 982 to 986 and 992 to 996 respectively. These counts describe a single frame for each vehicle.

| Parked at headquarters | Open door and cabin | Roof identification |
| --- | --- | --- |
| ![Holding cells](precinct0.jpg) | ![Cruiser seats, steering wheel and partition](cruiser-open.jpg) | ![Utility with fleet number 02](utility-above.jpg) |

## Rebuild

The [workshop](../sources/MotorPool.blend) contains the three near assemblies and hidden street parts. Each has a cabin, a steering wheel that rotates at the driver's hands, handed wheels and independent paint, trim, glass, headlamp and tail-light surfaces. The existing lighting controller runs the roof optics and grille strobes. The radio, keys, incident terminal and alley lamp are modeled fixtures.

From the repository root with Blender 4.5's Python module and Godot 4.7.2 available, run

```sh
python docs/graphics/patrol.py
godot --headless --path . --script res://docs/graphics/pack_patrol.gd
```

- [Body sections and glazing](../motor_body.py) use the same dimensions for both distances. [Patrol equipment](../patrol.py) includes the terminals, bumpers, wheel tooling and outlets. [Cabin forms](../cabins.py) follow the driver rig.
- The packer builds one compressed vehicle library plus six door resources. The player and traffic vehicles still use their own libraries. Blender is only needed for asset production.
- Design keys 12, 13 and 14 select art independently of the handling series 0, 7 and 1. The same model serves at headquarters and on patrol. The dashboard, liners and radio move with the body while each rotating hub stays on its own axle.

The [motor pool test](../../../tests/motor_pool.gd) verifies all seven vehicles, their shared geometry, light connections, liner transforms and exhaust anchors. The [fleet](../../../tests/fleet.gd) and [boarding](../../../tests/boarding.gd) tests exercise 15 designs, 30 handed castings and 34 door resources. The pursuit, dispatch, takeover, collision, foot patrol and garage checks cover the related gameplay.
