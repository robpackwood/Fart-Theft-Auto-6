# Timing North Pier and the night skyline

The Mac route script runs the game data from an exported app with the matching Godot 4.7.2 editor executable. The release launcher ignores external scripts. Put the editor bundle at `.build-tools/native/Godot.app`. Run each test from the repository root, one at a time, and give each profile a new name.

```sh
bash docs/graphics/route.sh coast1 waterfront
bash docs/graphics/route.sh coast2 waterfront
bash docs/graphics/route.sh coast3 waterfront
python3 docs/graphics/timing.py coast1 coast2 coast3
```

An optional third argument to the shell script selects a different exported app. To time a previous build, supply the path to its .app folder. Summarise the two builds separately. To check the existing six street and train segments at normal VSync, omit `waterfront`.

The five segments use a fixed 2560 × 1440 viewport, Metal High + RT, no frame cap, VSync off, 1.5 seconds of warm-up per camera and six timed seconds per segment.

| Camera | What it measures |
| --- | --- |
| island | Descend towards the city lights from the southeast. |
| bridge | Look up the river past the lit towers. |
| avenue | Travel between office facades at night. |
| roof | Approach the broadcast studio from above. |
| pier | Drive and jump in daylight with the camera orbiting the vehicle. |

The night flights update traffic, pedestrians, trains, weather and surface animation at 60 simulation steps per second. The pier uses the playable mission, holds the accelerator and jumps at step 282. It checks that the tank crossed the target, landed and destroyed the mill. Frame intervals must each include a submitted draw. Screenshot readback and CSV writes happen after timing stops.

Each profile lives in `.build-tools/graphics/profiles` and has a separate home directory. Open the five JPEGs beside `route.csv` to check the framing. The script records CPU submission, simulation time, visible draws and triangles, and shadow triangles. Metal reports zero for this GPU timer, so the summary displays `n/a`. Treat draws and triangle counts as workload measurements.

The summary shows each run and the median of each column. The 1% low divides 1000 by the mean time in milliseconds of the slowest 1% of frames, rounding the number of frames up. The p95 column is the 95th percentile frame interval in milliseconds. The slowest second is measured using a sliding window over timestamps.
