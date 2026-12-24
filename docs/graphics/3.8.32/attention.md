# Eyes on the road

| 3.8.31 | Same car and input |
| --- | --- |
| ![Before, civilian traffic](resident-turn-before.jpg) | ![Traffic looking through a left turn](resident-turn.jpg) |
| ![Before, lead driver steering](driver-turn-before.jpg) | ![Right turn](driver-turn.jpg) |
| ![Before, reversing](driver-mirror-before.jpg) | ![The driver checks the mirror](driver-mirror.jpg) |

| Straight ahead | Right turn | Reversing |
| --- | --- | --- |
| ![Driver](cabin-straight.jpg) | ![Following the bend](cabin-turn.jpg) | ![Glancing up and across](cabin-glance.jpg) |

| Left turn | Right turn | Traffic |
| --- | --- | --- |
| ![Aviators](cabin-bend.jpg) | ![Head tracks the road](cabin-aviators.jpg) | ![Civilian driver](cabin-resident.jpg) |

| Passenger speaking | Passenger reacting |
| --- | --- |
| ![Looking toward the driver](guest-talk.jpg) | ![Reacting to the cabin air](guest-air.jpg) |

These [camera views](driver_views.gd) use the Mac release pack and the development project at 2560 × 1440. They hold the sedan at a fixed location with steering, speed, voice and cabin inputs supplied by the camera script. Blinks can differ between shots. The earlier traffic pose uses the parked driver since that version lacks the traffic steering function.

[Driver attention](../../../scripts/driver_attention.gd) follows positive left yaw in the vehicle's frame. The eyes move toward the destination while a damped neck catches up. Braking and lateral acceleration displace the head by at most 18 mm along either horizontal axis. The gaze periodically lifts to the inside mirror on a straight road and during reversing. Sudden braking, steering and impacts interrupt a forward check. Traffic, police and race drivers use the same pose controller. The portrait still owns blinks, coughing and speech.

A passenger in the right seat turns toward the driver while speaking. The turn is filtered over individual syllables. The car switches a former traffic occupant to the seated passenger mesh before displaying both actors.

[Motion tests](../../../tests/driver_attention.gd) cover timing at 30, 60 and 144 Hz, glances, view changes and load direction. [Cabin tests](../../../tests/traffic_cabins.gd) check actual driver geometry and eye directions for traffic, racers, patrol and the player. They also cover seat changes, passenger speech, reactions and frozen poses in Photo Mode.
