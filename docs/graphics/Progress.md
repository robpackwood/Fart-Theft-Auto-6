# Fart Theft Auto 6 · Gas City
## Graphics production log

[Plan](../Graphics-Plan.md) · [In-game captures](index.html) · [Editable models](sources/)

### After Hours · 3.8.42 beta

[Review 14 pairs in a local browser](index.html#65-slider-crossing) · [In-game tests and captures](3.8.42/README.md)

| [Rain by Slider Palace](index.html#65-slider-crossing) | [The Finger in photo mode](index.html#65-portrait) |
| --- | --- |
| ![Brake lights over a wet crosswalk](3.8.42/compare/slider-crossing.jpg) | ![The Finger in daylight](3.8.42/compare/portrait.jpg) |

### After Hours · Streets and traffic

Build 56 brings the work from 3.8.32 and 3.8.33 together. A right turn out of the precinct, a wet street at night and a food order at a stand each exercise a different part of the new models, driving and character systems.

| [Drive into a bend](index.html#chase-turn) | [Pick up an order](index.html#vendor-serve) |
| --- | --- |
| ![BEAN-01 turning into the avenue](3.8.33/chase-turn.jpg) | ![Handing a customer a checked carton](3.8.33/vendor-serve.jpg) |

[Eight graphics changes](3.8.33/README.md) · [Interactive comparisons](3.8.33/gallery.md) · [Tests](3.8.33/testing.md) · [OpenGL material limit](3.8.32/compatibility.md)

### BEAN-01 and police driving

After Hours 3.8.31 build 54 gives the player's car its own Blender body, cabin, rims, working doors and light assemblies. The repair shop can change its paint without affecting ownership. Police slow for corners according to available grip and keep collision impulses separate from engine speed. Facing a reachable car beside a shop now gives boarding priority.

[Matched views and driving checks](3.8.31/README.md) · [Blender scene](sources/Bean01.blend) · [Driver's side](3.8.31/open.jpg)

### North Pier and the night skyline

After Hours 3.8.30 build 53 adds a tracked vehicle, a working pier, a breakaway invoice mill and a rebuilt turbine hall. In **Tanks for Nothing**, drive over wet concrete and watch the twin trails end at takeoff. The jump target and the driving limits are unchanged.

| [Compare the jump](index.html#pier-leap) | [Compare the skyline](index.html#night-station) |
| --- | --- |
| ![Both tracks in the air over the freight](3.8.30/pier-leap-30.jpg) | ![The 97.3 FM mast under the moon](3.8.30/night-station-30.jpg) |

The skyline has seven new roof designs across 121 towers. Five types of steelwork give 235 tall buildings more depth. Eight suites rendered in Blender Cycles fill connected banks of windows at night. The darkest parts of the glass now reflect the night sky. Losing power cuts the lights in the rooms and stops the station fans, vapour and green reflections.

[Technical notes and editable models](3.8.30/README.md) · [Shadow measurements](3.8.30/README.md#directional-shadows-at-the-waterfront) · [Frame times and launch tests](3.8.30/performance.md) · [Repeat the flight and jump tests](waterfront.md)

### Toot-orial

After Hours 3.8.29 build 52 adds **Hot Drop**, an untimed pizza delivery. Select [Toot-orial on the main menu](3.8.29/main.jpg) for a practice run with a slower loaner car. Keyboard and controller prompts follow the last input you used.

![The first step of Hot Drop, with the pizza pickup and the blue car in view](3.8.29/pickup.jpg)

The [practice map](3.8.29/route.jpg) uses the normal street planner with one destination. You can pan, zoom, back out and confirm the route without switching story jobs. Park inside the ring, deliver the order and improvise a doorbell.

Choose [All Controls](3.8.29/controls.jpg) from Pause or the finish screen to review on-foot actions, driving, phone and GPS, getting around town and camera controls. Each page shows keyboard, Xbox and PlayStation bindings. Choose **Play Again** to repeat the run, **Play Story** for a new campaign or **Continue** to resume your last checkpoint.

The [practice test](../../tests/tootorial.gd) plays through the delivery, checks the five topics, compares the save files and verifies the return to a saved mission.

### Driving GPS

After Hours 3.8.28 build 51 keeps the vehicle facing up at the center of the minimap. The pink route shows the same right turn on approach, partway around the corner and after the turn. These three views come from the packaged Mac game.

![The pink route turns from the right of the car to straight ahead.](3.8.28/driving-gps.jpg)

The map rotates the street and marker layers together. The wind indicator and navigation arrows use the same heading. Reversing and looking over a shoulder leave the heading unchanged. Getting out restores the north-up map. The [atlas tests](../../tests/atlas.gd) check all eight headings and verify that steering in place leaves the route intact.

### Windows skyline

The [Windows 11 drive](3.8.28/windows-skyline.jpg) follows the same route in the x64 release pack under Parallels OpenGL 3.3. The [skyline test](../../tests/skyline_render.gd) checks that the towers, neighborhood homes and furnished rooms each fit within 13 texture slots. The [surface notes](../surfaces/README.md#opengl-building-materials) explain how to rebuild the shared detail layers.

### Heartbreaker’s smile

After Hours 3.8.27 build 50 removes two horizontal adjustments that squeezed the lips inward as the smile opened. The smile now spreads with the cheeks, exposing more of the side teeth. The center opening remains about 6.5 mm in the full smile. The portrait test now checks each side 16 mm from the center, where the previous smile narrowed too quickly.

After Hours 3.8.26 build 49 adjusts Heartbreaker’s mouth in the live character shader. Her lips part first over the front teeth. The lip corners follow the cheeks as she laughs, and the adjustment fades during speech. The front teeth have narrower crowns and a continuous contact at the center. The player selection portrait comes from the updated game.

| 3.8.25 | 3.8.26 | 3.8.27 |
| --- | --- | --- |
| ![Previous full smile](3.8.25/laugh.jpg) | ![Narrower smile](3.8.26/laugh.jpg) | ![Wider smile](3.8.27/laugh.jpg) |

These captures use the same camera, lighting and expression. The [portrait test](../../tests/portrait_render.gd) measures visible enamel at the center of the lips at rest, during the transition, at full smile and again at rest. The 3.8.25 shader kept the center closed at the intermediate pose. The 3.8.26 and 3.8.27 shaders showed about 2.4 mm there and 6.5 mm at full smile on Metal. Both resting poses stayed closed.

### Heartbreaker and city materials · 3.8.25 build 48

[Matched views](../Blender-Night.md#matched-views) · [Local gallery](../../dist/Gas%20City%20-%20Blender%203.8.25/index.html) · [Route results](3.8.25-routes.txt) · [Rail review](3.8.25-rail.txt)

Heartbreaker’s new cheek and jaw contours follow the existing facial animation. Compare her smile, lips, nose, hairline and gold aviators at the same angle and expression. Both leads blend light maps for rest, speech and smiling. Blender produced 93 maps and 44 window layers for this release. All 137 are in the game pack. Its size grew from 3,475,031,192 to 3,730,877,136 bytes, about 244 MiB. The 116 editable Blender projects are separate from the game. All reopened in Blender 4.5.18 LTS.

The full headless run passed 93 of 93 suites. Thirteen affected suites also passed after the last material changes. Nine rendering tests passed on Metal. Ten camera scripts ran against the packaged game. The rail test captured 420 frames at 1280 × 720. In the adjacent frames inspected around brightness peaks, cables, posts, passing lights and the edge of a tower moved through view. No building vanished in those samples. The review covers selected transitions.

The installed universal Mac app passed strict signature verification and the 132-file release check. It launched on Metal with an isolated profile and exited cleanly after 120 frames. This launch used `--skip-warmup` and dummy audio. The opening sequence was checked separately by the title test. Windows packaging remains unchanged.

#### Frame timing on Apple M5 Max

The measurements use Metal, High + RT, VSync and fixed 2560 × 1440 rendering. Each run uses the same six routes of six seconds each. The averages below include every recorded interval. The earlier build has one reference run. The new build has two runs, each in a separate profile.

| Average fps | 3.8.24 reference | 3.8.25 first | 3.8.25 repeat |
| --- | ---: | ---: | ---: |
| Street in daylight | 80.95 | 80.19 | 81.54 |
| Street at sunset | 77.07 | 73.41 | 73.61 |
| Street in rain | 78.99 | 74.91 | 66.21 |
| Rail in daylight | 114.83 | 114.10 | 111.73 |
| Rail at sunset | 115.72 | 108.23 | 111.96 |
| Rail in rain | 99.20 | 108.00 | 102.17 |

One 400 ms interval during the first daytime drive dropped the 1% low to 9.62 fps. The longest interval in the repeat was 33.4 ms. A development build also had a 419 ms pause elsewhere on this route. Its cause remains open. Rain on the street was slower in both runs. These short samples do not predict sustained performance on another machine.

The Mac OpenGL Compatibility renderer still reports a 4,096 entry limit for per-instance shader data when the full city loads. This reproduced on 3.8.24. Use Metal on this Mac. The Windows build was not tested in this pass.

### Pizza Butt and the city opening · 3.8.24 build 47

[South Breeze](views/pizzaRoad0.jpg) · [Port Puff at night](views/pizzaNight.jpg) · [Inside](views/pizzaBooths.jpg) · [Blender source](sources/Pizza%20Butt.blend)

Three two-storey properties became single-storey restaurants. That keeps 2,160 entrances and all 542 towers. There are now 1,887 buildings with elevators and 10,511 upper floors. The two roof tiers form one shared mesh with three distance levels of 5,052, 3,812 and 468 triangles. The sign faces sit beyond the eaves. The front door, curb service, map pin, stop lights and weather use the same systems as the other roadside restaurants.

Run [pizzeria.py](../overnight/pizzeria.py) with the Blender Python environment, then run Godot with `--headless --path . --script res://docs/overnight/pack_pizzeria.gd`. The packer checks normals, bounds and index counts and writes `assets/detail/pizza-butt.res`. Copy the editable file from `.build-tools/overnight/pizza/Pizza Butt.blend` to the sources folder. To check a signed game on Mac, run `bash docs/graphics/pack.sh pizzaFinal pizza_fit` in the workspace with the local Godot tools installed.

The universal Metal build passed strict signature verification and the 132-file release manifest. The Stores map test routed all 35 restaurants to clear curbs. The three new stops passed the driving and payment checks, and the player can also order at the counter.

The normal opening now shows eight city and car views. East Bank leads the rotation. The Settings performance tile shows Slider Palace on a rainy night. The player cards use real-time captures, with the original illustration retained separately for the next modeling pass.

### Playable checkpoint · After Hours 3.8.20

The signed universal Mac app is at the original [Metal HD 8.2 path](../../dist/Gas%20City%20-%20Metal%20HD%208.2.app). The signed 3.8.19 bundle is retained locally. The 132-entry distribution manifest verified after installation. This checkpoint covers the four mission models, water interaction and the first shadow savings. Both trailer files are unchanged.

**Continuity** · The 3.8.19 roof, train and plant fixes carry over. [The seven camera passes](../overnight/rail_review.gd) sample both train sides, an underside crossing, the track, the bridge, the reverse flight and wet rails. [Frame differences](rail-review.txt) compare 420 consecutive samples at 30 Hz. The strongest local changes reviewed include running lights, a bridge cable and foreground objects passing the camera. I found no repeat of the rooftop jump in the reverse sample. The [comparison script](motion.py) also flags motion. It cannot certify a clean encode. Repeat the checks on the final game and movie.

### Metal measurements

Godot 4.7.2, M5 Max, 2560 × 1440 render and output, High + RT, VSync on, automatic scaling off during comparison. Each segment runs six seconds with warm-up excluded. The [standalone app quick check](3.8.20-render-report.txt) averaged 76.4, 64.8 and 69.6 fps. The longer test drives the signed app's PCK through the same engine version to allow external instrumentation. It uses seed 127, fixed 60 Hz simulation, live vehicles and people and the moving train. It requires a submitted draw for every sample.

| Route | 3.8.19 fps | 3.8.20 fps | 3.8.20 slowest 1% | 3.8.20 worst second |
| --- | ---: | ---: | ---: | ---: |
| Street · day | 65.20 | 68.09 | 30.52 | 54.44 |
| Street · sunset | 64.64 | 59.60 | 28.19 | 52.59 |
| Street · rain | 58.68 | 60.38 | 28.16 | 51.55 |
| Train · day | 101.04 | 104.57 | 44.16 | 97.90 |
| Train · sunset | 84.27 | 86.49 | 38.06 | 73.92 |
| Train · rain | 79.01 | 82.55 | 34.37 | 70.84 |

Table values are means of the two [old](3.8.19-paired.txt) and two [new](3.8.20-paired.txt) passes run in A–B–B–A order. The first groups of three runs gave street medians of [65.77, 66.77, 64.83](3.8.19-routes.txt) and [63.78, 60.97, 58.77](3.8.20-routes.txt). Variation is large enough to mask small improvements. The 60 fps goal remains open, especially at sunset and in rain. Keep the worst one-second window and slowest 1% visible alongside averages.

[Paired effect tests](feature-cost.txt) suggest daytime indirect lighting and shadows and wet reflections are worth investigating. Device utilization is system-wide. Metal returned zeros for Godot's per-viewport GPU timings so these are marked unavailable. CPU submission and elapsed frame timing remain useful. At Gust Avenue sample 0.409, simplifying only shadow casters on palms, signals and secondary faces reduced shadow triangles from 1,696,010 to 955,372. Visible model detail remains unchanged. The rain pass here has no directional shadow triangles.

To repeat, use a new tag for each run. The test profile and saves stay under `.build-tools/graphics/profiles`.

```sh
for i in 1 2 3; do bash docs/graphics/route.sh "review_$i"; done
python3 -B docs/graphics/timing.py review_1 review_2 review_3
bash docs/overnight/run.sh current motionReview docs/overnight/rail_review.gd
.build-tools/native/model-arm/bin/python -B docs/graphics/motion.py motionReview
```

### Model handoff

Original Gas City meshes and procedural materials, built in Blender 4.5 with its built-in lettering. The editable files use metres and Blender Z up. Runtime coordinates use Y up. The export combines each prop into one indexed surface with two further distance levels. [Sculpting helpers](sculpt.py) retain the individual parts, the rig and vertex pigment. [Finishes](finish.py) bake height derivatives in RG, roughness in B and surface variation in A. [Import](import.gd) checks finite coordinates, unit normals, bone weights and all three index ranges before saving compressed resources.

| Source | Origin and behavior |
| --- | --- |
| [Bottlenose](sources/Bottlenose.blend) | 2.66 m, seven joints, 25,904 / 8,344 / 1,852 triangles. The root follows the existing swim route. Flukes, head and flippers pose from the same clock as banking, spray and breath. No new solid obstacle. |
| [Fuel](sources/Fuel.blend) | Origin at grip, scaled to 0.768 in the actor's hand. Grip offset in hand coordinates is (−0.031, −0.074, −0.004) m. AABB base rests on counter and stunt mark. The pickup and drop use the existing stunt triggers. |
| [Chili](sources/Chili.blend) | Waterline datum. Nine floating pickups use the original contact distance. Labels, rims, dents and pull tabs move with the surface ripple. |
| [Beans](sources/Beans.blend) | Base on concrete, original three comic-scale targets and marker positions. The art adds no collision bodies. |

Run the Blender generators with the project's local Python environment. Rebuilding replaces the generated source files. Save manual sculpt edits separately before regeneration.

```sh
for part in bottlenose containers tins delicacies pests maritime wildfowl finish; do .build-tools/native/model-arm/bin/python -B "docs/graphics/$part.py"; done
engine=".build-tools/native/Godot.app/Contents/MacOS/Godot"
"$engine" --headless --path . --script res://docs/graphics/import.gd -- Bottlenose Fuel Chili Beans Hoagie Gherkins Roach Queen Bait Fogger Port Starboard Ladder Mallard Duckling
"$engine" --headless --path . --script res://docs/graphics/maps.gd
```

Regression checks passed for Critical Ass, pier, stunt, street visibility, junctions, metro, detail and swim stroke. [The gameplay camera script](../overnight/pod_fit.gd) also covers the hand grip, the dolphins and water contact, all nine chili tins and the three pier targets. WebKit verified the gallery controls and width at 1366 and 390 pixels.

### Mission art · 3.8.21

The [signed Mac app](../../dist/Gas%20City%20-%20Metal%20HD%208.2.app) passed the [isolated quick check](3.8.21-render-report.txt) at 93.0, 74.8 and 69.4 fps. This single run is not a sustained frame-rate measurement. 3.8.20 remains available as a signed fallback. The manifest and WebKit checks passed for this checkpoint. The gallery now contains 45 full-size game captures.

| Interactive scene | Geometry and checks |
| --- | --- |
| [Silent But Deli](index.html#supper) | [Hoagie](sources/Hoagie.blend) and [Gherkins](sources/Gherkins.blend). Model origins are under the paper and jar base. The paper is 0.536 m wide on the longest order. Shorter orders scale to 62% and 81% along the tray. The counter, trays and pantry share the same mesh. Labels, preserves and a reflective coating share one opaque surface. |
| [Pest in Peace](index.html#royal) | [Workers](sources/Roach.blend), [queen](sources/Queen.blend), [bait](sources/Bait.blend) and [empty pump](sources/Fogger.blend). Feet at zero, body faces −Z. The pump rests on the washing machine. The two swarm draws retain the mission’s 63 workers and single queen. The mission clock drives the tripods, antennae and body lift. Cleared plates and crumbs disappear together. |
| [Garden](index.html#mallard) | [Mallard](sources/Mallard.blend) and [duckling](sources/Duckling.blend) face +X. The mallard rotates at the pond waterline. The chick’s origin lies between its feet. The tens digit of each surface code selects the articulated region. The units digit selects the feather, bill or eye finish. Existing calls, splash, permit and six paths remain in place. |
| [Channel](index.html#wash1) | [Port](sources/Port.blend) and [starboard](sources/Starboard.blend) markers pivot at mean water level. The [ladder](sources/Ladder.blend) starts at the top rung, 29 rungs spaced 0.307 m apart. The 16 marker anchors, shipping routes, climb position and collision logic remain unchanged. Ship wakes use the same clock as the waves. |

These are render meshes. Existing mission simulations and triggers control contact. Each source has a single surface in the game, with three authored levels of detail. The additional views come from [deli delivery](../overnight/deli_fit.gd), [the occupied cottage](../overnight/pest_fit.gd) and [the pond and channel](../overnight/sea_fit.gd). The camera tests use isolated saves and drive mission actions directly. Independent keyboard and controller tests cover the inputs.

The shifts, counter, burglary, pest, pond, harbor, Critical Ass and swim checks passed. The camera tests cover all three tray sizes, the aerial phase of the ducklings’ hop, both ship types, the approach between the fenders and the ladder exit. The deli capture process emitted a single ObjectDB warning on shutdown. The separate shifts and counter checks passed without that warning.

### Roads, architecture and fleet · 3.8.22

Use [the same crossing](index.html#avenuewalk) in daylight and [night rain](index.html#avenuerainwalk). Road crown, wheel paths, gutters and drain proximity vary the depth and extent of the reflections. The shader skips the wet trace where the surface has drained. The road grain, curb and sidewalk keep their own scale.

[Windows and masonry](index.html#glass) share a recessed reveal and a darker inner edge. Sill deposits, eave shelter and damp courses follow the building. Tapered pipes stand out from the wall on brackets. More distant buildings vary the glass in groups of adjoining rooms. The street, bridge and storefront checks cover entrances, traffic, trim, shadows, sight lines and all 17 bridge decks.

[Three-panel roof](index.html#solar) · Original [Blender source](sources/Solar.blend) and [builder](solar.py). Origin at the two runners, 966 / 240 / 36 triangles. Visual only. The [Metal check](../overnight/roofcheck.gd) compared the transformed bounds to live roof slabs. All 1,609 air handlers are supported with a minimum 115 mm margin. It also checked clearance at 66 masts and all 361 panel racks. No additional colliders or changes to walking routes.

[Fleet](index.html#body02) · Each shadow reads the chassis dimensions and transformed wheel centres, including the wagon inset. The inside and outside wheels follow separate angles on a turn. Shared materials add sidewall moulding, layered paint reflections, angle-dependent glass, lamp optics and seat seams. The close and moving camera checks use [the same vehicles](../overnight/fleet.gd) as the player. The door check exercised 26 halves across all eleven models.

### Cast and contact · 3.8.22

[On foot and in the car](index.html#fingerDayFront) · The [camera comparison](../overnight/cast_fit.gd) uses both wardrobe choices with breathing and gaze held at a common point. Daylight, sunset and night each have front, three-quarter, side, walking and driving views. The player still has the original rig, voice and wardrobe choices. The dark blue iris now keeps a small reflection as it recedes. Heartbreaker's smile lifts her cheeks and relaxes for speech. The glasses remain attached in the cabin. The shirt binding moves less than the fabric above it and follows the lead knee over the jeans. Heel and toe heights contribute separately to contact shading. Driver hands follow the two radii of the tilted steering wheel. The same seated shader serves traffic.

[Climb](index.html#rung2at39) · The first test caught a palm over 10 cm from a rung centre. The foot now begins its push before the hand closes. The arm socket lifts, fingers uncurl during transfer and the last reach moves out to the rails. The [30 Hz test](../overnight/rung_fit.gd) measured 83 support frames per player before the rail transition. Maximum radial error at the palm marker was 4.46 mm against the 45 mm sleeve. This measures the support hand, not individual finger collisions.

The gallery has 70 full-resolution views. WebKit exercised the buttons, keyboard navigation targets, previous and next wraparound and deep links at widths of 1,366 and 390 pixels. Still images represent the individual development passes. The final release checks below exercise the assembled game.

### Signed release review · 3.8.22 build 45

The game name remains **Fart Theft Auto 6: Gas City**. The local export contains arm64 and x86_64 code. Godot 4.7.2 on Apple M5 Max, Metal Forward+, High + RT, VSync on, 2560 × 1440 render and output. The [executable check](3.8.22-render-report.txt) used a separate save and averaged 75.1, 68.1 and 71.0 fps by day, at sunset and in wet night traffic. Its slowest 1% measured 58.9, 34.2 and 37.9 fps.

The release launcher does not run external camera scripts. [Pack checks](pack.sh) and [drive measurements](route.sh) open its signed PCK in the matching Godot engine. The route comparison holds resolution fixed and excludes warm-up. The normal player keeps the existing automatic resolution option. Each segment lasts six seconds.

| Median fps by segment | [Initial 3.8.19](3.8.19-routes.txt) | [Three runs of 3.8.22](3.8.22-routes.txt) | 3.8.22 slowest 1% | 3.8.22 worst second |
| --- | ---: | ---: | ---: | ---: |
| Street · day | 65.77 | 63.13 | 29.30 | 50.76 |
| Street · sunset | 66.77 | 64.67 | 32.33 | 58.19 |
| Street · rain | 64.83 | 51.78 | 22.58 | 39.45 |
| Train · day | 106.42 | 100.54 | 44.60 | 94.43 |
| Train · sunset | 103.15 | 100.13 | 48.78 | 90.44 |
| Train · rain | 102.38 | 79.41 | 31.49 | 57.55 |

The 60 fps target remains unmet in some conditions. The three wet street passes measured 80.48, 49.31 and 51.78 fps. A Windows VM was running Podman tests on the host. The tests shared system resources and the background workload was uncontrolled. These measurements describe that session. They cannot separate the effect of the VM from render cost, and the earlier baseline came from a different time. Metal did not return GPU timing through Godot. The GPU column is marked unavailable.

**Verification**

- The isolated [camera passes](../overnight/continuity.gd) exercised the forward flight, track, live towers and outage directly from the game pack. The [seven motion sequences](3.8.22-rail.txt) contain 420 consecutive frames in total. The largest changes were running lights, a tower moving past the camera, a shop window, bridge rigging and rain. Adjacent frames at the peaks showed continuous movement. The sampled reverse flight showed no repeat of the original roof jump.
- [Swimming](../overnight/pod_fit.gd) checked the pod at the waterline and the boost cans in the packaged channel. [Critical Ass](../../tests/critical_ass.gd) exercises the outage, climb, checkpoints, resumption, repair and return to free roam. Fumes stop at shutdown and remain off during partial restoration.
- The 31 isolated scene tests passed. City and driving covered detail, street visibility, street objects, street, open city, island, coast drive, drive, races, traffic flow, junctions, fleet, motor pool, boarding and metro. Cast and missions covered cast, portraits, performers, footwork, locomotion, principals, wardrobe, Critical Ass, swim stroke, pier, stunt, pest control, shifts, counters, pond flock and harbor. The facade, railway and river span checks are helpers exercised by island, junctions and metro.
- Three additional Metal render tests passed for the skyline, portraits and motor vehicles. The sample cameras are repeatable scripted runs with separate profiles. They do not cover every combination of player controls, wardrobe, time and camera position.

### Roadside restaurants · 3.8.23 build 46

The game has **18 Slider Palaces** and **14 Taco Huts**. The 29 downtown restaurants stayed put. Three ordinary apartment lots now hold a single Slider Palace each in [Port Puff](index.html#portPuffRoad), [Windward Heights](index.html#windwardRoad) and [Belcher Bay](index.html#belcherRoad). Look for the oversized slider above a blue fascia. The restaurants in the opening and alternate menus use the same [lettering](placard.gd) on each cover. [Diners.blend](sources/Diners.blend) contains the updated Taco Hut badge. The internal store keys still match existing save data.

**Finding a refill** — Press M or D-pad Up, choose Nearest Slider Palace and follow the route. The nearest branch is computed from the vehicle when driving. The map uses the same curb for directory, delivery and Air inspection waypoints. Pull up in a car and use Q or Square.

**Play checks** — [Roadside](../../tests/roadside.gd) leaves the pedestrian at the origin, moves the car between districts and verifies selection, collision, walk-in clearance and a complete route to the correct curb. Air inspection and Crave Crate Express each started at all three outlets. The directory, tax, locals, counters, open city, island, thresholds, coast drive, atlas, street visibility and street object checks passed. The lift test visited 542 towers in 1,122 trips. The three substitutions leave 2,160 entrances, 1,890 multistory buildings and 10,514 upper floors, with 1,606 air handlers and 360 solar racks on outer rooftops.

**Render checks** — The menu test checked both covers, settings, four aspect ratios and the return from the alternate view. Restaurant and junction passes included 128 glazed corner pieces, 96 side signs, 269 display cases and 101 wall condensers. The [75-view gallery](index.html) passed at 390 and 1,366 pixels wide. Signed game data supplied the [diner](../overnight/palace_fit.gd), swim, flight, plant and [rail](3.8.23-rail.txt) passes. The dry camera peaks match 3.8.22. In the rain, frames 42–44 show a bright track light passing beneath the car.

**Performance context** — Two more passes each of [3.8.19](3.8.19-shared.txt) and [3.8.22](3.8.22-shared.txt) in alternating A–B–B–A order averaged 55.28 and 50.80 fps on the rainy street while the Mac shared resources with other work. The later [3.8.23 app check](3.8.23-render-report.txt) measured 99.7 fps by day, 92.5 at sunset and 81.7 at night in rain. It rendered at 2560 × 1440 and output at 3024 × 1701. The wet 1% low was 58.9 fps. These are short runs with different conditions. They cannot establish a speedup from changing any one setting.

The [final fixed-resolution run](3.8.23-routes.txt) on the signed pack used 2560 × 1440 render and output, High + RT and VSync. The 60 fps target was met on average on this pass. The short dips and the earlier slow runs are why this is a target, not a guaranteed minimum.

| Weather | Gust Avenue fps | Street 1% low | Slowest street second | Rail fps | Rail 1% low |
| --- | ---: | ---: | ---: | ---: | ---: |
| Day | 85.83 | 41.81 | 79.32 | 118.59 | 55.69 |
| Sunset | 77.90 | 39.61 | 72.63 | 117.33 | 57.35 |
| Night rain | 78.49 | 37.89 | 67.66 | 115.31 | 54.12 |

Build 46 passed strict local signature validation and the 132-entry release manifest. The signed 3.8.21 app is retained as a fallback outside the release directory. Trailer sources are frozen at 3.8.23. [Capture and playback instructions](../overnight/film/README.md) use a separate work folder and save profile for each scene.

### The Final Cut · 3.8.23 first edit

All 62 shots come from 13 new gameplay recordings using the frozen 3.8.23 export source in Godot 4.7.2 on Metal. Fixed 30 and 40 Hz capture produced 13,775 frames in isolated profiles. The 30 fps edit retains the deep narration, original game voices and jokes. It includes Silent But Deli, both camera angles inside the extermination house, the swim and the power restoration. A slow push into the in-game Jobs phone keeps the selected job readable while the simulation pauses. Only the logo with **The Final Cut** appears over the moving rainy city at the end.

The [opening analysis](3.8.23-opening.txt) matches frame 45 and frame 81 to the original take with zero frame offset in either encode. The rooftop rooms remain visible through the adjacent frames. The biggest brightness change in the close train pass at frame 182 was a sunlit vertical edge moving in from the left. Frames 250–252 show the buildings moving continuously past the elevated line. This review samples the specified trouble spots.

Both files passed the [decoder and timing checks](3.8.23-movie.txt). Each runs 120 seconds with 3,600 frames at 1920 × 1080 and 48 kHz stereo AAC audio. The 74.5 MB H.264 High 4.0 phone copy preserves the master audio bit for bit. The master measured −14.7 LUFS integrated and −0.8 dB true peak. All 31 spoken lines matched the caption timeline. The 40 cues include nonverbal sounds. No frozen or unintended black segment exceeded the thresholds in either file.

Two muted AVPlayers on the Mac each sampled all 3,600 frames at normal playback speed with no gaps. The files were tested with Apple media frameworks on macOS. Physical iPhone playback remains unverified. The previous movies and captions are preserved outside the release folder. The published copies match the checked files by SHA-256.

### The Final Cut · 3.8.23 action edit

The revised two-minute trailer uses 93 shots from 20 recordings of the same game build. Nine new takes cover the wedding, Gas Dash, fair, two police sequences, tank and stunt work. Extermination is one blast in the house. The clock gag lasts two seconds. The blackout cuts from the swim to a single shot on the emergency seat and the lights coming back on. At 85 seconds, 41 rapid shots lead to the logo over the rainy skyline.

The deep narrator returns alongside the game's dolphin calls and new deadpan exchanges recorded for the trailer. All 36 spoken lines matched the 50-cue caption file. Both movies passed the [opening, audio, decoder and playback checks](3.8.23-action.txt). The mix measured −14.7 LUFS and −1.1 dB true peak. The phone copy preserves the mastered AAC audio. Both players on macOS observed all 3,600 frames with no sampling gaps. Physical iPhone playback remains unverified.

[Master · 443.6 MB](../../dist/Gas%20City%20-%20The%20Final%20Cut.mp4) · [iPhone · 74.7 MB](../../dist/Gas%20City%20-%20The%20Final%20Cut%20-%20iPhone.mp4) · [English captions](../../dist/Gas%20City%20-%20The%20Final%20Cut.srt)

The [next Blender plan](../Blender-Plan.md) is proposed work. It starts with a playable Port Puff block and a comparison against this build.
