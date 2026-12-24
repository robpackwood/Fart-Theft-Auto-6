# Crossing the avenue

The [Blender mast arms](../sources/MastArm.blend) carry 100 working heads at 25 junctions. The signal phase also drives pedestrians, with a short interval to leave the curb and time to clear both lanes. Most of the original routes failed their clearance checks against signposts and other street furniture. Walkers now try two more stripes inside the crossing and either direction on the far sidewalk. All four legs of a route must be clear.

| Approach before | Approach with overhead signals |
| --- | --- |
| ![Approach](../3.8.32/mast-road-before.jpg) | ![Approach](../3.8.32/mast-road.jpg) |
| ![Night](../3.8.32/mast-night-before.jpg) | ![Night](../3.8.32/mast-night.jpg) |

![Walking past Taco Hut on the green](walk-green.jpg)
![Crosswalk and signals from the approach](cross-plaza.jpg)

[Camera script](walk_views.gd) follows pedestrians in a running simulation. Captured on Metal at 2560 × 1440. The overhead signal comparison uses the earlier [junction views](../3.8.32/span_views.gd).

The pedestrian checks the vehicle grid out to 42 m just before stepping off the curb. The [traffic test](../../../tests/traffic_flow.gd) covers a driver approaching from 30 m at 90 km/h, a car driving away, a blocked crossing, looking both ways, the end of WALK and the next full green. A 130-second run recorded 34 completed trips at 10 junctions. The longest took 5.8 seconds. All 37 traffic cars traveled over 200 m in the final 85 seconds. Activity varies with the traffic. The test checks for late starts, stopped queues, off-route walks and a minimum of four active crossings.
