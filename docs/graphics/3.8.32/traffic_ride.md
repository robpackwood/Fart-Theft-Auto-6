# Weight transfer in traffic

| 3.8.31 | Current working car |
| --- | --- |
| ![Cruiser on the old chassis](turn-cruiser-before.jpg) | ![Cruiser leaning into the outside suspension](turn-cruiser.jpg) |
| ![Utility on the old chassis](turn-patrol-before.jpg) | ![Utility at the same bend](turn-patrol.jpg) |
| ![Interceptor](turn-interceptor-before.jpg) | ![Interceptor on firmer springs](turn-interceptor.jpg) |
| ![Pickup](turn-pickup-before.jpg) | ![Pickup under load](turn-pickup.jpg) |
| ![V12](turn-sports-before.jpg) | ![V12 on the inside lock](turn-sports.jpg) |

The [comparison script](traffic_views.gd) runs the vehicles around mirrored arcs, arriving at the same camera mark at 11.03 m/s. Each turn takes 77 steps of 1/90 s. The last right-hand sample measured 1.97° roll on the cruiser, 2.39° on the utility and 1.54° on the interceptor. These are controlled Metal views of the game models. The path is scripted to isolate vehicle posture and appearance from pursuit decisions.

The [traffic suspension](../../../scripts/traffic_ride.gd) derives longitudinal and lateral acceleration from actual motion. It uses the [same four tire contacts](ride.md) as a player or race car. Motion of the shell leaves the street path and collision footprint unchanged. Fitted steering uses the change in heading divided by travel, with the planned steering lock near zero speed.

The detailed pose starts within 34 m of either the camera or player and stays active to 45 m to avoid repeated switching. Distant wheels keep rolling. Route changes, rollovers and returns to the police station restore the original transforms. Taking control of a moving car keeps its current suspension and load. A stationary hit rebounds on simulation time. An abandoned car with two wheels on a curb can stay supported on that curb.

[Tests](../../../tests/traffic_ride.gd) compare a turn through the ±π wrap at 20, 60 and 144 Hz and exercise handoff, a parked impact, deferred route updates, distant culling and a patrol leaving service.
