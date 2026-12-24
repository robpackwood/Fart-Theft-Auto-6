# Clothing in traffic

Seated drivers and passengers use three Blender garments. Patrol officers have a fourth cut with a radio and badge. The shoulder belt crosses from the outside shoulder toward the centre console in each seat. A driver who moves to the passenger seat keeps their outfit and rests their hands in their lap.

| Garment | 3.8.31 | 3.8.32 |
| --- | --- | --- |
| Henley | ![Earlier Henley view](henley-before.jpg) | ![Henley](henley.jpg) |
| Flight jacket | ![Earlier driver](flight-coat-before.jpg) | ![Flight jacket](flight-coat.jpg) |
| Overshirt | ![Earlier collar](overshirt-before.jpg) | ![Overshirt](overshirt.jpg) |
| Patrol uniform | ![Earlier patrol](uniform-before.jpg) | ![Uniform](uniform.jpg) |

[Blender geometry](../commuters.py) fits the garment panels to the seated pose. The [Godot packer](../pack_commuters.gd) stores the four cuts in `assets/detail/commuters.res`. The cabin caches both civilian poses. The [camera script](commuter_views.gd) records the comparisons. The traffic_cabins and driver_attention tests cover seat changes and driver movement.
