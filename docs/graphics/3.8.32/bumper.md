# Bumper contact

The [contact solver](../../../scripts/impact_response.gd) uses the relative speed of the two points that meet, including their yaw rates. Brake and engine input still use the car's own forward speed. A single contact returns a change in velocity. The sign reverses and the mass ratio changes for the other driver.

- The longitudinal size comes from axle spacing. A hit at the corner has more leverage than one at the centre of a door. Matching bumper probes share the pressure across their overlapping span.
- Small differences in tangential speed can stick. A larger slip saturates at a friction limit. The road grip reduces that limit in the wet.
- Wall contact removes remaining motion into the wall. A moving car can give way. Its new velocity is available immediately to subsequent steps of the current frame.
- The drivetrain and steering damp the impulse after contact. Safety limits on spin and push speed, driver aids, low-speed queue pushing, crash damage, and rollover rules are gameplay controls outside the impulse calculation.

## Reproduction

[The bumper suite](../../../tests/bumper.gd) generates 4,096 deterministic pairs. For the 2,003 approaching pairs it checks no added kinetic energy, reciprocal momentum transfer, friction bounds and normal speed after impact. For the rest it checks that no impulse is produced.

It also measures thirty in-game contacts with the steering centred, including matching left and right strikes, at 20, 60 and 144 Hz. In the moving case the other vehicle is advanced along the lane at 16 m/s on top of the impulse. The driver coasts from 20 m/s. At 60 Hz, 23 frames after the start of the approach, the driver's speed was 16.006 m/s. Before the change it was zero. Both cars stayed straight. The earlier 60 Hz impact from 10 m/s against the parked car also left the driver stopped. The same case now measures 3.370 m/s with the other car moving ahead.
