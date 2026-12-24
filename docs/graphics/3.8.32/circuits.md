# Lamp circuits

Damage is stored for the four corners of each vehicle. Repeat hits dim
the lamp, chip the cover and can break the connection completely.
When a circuit fails it emits one burst of glass. A new dent can displace
one of the three older panel dents. The electrical damage remains until
repair. Light in the opposite cluster, the mirrors and the high stop
lamp can still work. The brake, turn and reverse lighting on that corner
follow the same supply.

These [game views](dent_views.gd) use the same revised [panel deformation](creases.md).

| Before the electrical changes | After |
| --- | --- |
| ![](shattered-before.jpg) | ![](shattered.jpg) |
| ![](brake-failure-before.jpg) | ![](brake-failure.jpg) |
| ![](patrol-fuse-before.jpg) | ![](patrol-fuse.jpg) |
| ![](cirrus-light-before.jpg) | ![](cirrus-light.jpg) |

## Verification

- [Lamp power](../../../tests/lamp_power.gd) drove each corner through
  repeated impacts, chip release, failure and repair for all 15 designs.
  It also checked the first engine light update after a daytime impact.
- [Lens readback](../../../tests/lamps_render.gd) sampled 144 frames
  on each renderer using both versions of the 12 five-surface bodies.
  It checked the bright pixels on both sides, independent failures and
  restored headlight and brake output. The failed sides had no remaining
  pixels above the test's red-channel threshold of 0.42.
- [Motor render](../../../tests/motor_render.gd) also checked a broken
  rear circuit on the distant mesh at 130 m. Both OpenGL Compatibility
  and Metal passed this test and the existing optics suite.
