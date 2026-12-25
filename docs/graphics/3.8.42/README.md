# Gas City · 3.8.42 beta

[Drag across 14 pairs in the local viewer](../index.html#65-slider-crossing) · [Smile](../index.html#65-portrait) · [Garage](../index.html#65-glass) · [Weather](../index.html#65-sunset)

Open the viewer in a browser from a local checkout. Drag the divider or tap either version. The four City pairs compare the previous release's menu art with the beta. The other pairs isolate individual changes during development. The game cameras are matched, though traffic and rain can move between captures.

## The Finger's expression

![Two daylight angles and a night view, old on top and beta underneath](smile.jpg)

These are crops of the in-game photo camera. The top row shows 3.8.41. The lower row shows the beta. The change applies to the live head in gameplay, dialogue and photos. The other lead and pedestrians retain their own poses.

The old smile pulled the corners up twice. A dark dimple below the lip also made each end look hooked. The new pose narrows both lips together where they meet the cheek. The right side still leads slightly. A broad smile widens the mouth and speech releases the corner adjustment. The skin material puts less shadow on the old, lower crease.

[smile_render](../../../tests/smile_render.gd) traces the projected lip boundary using the live vertex shader. At the photo pose the two corners rose 3.76 and 5.93 mm above the centre in 3.8.41. They rise 2.93 and 4.63 mm in Metal now. The test also checks the seal, teeth and vowels. It and [portrait_render](../../../tests/portrait_render.gd) passed in Forward+ and Compatibility.

For fixed views, copy [expression_views.gd](expression_views.gd) to the tests directory in a development copy and use Godot's `--script res://tests/expression_views.gd` with a temporary profile. The three series show the front, a three-quarter angle and the lips in detail at six smile strengths and during speech. The photo comparison uses [duo_views.gd](../3.8.39/duo_views.gd) with its version guard set to the two builds compared here.

## Sunset over Gust Avenue

![The same view at 6:05 PM, from 3.8.41 above and the beta below](evening.jpg)

The sunset panorama now provides the broad colour of the light relative to the sun. The daylight cloud layer carries its shape and wind through dusk. Clouds have shaded bases and translucent edges, and the bright spot from the original daytime exposure no longer competes with the moving sun. At night, the moon has a lit edge, the city lights tint the undersides of clouds and the stars fade behind them.

[sky_weather_render](../../../tests/sky_weather_render.gd) uses the actual HDR panoramas. On the fixed north-facing trade-wind view, 57.4% of sampled pixels in Metal had at least one channel above 0.997 in 3.8.41. This fell to 0.3% in the beta. This measures highlight clipping in that sky view only. The test also checks east and west at sundown and compares the last and first sky frames at both clock transitions. Clear, trade winds, drizzle and thunderstorm frames matched at each boundary in Forward+ and Compatibility. [skyline_render](../../../tests/skyline_render.gd) checks the moon, bright plate and lightning.

For the city views, copy [street_views.gd](street_views.gd) into the tests directory in an isolated development copy. Set the profile under `.build-tools/test-runs` and launch Godot with `--windowed --resolution 2560x1440 --script res://tests/street_views.gd -- --skip-warmup --views=day,dusk,night --cameras=towers,coast`. Omit the two filters for the full survey.

## Upper-floor visibility

[island](../../../tests/island.gd) now checks the rendering distance from the nearest parcels in a batch. The old assertion expected the configured distance to the centre even after build 64 started allowing for the size of the sector. The test requires a bounded allowance, the Forward+ fade or Compatibility margin, and unlimited reach on the clock towers. This correction leaves the actual game distances alone.

The street capture script checks the real GPU bounds too. Both renderers measured 249.2 to 297.1 metres for the arcades and 442.4 to 492 metres for the sunshades on upper floors. The island and street_visibility suites passed.

## Construction above the avenues

![The north approach at sunset without and with the cranes](works.jpg)

Three roof extensions sit on the original occupied floors. Two carry a horizontal jib and one uses a luffing jib. The openings in the concrete decks surround the mast. The ropes and hook swing below the trolley and the cab, deck lamps and tip lights follow city power.

![The south crane in the evening](wharf.jpg)

Use [cranes.py](../cranes.py) in the project's Blender 4.5 Python environment. This writes the editable [tower](../sources/TowerCrane.blend) and [luffing](../sources/LuffingCrane.blend) sources, bakes contact shading and exports three meshes per crane. Run Godot headless with `--script res://docs/graphics/import.gd -- TowerCrane LuffingCrane` to pack them into the two runtime resources.

* [island](../../../tests/island.gd) checks parcel size, the draw range, counts and committed meshes. [skyline_render](../../../tests/skyline_render.gd) measures the change in the cab when the grid goes down.
* [crane_pass](crane_pass.gd) measures an isolated silhouette at 1280 × 720 every four metres from 410 m to 70 m. Both renderers used the intermediate mesh by 190 m and the close mesh by 90 m. The maximum loss at the right or upper extremity measured 0.61 pixels. This broadside test does not measure shimmer along the cables.
* For in-game views use `--cameras=port,luff,wharf,port-cab,luff-deck` with the street capture script.

## Rear window in the close driving camera

![Midday glare before and after the laminate change](rear-window.jpg)

The old material reflected the sun twice, through the city reflection and a strong metallic highlight. The new outer pane has a softer dielectric glint. Heater wires use a 1.25 mm trace on the sedan, integrated over each pixel and faded as rows become too small to resolve. The rear wiper on the estate uses the same filtering.

Reproduce with [street_views](street_views.gd) and `--drive --views=mid,day,later,night,rain --cameras=drive,near,hood,rear`. At 13:12, 5,284 pixels in the centre of the rear window were nearly white before the change and 329 afterwards. The measurement uses the 250 × 120 region starting at (1155,758) in the 2560 × 1440 Metal near view, counting pixels with all three channels above 246. The image above shows a wider crop for context.

[laminate_render](../../../tests/laminate_render.gd) sweeps four lighting angles across the actual body without the rest of the scene. It checks both clipped pixels and visible reflections. [wipers_render](../../../tests/wipers_render.gd) checks 620 blade contacts and [driving_pose_render](../../../tests/driving_pose_render.gd) checks both grips through a steering sweep.

## BEAN-01 lamps

![Projectors in daylight and at night with right signal, running lights and combined braking, reversing and right turn](optics.jpg)

BEAN-01 has three glass projectors per side, a running light that clears their rims, separate amber inserts at both ends and four red brake chambers underneath each rear light pipe. The middle stop lamp now uses the entire lens, including the tips that used to glow with the running lights. Turn signals leave the headlights and brake lights on.

Regenerate [Bean01.blend](../sources/Bean01.blend) and the geometry and lens coordinates with [bean.py](../bean.py), then run Godot headless with `--script res://docs/graphics/pack_bean.gd`. Both levels retain five body surfaces. [pack_bean.gd](../pack_bean.gd) includes both hinged variants so opening the door preserves the optics. For the above captures use `--drive --views=day,night --cameras=nose,turn,cluster,stop`.

[optics_render](../../../tests/optics_render.gd) now measures turn, brake, high stop and reversing light output on both BEAN-01 meshes alongside the eight other models. [lamps_render](../../../tests/lamps_render.gd) tests one-sided damage and repair across the fleet. Both tests passed on both renderers.

## Rain across the intersection

![The same concrete corner under a sunshower, before and after](paving.jpg)

The sidewalk used to switch from wet to dry with the rain particles. Both types of downtown sidewalk now follow the amount of water on the road. The darker film retreats first from the higher parts of each slab. Puddles collect near the joints and curb. Crosswalks and parking stripes sample the same basins and raindrop pattern as the asphalt. When city tracing is enabled the water reflects the skyline, including buildings outside the frame.

![Before and after at the crosswalk](crosswalk.jpg)

[weather](../../../tests/weather.gd) checks rain, evaporation and the transition in and out of an event. [street_views](street_views.gd) covers `--cameras=paving,corner,lane --views=night,rain,damp,shower` on both renderers. The comparison above uses Forward+ with the building reflections enabled.

## Contact shadows under the trim

![GCPD cruiser around the push bar and grille, before and after](shadow.jpg)

The Blender bake from the civilian fleet now samples BEAN-01, the police cruiser, utility and interceptor. Each point on the paint and hard trim samples 36 directions within 155 mm. The bake excludes tyres, glass and the moving cabin. The existing materials read the result from vertex alpha. The change is easiest to see under the push bar, behind the grille badge and where the emergency lamps sit against the housing.

[bean.py](../bean.py) and [patrol.py](../patrol.py) call [coach_cavity.py](../../overnight/coach_cavity.py) before the Godot packing step. Both detail levels have their own bake. The [fleet test](../../../tests/fleet.gd) checks for both recessed and exposed surfaces on all four models and for shadows on both sides of all eight front door cuts. The comparison uses `--drive --views=day --cameras=pushbar`.

## Pressed tail and door pulls

![BEAN-01 before and after, viewed low from behind](bumper.jpg)

The rear pressing turns down into the plate pocket and out over a curved lower sill. The plate, bracket, lamps and collision mount are still separate parts. The [fleet test](../../../tests/fleet.gd) measures the painted skin at nine points under the bracket and at the lip on each mesh. The lip sits 70–72 mm forward of the centre of the recess. [Impact tests](../../../tests/impacts.gd) cover the plate after damage, while the suspension moves and after a repair.

![Old and new front door handle](grip.jpg)

Each pull bridges a dark backing, with a narrow highlight along the crown. The grips persist when the car switches to the lower detail mesh. The revised close body uses 53,412 triangles across five surfaces. The street model uses 10,528. Rebuild via [bean.py](../bean.py) and [pack_bean.gd](../pack_bean.gd). For the comparisons use `--drive --views=day --cameras=hatch,handle`.

## Blue metallic finish

![Reflections along the rear wheel arch before and after](blue.jpg)

BEAN-01 now takes more of its reflection direction from the modelled panels. The base colour comes through the clear layer at direct viewing angles. The coat lets more neutral light through at the edges, in rain and under city lights. The strength of the pearl highlight now follows sunlight on all cars with this material.

[patrol_render](../../../tests/patrol_render.gd) reads back the blue body at five sun strengths, holding the room and clock state fixed. The blue response increased at every step on both renderers. Use `--drive --views=day,night,rain --cameras=wheel,hood,near,hatch` to check reflected detail in play.

## Moving edges

High in Forward+ now uses 4× MSAA with FXAA. Compatibility already uses four samples. Balanced still uses its lighter filter and no multisampling. The [lighting test](../../../tests/lighting.gd) switches presets twice to check that High restores four samples.

For a repeatable comparison, put [resolve.gd](resolve.gd) in an isolated development copy under `tests/` and run on Metal at 1600 × 900 with `--script res://tests/resolve.gd -- --skip-warmup`. Run `python resolve.py DIRECTORY` with NumPy installed, passing the profile's Gas City directory. The script moves the camera about 0.38 pixels per frame and saves 26 uncompressed luminance frames per scene and setting. [The analysis](resolve.py) measures how sharply pixel brightness changes between successive steps. The figures include real edge motion and are only comparable within the same shot.

| Shot | 99th percentile change with two samples | With four samples |
| --- | ---: | ---: |
| Gust Avenue | 63 | 55 |
| Elevated railway | 49 | 44 |
| Neon at night | 56 | 52 |

On the train alone, excluding moving water, the mean absolute second difference fell from 7.68 to 6.70 on an 8-bit scale. The mean spatial edge response fell from 21.15 to 20.62. Temporal AA softened the lettering more, to 13.92. The extra samples have a cost. In two 1440p night rain passes on the M5 Max, the 95th percentile frame time went from 14.55 to 15.58 ms. Both settings showed longer isolated stalls while compiling pipelines.

## Headlights and solid panels

A vehicle in another car's headlights could show the beam on the wrong side of a body panel. The shader now orients the surface using the camera ray and checks the direction of the light. Fog still catches the beam between the eye and an obstruction.

[headlamp_render](../../../tests/headlamp_render.gd) measures both sides of an opaque black panel 6 m from a single lamp. Forward+ measured 0.333 on the lit face and 0.332 on the far face before the change. These became 0.333 and 0.008. Compatibility measured 0.198 and 0.198 before, then 0.198 and 0.000. All five beam profiles, the fog check and [road reflections](../../../tests/lamp_return_render.gd) passed on both renderers.

## Tyres in reflected light

![The police headlight reflection on a tyre before and after the change](tyre.jpg)

A second fault showed up in the rain outside the museum. The cruiser's headlights reflected across the tread of BEAN-01. The wet road pass used to accept geometry up to 22 cm above the street. It now follows the slope of the road, checks the angle of the surface and fades out between 2.1 and 4.9 cm on a level street. A sloped bridge approach has an extra 2.6 cm of clearance.

[lamp_return_render](../../../tests/lamp_return_render.gd) puts a 9.5 cm obstruction above the road at three inclinations. The road reflection on that surface dropped to zero on both renderers. Tail, brake, reverse and indicator reflections remain visible on the pavement. These are matched crops from the Midnight Pursuit camera, with the same police car behind the coupe.

## First trip down Gust Avenue

Two more cameras visit the first bend while the loading meter is visible. This lets the renderer prepare surfaces behind the corner that it cannot see from the starting position. The [endurance run](../../../tests/endurance.gd) checks that the original camera transform, field of view, visibility mask and menu return before a lap.

I compared the two versions of [street warmup](../../../scripts/street_warmup.gd) immediately before the Gust Avenue route at 2560 × 1440 with no image readback. The previous six views left a 395 ms frame on the first daylight pass at four samples and a 389 ms frame at two samples. Neither of the eight-view daylight passes exceeded 25 ms in the measured section. All four trials used temporary profiles on the same M5 Max. The change shifts work to loading. A later sunset pass still hit a 571 ms frame.

The automatic `--benchmark` shortcut bypasses the normal startup cameras. To reproduce the player path, run the game from a fresh profile, wait for the title options and press **Shift+B** to start the benchmark.

## City and car views

The opening and Settings now use [eight new 4K views](../../Studio-art.md#startup-and-title) recorded on Metal. Midnight Pursuit catches the cruiser's lights across the crossing. The blue car is braking by Slider Palace. Golden Quay catches a crane behind the train at sunset. All of these use game assets and the in-game weather and lighting shaders.

[title_render](../../../tests/title_render.gd) compares the eight cells of the baked Settings sheet with fresh reductions of the full-size views. It checks the opening and menu at four window shapes and verifies that the alternate cover still works.

## Last light

The sky, reflected sky tint, bounce light, shadows, fog, bloom and contrast now use the same twenty minutes of game time to move between full sunlight and moonlight. The switch at 6 pm no longer changes scattering abruptly. The clock still switches the streetlights at 7 pm and 6 am.

[lighting.gd](../../../tests/lighting.gd) compares 31 values at the last instant before each clock boundary and again at the boundary. The check covers clear and storm conditions on both renderers. [street_views.gd](street_views.gd) accepts `--transitions` to repeat the dawn and dusk camera sequence, including the frames either side of those checks.

## Evening windows

![Coast at 6:50 pm, just before 7 pm and at 7 pm. Earlier version above, beta below](windows.jpg)

Occupants turn on their lights at different times. The schedule follows the address and floor, so a bay stays lit when the camera moves. Light reflected from opposite windows and illumination on the piers follow the change. During an outage, the mission still controls the power.

On Metal at 1280 × 720 the fraction of pixels changing by more than 40 levels between the last two coast views dropped from 6.47% to 1.29%. At dawn it fell from 8.27% to 1.42%. The measurement averages absolute differences over the three 8-bit channels per pixel. It includes both twilight changes above, streetlights switching and any traffic movement.

[glazing_render](../../../tests/glazing_render.gd) holds the lighting fixed and samples four buildings. Halfway through, there must be rooms in daylight, rooms in transition and rooms already lit. On both renderers, no test pixel changed by more than 0.065 in luminance between the last twilight sample and night. [skyline_render](../../../tests/skyline_render.gd) also exercises outages in offices, workshops and apartments.

## Keeping the wheel arches open

![The previous distant car, the full model and the new distant car](sedans.jpg)

Left to right, the old street body at 46 m, the detailed car at 44 m and the new street body at 46 m. [The controlled camera](body_range.gd) uses an orthographic lens to make changes in shape visible. Copy the script into `tests/` in a temporary project and run with a disposable test profile and `-- --skip-warmup`.

Rust Bucket and The Last Legs now use the original sedan's panels at both distances. The previous box covered part of each wheel and lost the window posts. The two street models share one 4,871-triangle resource derived from 58,690 triangles. Each window retains a regular grid so the roof deformation won't bend a long triangle across the glass. Both levels share one visibility centre. The farthest representation reuses that geometry and folds chrome into the trim pass.

For rebuilding, run [street_sedan.py](../street_sedan.py) in the Blender 4.5 Python environment, then `godot --headless --path . --script res://docs/graphics/pack_street_sedan.gd`. The [fleet test](../../../tests/fleet.gd) verifies both cars' panel bounds, six material assignments, mesh budget and clear lines of sight to all four wheels. The front, side and rear captures were also checked on Metal and Compatibility.

## First import from source

The [documentation folder](../../.gdignore) stays outside Godot's automatic resource scan. The editor no longer needs to walk the Blender source files, development scripts and comparison images to start the game. You can still run a production tool explicitly with `--script`.

The repository includes the 46 missing identifier files recovered during export. Before opening the editor, run `python3 docs/graphics/3.8.42/check_import.py` to check for duplicate, missing, orphaned or malformed script and shader IDs. Pass `--imported PATH` to compare against a separate checkout after `godot --headless --path PATH --import`. On the Mac, the uncached first import completed without warnings and preserved all 716 source IDs and all asset import metadata.
