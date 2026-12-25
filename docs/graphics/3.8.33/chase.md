# Driving camera

The close view keeps the car larger on screen at speed and leads into turns. Braking raises the eye and brings it forward. Reversing raises the camera without changing sides. Manual orbit, the rear-view shortcut, wheel zoom and the wide view remain available.

| Previous | Current |
| --- | --- |
| ![Cruising before](chase-fast-before.jpg) | ![Cruising in the new close view](chase-fast.jpg) |
| ![Turning before](chase-turn-before.jpg) | ![Looking into the bend](chase-turn.jpg) |
| ![Corner exit in rain before](chase-rain-before.jpg) | ![Corner exit in rain](chase-rain.jpg) |

[The camera replay](chase_views.gd) sets identical positions, speeds and suspension inputs on BEAN-01 for each run. The views are real Metal frames from `update_camera` at 2560 × 1440 with the HUD hidden. Traffic in the test lane is hidden so an unrelated vehicle cannot change the measured clearance. The scripted trajectory is a repeatability check. The drive, dispatch, wreck, boarding, street object, island, air and race suites also exercise normal game inputs and transitions.

## Measurements

[Chase test](../../../tests/chase_camera.gd) runs acceleration, 26 m/s cruise, braking into a 90° right turn and the exit at 30, 60 and 120 Hz. Samples are compared at 30 Hz. These are camera path measurements, independent of rendering speed.

| Measurement | Previous | Current |
| --- | ---: | ---: |
| Rearward distance at cruise, 60 Hz | 10.795 m | 7.628 m |
| Field of view at cruise, 60 Hz | 68.55° | 64.41° |
| Peak pan, 60 Hz | 84.81°/s | 81.52°/s |
| Maximum position difference, 30 vs 120 Hz | 305.8 mm | 2.1 mm |
| Maximum position difference, 60 vs 120 Hz | 104.5 mm | 0.37 mm |

[Chase camera](../../../scripts/chase_camera.gd) integrates critically damped springs with a moving target over each frame. It tracks heading, distance, height and look direction relative to the vehicle. Signed yaw rate and tire slip guide the look into the bend. The horizon bank stays below two degrees during normal driving. Boost and wreck framing are independent inputs.

The game checks the requested boom and its return path against buildings, street props and vehicles. Backing up to a wall raises the view on the trunk side. The test wall retracts the camera from 6.91 m to 4.46 m in one frame. It returns to within 4 mm of the original distance after 0.9 seconds. The tests also cover heading wrap, parking, deliberate cuts, zoom, boosting, looking sideways and reboarding a vehicle.
