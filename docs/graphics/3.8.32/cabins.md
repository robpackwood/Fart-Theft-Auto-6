# Civilian interiors

| 3.8.31 | New interior |
| --- | --- |
| ![Original sedan](sedan-seat-before.jpg) | ![Upholstery, headrests, floor mats and formed column](sedan-seat.jpg) |
| ![Old gauges](instruments-before.jpg) | ![Working dials and centre display](instruments.jpg) |
| ![Brown cabin on the V12](buckets-before.jpg) | ![High bolsters and shoulder belt slots](buckets.jpg) |
| ![Old Rust Bucket dash](tape-before.jpg) | ![Tuning scale, tape deck and horn ring](tape.jpg) |
| ![Seats above the old estate shelf](estate-before.jpg) | ![Clear footwells, trim and lower floor](estate.jpg) |

| Vortex at night | Delivery partition | Player in BEAN-01 |
| --- | --- | --- |
| ![Amber instruments](vortex-dash.jpg) | ![Van cargo grille](partition.jpg) | ![Steering with both hands](grip.jpg) |

[The inspection cameras](cabin_views.gd) are staged inside and beside the vehicles. The left column uses the 3.8.31 Mac pack. The right column uses the same scene and Metal settings at 2560 × 1440 in the working project. The dash views feed 18.26 m/s into traffic controls to check the 41 mph indication. The driver views lean the steering over with no forward motion. These are debug positions, independent of the chase camera.

## In play

- The ten civilian series and the estate carry 11 sets of seats, steering and dashboard parts. Each has its own trim, from cloth and scuffed vinyl to perforated hide. Front passengers, the player and the police use their existing seated models. The wheel and gripping hands rotate around one tilted shaft.
- The civilian gauges follow the speedometer, engine revs and selected gear while driving. Nearby traffic uses road speed and estimated revs. The two vintage cars use analogue clusters and radios. Police and BEAN-01 keep their existing consoles.
- The inserts follow their door hinges. The estate has separate windshield, quarter panes, low carpet, glazing cuts and a parcel shelf behind the seats. The six baked estate door splits match those meshes.
- All copies of a style share the same seat, rim, cluster and material resources. Performance limits are 11 metres for controls, 13 for the wheel and 22 for seats and occupants. Each civilian cabin has a lighter seat and dash mesh in its index buffer. The complete vehicle remains visible at longer distances.

## Source and checks

The [Blender workshop](../sources/TrafficCabins.blend) contains the editable assemblies with hidden middle-distance parts. The [builder](../traffic_cabins.py) writes triangle streams in rider space. [Packing](../pack_traffic_cabins.gd) checks the fitted models, preserves the lower detail indices and cuts both sides of the estate. Use Blender 4.5's Python module and Godot 4.7.2 from the project root.

```sh
python docs/graphics/traffic_cabins.py
godot --headless --path . --script res://docs/graphics/pack_traffic_cabins.gd
```

[Cabin checks](../../../tests/traffic_cabins.gd) cover fit, shared resources, speed, gear, revs and glass and metal clearance. [Cluster readback](../../../tests/cluster_render.gd) verifies both needle angles and changing digits on Metal and OpenGL. [Boarding](../../../tests/boarding.gd) checks opening and closing from either side of all 15 designs. [Driver checks](../../../tests/principals.gd) cover fitted wrists, both leads and their accessories.

The boarding test also checks the three estate files as the driver approaches each side. In headless runs the dummy renderer occasionally reported an uninitialized mesh handle during concurrent loads, even on a successful gameplay assertion. Headless prediction now loads those panels in sequence. Metal and OpenGL keep asynchronous prediction. Verification included three full headless boarding runs and opening both doors on all 15 designs with each renderer (34 preloaded files per run).
