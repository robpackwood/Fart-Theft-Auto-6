# Street surfaces and tire contact

| 3.8.31 | New pavement |
| --- | --- |
| ![Blurred strip](skid-before.jpg) | ![Tread pressure follows the turn](skid.jpg) |
| ![Old stop line](stop-before.jpg) | ![Open seam across the arrow and both wheel paths](stop.jpg) |
| ![Daylight](course-before.jpg) | ![Broken stone and fresh asphalt](course.jpg) |
| ![Cut at the manhole](milling-before.jpg) | ![Milled patch, sealed edge and loose aggregate](milling.jpg) |
| ![Water on the avenue](pooling-before.jpg) | ![Rain settling into the surface](pooling.jpg) |
| ![Outlying street](outer-before.jpg) | ![Outer grid](outer.jpg) |

The comparison uses the 3.8.31 Mac pack and the development project, captured at 2560 × 1440 on Metal. The [surface camera](paving_views.gd) fixes lighting, weather progression and position. The [braking camera](braking_views.gd) sends the same turn through the real two-wheel trail code on each build. Traffic is hidden for visibility. The inputs are staged.

## Rebuild

The [Blender source](../sources/Paving.blend) holds seven orthographic plates. The stone bed has 154,728 facets. The others model open splits, a fatigued surface, joints, poured sealer, four milling outlines and four tread designs. Cycles projects the geometry onto linear EXRs. The compiler packs the result into four mipmapped 1536 × 1536 layers. The original bitumen channels share a layer with the contact pressures. The array occupies 48 MiB with mips, up from 12 MiB, using the same texture unit. The new compressed resource adds about 15 MiB to the game.

From the project root with Blender 4.5's Python module, NumPy, SciPy and a live Godot 4.7.2 renderer, run

```sh
python docs/detail/surfaces.py tar
python docs/graphics/paving.py
godot --windowed --resolution 432x270 --path . --script res://docs/surfaces/compile.gd -- --detail tar
```

The loader verifies every byte of all four GPU readbacks before replacing the resource. World coordinates keep the cracks aligned across road markings. The shader adjusts local slope, gloss and standing water and filters the detail by pixel size. The outer loop and the downtown grid use their own lane coordinates. Each moving tire uses its own travel distance, including elevation, and wraps every 1.056 metres. Adjacent strips overlap without advancing the tread twice. The existing ring still holds 100 marks.

## Verification

- [Pavement readback](../../../tests/pavement_render.gd) checks a real turn, a teleport, individual wheel phases, four distinct patterns, alignment over a complete cycle, an unevenly split print and final removal. Run this and [surface validation](../../../tests/surfaces.gd) with both Forward+ and Compatibility.
- The vehicle and street rendering checks exercise the shared batches, lamp states and lifetimes. The headless detail, island and recycling tests exercise bindings, hills and the emission budget.
