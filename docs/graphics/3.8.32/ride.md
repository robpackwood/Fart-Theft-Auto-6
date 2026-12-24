# Suspension and load transfer

| 3.8.31 | Four tire contacts |
| --- | --- |
| ![Utility on the curb](ride-curb-before.jpg) | ![Passenger side supported at the curb](ride-curb.jpg) |
| ![Tire cutting through the curb](ride-contact-before.jpg) | ![Right front wheel climbing the edge](ride-contact.jpg) |
| ![Turning](ride-blue-before.jpg) | ![BEAN-01 in a bend](ride-blue.jpg) |
| ![Braking](ride-brake-before.jpg) | ![BEAN-01 under braking](ride-brake.jpg) |
| ![Original coupe](ride-v12-before.jpg) | ![V12 under braking](ride-v12.jpg) |

[These Metal comparison cameras](ride_views.gd) hold the test cars in view and feed steering, throttle and brake to the actual handling step. The curb pass moves the car sideways across the same edge. The comparison also includes the vehicle and road art changes since the Mac 3.8.31 pack.

[Chassis response](../../../scripts/chassis_response.gd) keeps the ride tuning for 15 designs. The utility vehicles and estate have more compliant springs. The two sports models settle faster with less roll. Acceleration, cornering and impacts drive damped pitch, roll and vertical velocity. The pose remains separate from the road-plane collision shape.

[Wheel support](../../../scripts/wheel_support.gd) uses four contact positions, the actual tread spacing and each model's [measured arch travel](wheel_travel.md). The street supplies a continuous wheel-centre height around the edge of the curb. The damper extends more slowly than it compresses. Progressive bump stops distribute a hard landing into lift, pitch and roll. Turning the wheel uses each axle's true position and rolling radius.

[Load tests](../../../tests/suspension.gd) check the 15 tunings on opposing corners, consecutive impacts, a single raised axle and 20, 30, 60, 120 and 144 Hz steps. The 60 Hz comparison at 8 m/s² braking and 9 m/s² lateral acceleration measured about 2.04° roll on the Cirrus and 1.03° on the V12. [Geometry tests](../../../tests/wheel_travel.gd) sweep all 15 vehicles over a real curb. They check each wheel height, the rigid cabin-to-glass relationship and rest poses after relocation and release.
