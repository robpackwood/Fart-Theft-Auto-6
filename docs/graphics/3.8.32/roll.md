# Rollover and axle lift

| Earlier flight | Body contact and gravity |
| --- | --- |
| ![Rear hit after a third of a second](roll-end-before.jpg) | ![Rear hit at the same instant](roll-end.jpg) |
| ![Rear hit after two thirds](roll-apex-before.jpg) | ![Contact restored](roll-apex.jpg) |
| ![Rotating sedan](roll-saloon-before.jpg) | ![Lower sedan with roof towards pavement](roll-saloon.jpg) |
| ![Cirrus on its side](roll-side-before.jpg) | ![Side scraping](roll-side.jpg) |

These [in-engine captures](roll_views.gd) use the same models and road before and after the physics change. The first pair of rows is time matched. The second pair compares similar angles at different times during the turn.

The simulated centre of the coupe rose 0.263 m in a rear hit at 26 m/s, down from 3.858 m. The sedan in a broadside at the same speed rose 1.055 m, down from 2.119 m. Peak rise is measured relative to the resting centre, separate from air beneath the lowest body part.

- An end or corner hit rocks the body over a tire pair under gravity. A severe broadside near the centre can trip a roll about the length of the car.
- Weight, roof height and strike direction affect the threshold. The solver samples the distance from centre to body, roof or tread along gravity. Its angular derivative gives the lever arm for a ground impulse. Friction exchanges sliding speed and rotation.
- This remains a game model. The collision footprint stays in the street plane, the ground response uses an envelope, and a minimum rotation rate during roll contact and a damped upright recovery keep traffic drivable. The game caps the tumble at one revolution.

[The test](../../../tests/tumbling.gd) checks 270 side strikes and 180 end and corner strikes over all fifteen bodies at three closing speeds on two surfaces. At 20, 60 and 144 Hz the maximum difference in peak height was 8.2 mm or less. [Gameplay checks](../../../tests/impacts.gd) cover the pause, vehicle shielding, high-speed sweep, relative masses and return to traffic.
