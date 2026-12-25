# Leaving the precinct

[Getaway replay](../../../tests/getaway.gd) starts in free roam. Entering BEAN-01 leaves heat at zero. The test then files a separate report at the player’s position so it can follow a real dispatch from the city precinct through the opening junction.

A civilian waiting in the opposite lane exposed a problem in the right turn out of the garage. The lead cruiser accelerated to 8.1 m/s and only started to steer once it was fully outside. Its front corner stopped at the waiting car. Reversing put it beside the parked cruiser, where it kept changing direction.

When the assigned street runs across the exit, the [patrol driver](../../../scripts/pursuit.gd) now winds on the steering over the last 1.69 m of the driveway. The approach speed follows tire grip, with a small margin for a 3.55 m turn. The straight exit, shutter, swept collisions and blocked-driveway fallback retain their existing behavior.

With seed 798, 166 frames at 60 Hz after the report, the earlier car was reversing at 4.6 m/s. The updated car was moving down the street at 14.1 m/s. The test checks the exit speed, direction and clearance, both control hints and the original moving cloud encounter. [Dispatch](../../../tests/dispatch.gd) also checks blocked exits, reassignment, shutter state and long routes.
