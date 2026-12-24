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
