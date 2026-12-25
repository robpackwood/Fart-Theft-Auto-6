# Testing the driving and city update

Run [Test-GasCity.ps1](../../../Test-GasCity.ps1) from the root of a Godot 4.7.2 checkout in PowerShell. Let the editor finish importing the assets first. Supply the actual editor executable with `-GodotExe` if you keep it outside the local build tools.

```powershell
# Mac
$godot = '/Applications/Godot.app/Contents/MacOS/Godot'
# On Windows set $godot to the full path to Godot_v4.7.2-stable_win64_console.exe instead.

./Test-GasCity.ps1 -GodotExe $godot -Suite chase_camera,traffic_flow,quick_bites,curb_pickup
./Test-GasCity.ps1 -GodotExe $godot
./Test-GasCity.ps1 -GodotExe $godot -CheckGraphics gl_compatibility
./Test-GasCity.ps1 -GodotExe $godot -CheckGraphics forward_plus
```

The first command runs four quick checks. The second runs 110 headless cases including both lighting paths. Run the last two separately in a desktop session with a GPU supporting the chosen renderer. Allow the game windows to open and close. Test saves, settings and logs go under a fresh `.build-tools/test-runs` directory per invocation and a separate profile per suite. The runner restores the shell’s profile variables on exit. An engine or shader error, nonzero status or missing suite pass line fails the run.

The `rush` suite exercises New Game and backs up disposable progress. It requires a headless session under the current checkout’s test directory, a 32-digit hexadecimal run ID, and the suite’s own `rush/Library/Application Support` (Mac) or `rush/appdata` (Windows) folder. A different test folder is rejected before the scene loads.

## What to check

- Steering, braking, contact patches and deformation — `bumper`, `convoy`, `suspension`, `traffic_ride`, `tumbling`, `wheel_travel`.
- Vehicles and their occupants — `cabin_motion`, `driver_attention`, `lamp_power`, `manifold`, `pressings`, `sidespray`, `traffic_cabins`, `windscreen`.
- Roadside behavior — `chase_camera` checks camera motion across update rates, `traffic_flow` watches crossing phases and car progress, `quick_bites` checks the vendor rigs and service, and `curb_pickup` checks passenger timing.

## All 25 graphics checks

| Area | Suites |
| --- | --- |
| Streets and rooms | `surfaces`, `title_render`, `street_render`, `skyline_render`, `restaurant_render`, `harbor_render`, `pavement_render`, `reflected_floors` |
| People and cabins | `portrait_render`, `cluster_render`, `driving_pose_render`, `eye_render` |
| Bodies and running gear | `motor_render`, `patrol_render`, `crumple_render`, `manifold_render`, `shutter_render`, `tire_render` |
| Light and weather | `headlamp_render`, `lamp_return_render`, `lamps_render`, `optics_render`, `sidespray_render`, `wipers_render` |
| Material capacity | [`object_values`](../3.8.32/compatibility.md) |

The steering and lamp tests keep the host window small while reading their own fixed-size offscreen images. Before switching lamps, the optics test holds the first unlit vehicle still and requires two identical frames. The runner reports whether Godot stopped with a nonzero status, logged an error or ended without the expected pass line.

The street, restaurant and harbor tests compare parts of the image at known pixel locations. They now set and check a 432 × 270 viewport inside the test window so a fullscreen transition or scaled display cannot shift those samples. The game’s display settings and the image thresholds are unchanged.
