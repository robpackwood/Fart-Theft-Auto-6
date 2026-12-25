# Gas City · After Hours 3.8.39

## Moving sunlight

Follow the blue coupe down Gust Avenue. At 8 AM, the low light reaches between buildings from the east. The shadows are shortest at 12:30 PM. By 5 PM, the sun catches the opposite sides of the same blocks. The warm light near the horizon fades into moonlight. The 12-minute day and the 7 PM and 6 AM lamp switches remain unchanged.

| View | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| 8 AM | [![Previous morning](roofs-08-before.jpg)](roofs-08-before.jpg) | [![Morning](roofs-08.jpg)](roofs-08.jpg) |
| Noon | [![Previous crossing](crossing-12-before.jpg)](crossing-12-before.jpg) | [![Crossing](crossing-12.jpg)](crossing-12.jpg) |
| 5 PM | [![Previous afternoon](roofs-17-before.jpg)](roofs-17-before.jpg) | [![Afternoon](roofs-17.jpg)](roofs-17.jpg) |

The direction of the light, visible disc, ocean highlights, car reflections, contact patches and shadows comes from one clock. Forward+ uses the moving cascades. Compatibility projects the building and prop bounds through an orthographic camera onto a single 2048² target. Each sample gives both coverage and blocker elevation. A paused clock reuses the texture. The main street map spans 270 m. Outside it, Compatibility receives direct lighting but no projected core shadows.

### Reproducing the views

[light_views.gd](light_views.gd) uses an isolated profile beneath `.build-tools/test-runs/`. Copy the driver into `tests/` in a development copy, start Godot with `--windowed --resolution 2560x1440 --script res://tests/light_views.gd -- --skip-warmup`, and look in that profile's game data directory. Both copies use the same seed, camera poses, clear weather and campaign start. Gallery images are JPEG reductions from gameplay frames. Traffic, machines and wind may differ between frames. The Compatibility branch also probes roof elevations in the new renderer.

Run `Test-GasCity.ps1 -Suite city_clock,lighting,lighting_forward,weather` to check angle continuity, exact mission restoration, clock progression, storm energy and the renderer paths. The graphics suite includes a separate moon visibility and HDR exposure check.
