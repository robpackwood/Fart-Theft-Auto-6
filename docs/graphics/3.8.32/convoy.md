# Lines of pursuit

The first car brakes for the suspect. Each car after that also accounts for
the actual length and speed of the nearest car in its lane. A moving queue
leaves a short reaction gap that grows on slick pavement. At walking speed
it closes to the bumper clearance. Waiting behind another unit no longer
counts as being wedged in scenery. The controller still moves the wheels,
steering and chassis through the same street collisions as before.

When two units approach a crossing from different roads, time to the
crossing determines priority. Dispatch order breaks near ties. The other
driver waits for the rear bumper to leave. A stolen patrol car no longer
has priority.

## Repeatable stop

`tests/convoy.gd` uses the player car travelling at 18 m/s with three units
behind. After 2.35 seconds the driver brakes at 13 m/s². At 60 Hz the old
code spent 98 combined vehicle frames reversing, with patrol centres as
close as 4.57 m. After the change that becomes zero reversals, a nearest
patrol pair at 6.14 m and the lead car 5.17 m from the player. Arrest
remains possible. Tested at 20, 60 and 120 Hz with the third car also
starting in the adjacent lane. The test includes crossing priority,
vehicles clearing the intersection, stolen cars and hidden units.

## Interceptor

At high heat, the third unit can move next to a lead unit on a straight
with good visibility. It checks behind it, across the divider and beyond
the target for vehicles, curbs, pedestrians and obstructions. The
indicator is driven by the direction of travel. A constant road heading
keeps the car from copying small steering inputs by the suspect. It loses
the maneuver when sight, support or the straight is lost.

The interceptor brakes when another driver enters the lane. It measures
the distance to the support car and how quickly the gap is opening,
signals back, then steers in behind. Neither of the other drivers is
repositioned. The normal acceleration, tire grip, steering limits and
collisions remain in effect for all three units.

These are fixed frames from [the same drive](convoy_views.gd) at 60 Hz
with the free lane open. The comparison starts at 68c80de with the same
models, paint and lights as the new shots.

| Camera | Before | After |
| --- | --- | --- |
| Three units approaching | ![](parallel-before.jpg) | ![](parallel.jpg) |
| Overhead | ![](formation-before.jpg) | ![](formation.jpg) |
| Level with the driver | ![](takedown-before.jpg) | ![](takedown.jpg) |

The automated checks run 24 seven-second stops across three update rates,
two starting lanes, wet and dry roads, and both heat settings. Another six
tests introduce an oncoming vehicle when the interceptor is already level
with the SUV, with 43 m between them. The smallest centre-to-centre
distance to that vehicle was 2.84 m. These are controlled situations.
Late appearances at much shorter distances can still cause a crash.
