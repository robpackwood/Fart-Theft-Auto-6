# Gas City · 3.8.42 beta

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
