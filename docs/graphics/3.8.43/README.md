# Gas City performance checks

## Street movement

Foot traffic uses a second 384 KiB static occupancy map with 42 cm
clearance. It covers both possible slide paths for a single step. Wider
actors use the car map or the full test. Both maps record new props and
keep conservative bits after a prop disappears. Cars can skip all bumper
tests only when the static map is clear and the swept bounds exclude every
other vehicle and pedestrian at their exact collision thresholds plus 1 cm.

Run `tests/broad_phase.gd` in an isolated Godot test profile to compare with
the full checks. 24,000 slides and 16,000 vehicle queries agreed, including
turns, mixed traffic, coast, bridges, oversized steps and dynamic props.

On an M5 Max, a local headless replay sampled every tenth step of a
2,400-step rainy endurance drive. Holding the inputs fixed, 24,673 walker
queries took a median 137.4 ms with the index disabled and 75.5 ms with
it enabled (three passes each, identical output vectors). This isolates
collision work and does not predict whole-frame speed.
