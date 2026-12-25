# Street Details

[Open the offline gallery](../../dist/Gas%20City%20-%20Street%20Details/index.html). Choose a street view or a car, move the divider or use **Before** and **After**. **Full size** opens a 2560 × 1440 frame. The controls also work by keyboard. The address bar follows the selected scene, so you can bookmark a comparison or jump to the [Marine tower](../../dist/Gas%20City%20-%20Street%20Details/index.html#marinepier) or the [rain reserve](../../dist/Gas%20City%20-%20Street%20Details/index.html#reserve). Open **Editable Blender scenes** below the thumbnails for the models and baked displays.

### Viewing the changes

Use the subject buttons for an overview. The collection menu lists the views for each subject. Select **Cars** and choose the same vehicle from the front, rear, wheel and headlight collections. The viewer retains the vehicle index. The opening Gust Avenue views keep the player, pedestrians and traffic visible. These use fixed simulation steps in both versions. The first frame uses the actual on-foot camera. Car-only views use one consistent street position.

### Checking the release

The Mac regression script uses the standard suites in `Test-GasCity.ps1`. The Mac export must be staged with the current source first. Change the run name for each invocation. A run creates an APFS clone in `.build-tools/overnight` with a clean per-test home. There are two lighting tests, one each for the compatibility and Forward+ settings. Headless checks do not draw a frame. Use the Metal tests for actual graphics.

```sh
python3 -B docs/overnight/regression.py releaseChecks
bash docs/overnight/run.sh current metalCars tests/motor_render.gd --expected-renderer=forward_plus --save
bash docs/overnight/run.sh current metalStreets tests/street_render.gd --expected-renderer=forward_plus --save
bash docs/overnight/run.sh current metalFronts tests/skyline_render.gd --expected-renderer=forward_plus --save
```

## How the models work

- **Wheels.** The City Sedan, both sports cars, the two beaters, Whiff, Wind Breaker, Cirrus, Lil Rip, Haul Ass and the wagon each use a different casting. The ten sedan-based models have a rotating disc and stationary brake saddle. The estate has its own dished wheel. Both handed meshes and their street index buffers are packed into one resource. The steering pivots, suspension and tire contact radii are unchanged.
- **Distant traffic.** Cycles renders an orthographic sheet from the same castings. Once the 24 m wheel cutoff is reached, one shared texture supplies the correct face for each street wheel and horizon vehicle. The vehicle shader selects the cell using the second UV coordinate. Geometry at this distance is simplified and the wheel image does not spin.
- **Bodywork.** The eight modern bodies are drawn with the existing paint, glazing, trim, front lights and rear lights. The Blender stage forms the lamp optics, exhaust outlets, grille and glass surrounds on sample curves from the same coachwork generator as the street vehicles. The original shell remains the fit reference in the Blender scene. Its shape, impact zones and live materials stay with the chassis.
- **Older vehicles.** The two battered cars have distinct roof baskets, weathered bumper hardware and separate lamp calibration. Their lightweight roof racks are merged into the horizon cars. The wagon has its own rounded bumpers, trim, quad headlamps, mirrors and brake light lenses.
- **Vortex V12.** The near vehicle's front running lights follow the original body return. A curved guide uses the local perpendicular to keep its lens width through the turn. The body trim carries the backing, rim and gasket. Both door bakes include the fixed nose. The boarding test checks the vertices, colors and indices against the parked car.
- **Opening the doors.** The game streams the left and right door sections separately. Regenerate these sections after the source meshes change, including when material slots move. The moving section and the parked car must be from the same bake.

## Rebuilding locally

Run from the project root. This pass used Blender 4.5.18 LTS via the workspace Python environment and Godot 4.7.2. The scripts create new files in `.build-tools/overnight` and replace the corresponding packed resources under `assets/detail`. Files are in metres. The Blender scene uses Z up. The triangle writer in `docs/detail/parts.py` exports Y up with clockwise triangles, split normals and sRGB colours.

```sh
root="$PWD"
export HOME="$root/.build-tools/overnight/compiler"
export CFFIXED_USER_HOME="$HOME"
mkdir -p "$HOME/Library/Application Support"
bpy="$root/.build-tools/native/model-arm/bin/python"
engine="$root/.build-tools/native/Godot.app/Contents/MacOS/Godot"
"$bpy" -B docs/overnight/wheels.py
"$bpy" -B docs/overnight/bake_wheels.py
"$engine" --headless --path . --script res://docs/overnight/pack_wheels.gd
"$engine" --headless --path . --script res://docs/overnight/coach_patterns.gd
"$bpy" -B docs/overnight/coach.py
"$bpy" -B docs/overnight/coach_cavity.py
"$engine" --headless --path . --script res://docs/overnight/pack_coach.gd
"$bpy" -B docs/overnight/heritage.py
"$engine" --headless --path . --script res://docs/overnight/pack_heritage.gd
```

The generated Blender scenes are editable source snapshots. For a repeatable change, update the corresponding generator. Rerunning a generator replaces its scene in the work folder. The packers consume its triangle output. The Mac app only needs the packed resources.

Use a fresh tag per test. The runner creates a private copy from `.build-tools/native/release`, with its own test saves. It syncs current project assets before each new test. The initial baseline copy is retained for comparison. The door bake writes to the test copy, so transfer the results back before starting a new test.

```sh
bash docs/overnight/run.sh current newDoors tests/bake_doors.gd &&
  cp .build-tools/overnight/current/assets/doors/*.res assets/doors/
bash docs/overnight/run.sh current checkDoors tests/boarding.gd
bash docs/overnight/run.sh current checkFleet tests/fleet.gd
bash docs/overnight/run.sh current checkLights tests/motor_render.gd
bash docs/overnight/run.sh current newFleet docs/overnight/fleet.gd rear
bash docs/overnight/run.sh current newRain docs/overnight/fleet.gd rain bodies rear
bash docs/overnight/run.sh current newRun docs/detail/measure.gd --benchmark 1440p
python3 -B docs/overnight/gallery.py --wheels newFleet --fleet newFleet --heritage newFleet
swift docs/overnight/gallery.swift
```

## Street-facing displays

Each bay uses the existing pair of 768 × 576 layers. Blender lights the foreground and interior together and renders the two separately using camera visibility. This keeps contact shadows on the rear layer while the furniture in front can move across the view. The game measures the display opening in metres. A narrower opening shows less of the same room. The door uses the back layer of its shop, and entering a shop still loads its interactive interior.

Rebuild the original office and apartment sets first using [the surface instructions](../surfaces/README.md) if the source images in `.build-tools/surfaces/windows` are missing. Then use the environment from the local build above. With no room arguments the packer reads apartments and offices from the surface set and retail rooms 8–15 from the new Blender scenes. Explicit room numbers after `--` select only those replacements when comparing versions.

```sh
"$bpy" -B docs/overnight/shops.py
"$engine" --windowed --path . --script res://docs/surfaces/windows.gd
bash docs/overnight/run.sh current projectionCheck docs/overnight/projection.gd --save
bash docs/overnight/run.sh current displayCheck tests/surfaces.gd
bash docs/overnight/run.sh current restaurantCheck tests/restaurant_render.gd
bash docs/overnight/run.sh current counterCheck tests/counters.gd
bash docs/overnight/run.sh current displayViews docs/overnight/bays.gd all
```

The projection test replaces the window texture in a test scene with a measured red square. It checks aspect ratio on both planes and compares their projected widths at a distance of three metres. It also checks that both washing machine loads move, their frames stay still and holding the clock stops the animation.

## Upper windows and balcony gardens

The five frames share the openings and locations of the original panes. The stone sill, glazing bars, pressed metal and shutter hardware are close-up geometry. The street and distant index buffers retain the major contours. Blender measures occlusion around the rebates and hardware. Shading in the game samples that result with the existing shared limestone, metal and timber finishes.

The planter widths are 2.08, 1.41 and 1.77 metres. Their three mesh levels use the same planting positions. The full set has folded leaves, ribbed petals, rivets and recessed soil. Only plant tissue bends with wind. The clock used in photo mode also controls the plants. The railing is a separate open profile behind the plants.

```sh
"$bpy" -B docs/overnight/casements.py
"$engine" --headless --path . --script res://docs/overnight/pack_casements.gd
"$bpy" -B docs/overnight/windowboxes.py
"$engine" --headless --path . --script res://docs/overnight/pack_windowboxes.gd
bash docs/overnight/run.sh current windowCheck docs/overnight/openings.gd all
bash docs/overnight/run.sh current curveCheck docs/overnight/pavilion.gd all
bash docs/overnight/run.sh current buildingCheck docs/overnight/streetscape.gd all
bash docs/overnight/run.sh current roadCheck docs/overnight/paving.gd all
```

The curved shop glass and upper pavilions use the same window library as the flat walls. Each arcing pane spans a single room. Its position behind the glass is measured from the chord joining the window jambs. Reflections follow the outside surface. A second set of night views in `pavilion.gd` exercises the cheaper reflection path.

## Road surfaces and shop trim

`Foundry.blend` contains the moulds for the road grates, service covers and tactile paving. The fine relief maps retain the bevels on the cheaper in-game pieces. `Aggregate.blend` holds a 1.16 metre sample of crushed stone. The baked texture repeats under the existing lane paint and wetness shading. The curb profiles and parking stops keep the original street collision and quest positions. The shopfront geometry takes the colours of each business and shares the same door dimensions with the working hinges.

```sh
"$bpy" -B docs/overnight/foundry.py
"$bpy" -B docs/overnight/emboss.py
"$bpy" -B docs/overnight/aggregate.py
"$bpy" -B docs/overnight/bake_aggregate.py
"$bpy" -B docs/overnight/curbs.py
"$bpy" -B docs/overnight/storefront.py
for part in foundry aggregate curbs storefront; do
  "$engine" --headless --path . --script "res://docs/overnight/pack_${part}.gd"
done
```

## Office towers and rooftop equipment

The six core towers have 328 fitted window openings. Each family uses one repeated window mesh, one continuous shaft and roof assembly, and a separate warning light. The cap, tapered antenna and lens share the original clearance above the top floor. Keep the opening count, floor heights and orientation in `offices.py` in sync with `city.gd`. The lower decks of stepped buildings stay clear.

On the other roofs, `mechanical.py` builds twin condenser banks, an exhaust hood, a riveted rain tank and sawtooth factory skylights. The tank and vent signs remain real labels. The roof material packs height, mineral reflectance, water retention and lap seams in a four-channel texture. The Blender scene shows a 4.32 m square with four rolls of felt. The game uses the same material on wet and dry decks.

`roof_parts.gd` checks the footprint, normals, finish and motor count before packing each mesh. All three levels of detail share the same origin. The second UV coordinate of each moving vertex holds the centre of its rotor. The shader respects the photo clock and local power supply. The graphics suite renders all three fan meshes on both Metal and Compatibility, comparing pixels at different times, with the clock held and with power cut. The Blender export also updates [Roof Plant.blend](<../graphics/sources/Roof Plant.blend>). The island test checks the sightline to the photo-tour tank.

```sh
for part in membrane offices mechanical; do
  "$bpy" -B "docs/overnight/$part.py"
  "$engine" --headless --path . --script "res://docs/overnight/pack_${part}.gd"
done
bash docs/overnight/run.sh current motors docs/overnight/condenser.gd --save
bash docs/overnight/run.sh current skylineCheck tests/skyline_render.gd
bash docs/overnight/run.sh current islandCheck tests/island.gd
bash docs/overnight/run.sh current officeCheck docs/overnight/rooflines.gd all
bash docs/overnight/run.sh current deckCheck docs/overnight/decks.gd all
```

## Outer districts

The city fits a graded set of 16 cladding, glass and trim palettes to the existing addresses. The same glass tint follows a building through every setback. The Metal renderer adds two arrays of 1024 × 256 linear textures to the existing stone and glass shader paths.

- **Window Profiles.blend** contains three sections for each of the mill, apartment and curtain wall systems. The last layer holds all three slim glazing bars. Each section is sampled at 0.5 mm, then filtered to 2 mm pixels. The channels hold relief, shaded brightness, the trim mask and coverage. The shader fits them to the live openings and retains the stonework over the arches.
- **Parapets.blend** contains four courses and two grille shapes. The channels hold brightness, metalness, neutral tint and height. A whole number of panels spans each slab. The roof shader keeps a strip of tiles beside the mineral sheet.
- **Air Handler.blend** contains three levels of one assembly. The scale comes from the actual bearing surface, including stepped and offset roofs. Three fan motors leave clearance for the antenna. The cabinet, fan wells and flue share one mesh per level. The game batches the units by district. The close view carries 8,332 triangles, the intermediate view 1,196 and the distant view 60. Only the closest view draws moving blades.

Use a graphics device for the array packer. The dummy renderer can save an empty array. The packer reloads both arrays and checks every byte of every mip level. The geometry packer can run headless.

```sh
"$bpy" -B docs/overnight/skyline_trim.py
"$bpy" -B docs/overnight/skyline_edges.py
"$bpy" -B docs/overnight/airhandler.py
"$engine" --windowed --resolution 480x270 --rendering-method forward_plus --script res://docs/overnight/pack_profile.gd
"$engine" --windowed --resolution 480x270 --rendering-method forward_plus --script res://docs/overnight/pack_profile.gd -- edges
"$engine" --headless --path . --script res://docs/overnight/pack_airhandler.gd
bash docs/overnight/run.sh current profileCheck docs/overnight/profiles.gd --save
bash docs/overnight/run.sh current stripCheck tests/skyline_render.gd
bash docs/overnight/run.sh current roofSupportCheck docs/overnight/roofcheck.gd all
bash docs/overnight/run.sh current skylineSurvey docs/overnight/skyline.gd all
```

The profile test compares the same glass with and without the Blender sections from 7 m and 178 m. The rooftop test reads the installed instance transforms on Metal. It checks for a matching slab top at each set of feet and checks that the rotor discs clear the antenna. The `reference` flag in the original 3.8.0 capture uses the same camera position without requiring the new geometry.

## Coconut palms

The original placements share one tree across the 44 core plantings and 1,524 island palms. Open **Coconut Palm.blend** for the fully modelled plant and four hidden collections of progressively simpler geometry. The 23 leaf axes share their curves across levels. The near tree has folded blades, old frond bases, three clusters of fruit and fluted bark with growth scars. The medium and distant meshes meet at an identical set of 604 triangles. Both share a wind envelope. The original camera collision and visibility ranges stay in place.

The X coordinate of the first UV set separates bark, blades, ribs, leaf bases and fruit into two-unit bands. The second UV set carries distance from the base of a frond and a unique phase for its motion. The palm shader takes wind, weather and the game clock. Pausing for a photo holds the leaves still. The motion test draws a single tree and checks pixel differences in the wind, when paused, after rain and across the visibility switch. It also reports the visible triangle count at each distance.

```sh
"$bpy" -B docs/overnight/palms.py
"$engine" --headless --path . --script res://docs/overnight/pack_palms.gd
bash docs/overnight/run.sh current palmMotion docs/overnight/palm_motion.gd --save
bash docs/overnight/run.sh current palmCheck tests/detail.gd
bash docs/overnight/run.sh current palmRange tests/street_visibility.gd
bash docs/overnight/run.sh current palmSurvey docs/overnight/palms.gd all
```

## Traffic signals

All 25 intersections use the same pair of Blender signal posts with six opposing lenses on each post. Both sides of the road share one phase per post. On the second UV set, X selects the material and Y holds ambient occlusion baked from the mesh. The outward lens faces alone occupy channels 1 through 3. The curb indicator, street lamp and pedestrian display use 4 through 6. Extra hardware appears within 23 m of a post, with a 2.5 m margin. The visor rims, bolts and speaker grilles have no active components and cast no additional shadows. The crossing indicator moved beside the pole so its arrow remains legible.

```sh
"$bpy" -B docs/overnight/signals.py
"$engine" --headless --path . --script res://docs/overnight/pack_signals.gd
bash docs/overnight/run.sh current signalTest tests/street_render.gd
bash docs/overnight/run.sh current signalCycle tests/junctions.gd --check-junctions
bash docs/overnight/run.sh current signalSurvey docs/overnight/signals.gd all
```

## Streetlights

The 88 downtown poles have cast arms and separate lenses on the original lamp circuit. The 2,154 highway lights use the same coated metal and power grid with the glass integrated into each fixture. Roadside light cones, collision boxes and pools stay in place. Each Blender mesh includes three levels of detail. On the first UV map X selects the finish and Y stores baked occlusion.

```sh
"$bpy" -B docs/overnight/streetlights.py
"$engine" --headless --path . --script res://docs/overnight/pack_streetlights.gd
bash docs/overnight/run.sh current lampCircuits docs/overnight/lighting_check.gd --save
bash docs/overnight/run.sh current lampGame tests/junctions.gd --check-junctions
bash docs/overnight/run.sh current lampMission tests/critical_ass.gd
bash docs/overnight/run.sh current lampSurvey docs/overnight/streetlights.gd all
```

The circuit test changes power, time of day and rain independently. It checks that the light changes inside the projected glass and that restoring power restores the original pixels.

## Broadleaf trees and flowers

**Street Trees.blend** contains laurel, pachira and jacaranda trees, a mature garden pachira and two low border plants. Each has a close model and three progressively simpler versions. The exporter skips the second set of laurel blades because the fold is identical. Trunks, branches and foliage share their origin, rotation and bend weights. The second UV map controls wind movement and tip flutter. The first map wraps bark along the wood and places the leaf stalks at their photographed attachment points.

**City Gardens.blend** contains three flowering rosettes and the marigold, lavender and poppy varieties named in the plazas. The 16 labelled beds use one instance per entire plant, with the original 18 positions and bed movement. The 284 rosette groups keep their street corner and park locations. In these meshes UV2 identifies the leaf, petal, stem or flower centre and stores the width of the leaf for the texture lookup. The plant shaders use the game clock for photo mode.

```sh
"$bpy" -B docs/overnight/trees.py
"$bpy" -B docs/overnight/flowers.py
"$engine" --headless --path . --script res://docs/overnight/pack_trees.gd
"$engine" --headless --path . --script res://docs/overnight/pack_flowers.gd
bash docs/overnight/run.sh current plantLayout tests/island.gd
bash docs/overnight/run.sh current treeMotion docs/overnight/tree_motion.gd --save
bash docs/overnight/run.sh current treeSurvey docs/overnight/trees.gd all
bash docs/overnight/run.sh current borderSurvey docs/overnight/beds.gd all
```

The exporter in `botany.py` reads Blender loop triangles and tangents. The packer in `botany.gd` checks bounds and orientation before combining detail levels. The motion test compares the six tree and hedge models and the six flower models in dry weather, wind, pause and rain. The street survey also checks that the backyard trunk and leaf batches contain identical transforms on Metal.

## 97.3 The Draft

Blender renders the station artwork in **The Draft.blend** to a 2048 × 1024 mask. The shader wraps that print around both sides of **Broadcast Airship.blend**. One mesh contains the seams, fins, cockpit, skids, lighting and two propellers. The three detail levels draw 16,830, 4,462 and 1,222 triangles. The distant model drops the rotors. On the closer two, finish 8 rotates around the two shafts in opposite directions using the flight clock.

The 71 m orbit still takes 214 seconds. The centre now flies at 26.1 m with 0.52 m of vertical travel to clear the elevated train and station canopy. The route check samples 864 positions with extra clearance for travel between samples, checks the detailed mesh fits inside the reference box and assumes the whole rail line is occupied throughout the flight.

```sh
"$bpy" -B docs/overnight/frequency.py
"$bpy" -B docs/overnight/airship.py
"$engine" --headless --path . --script res://docs/overnight/pack_airship.gd
bash docs/overnight/run.sh current route docs/overnight/flight_check.gd
bash docs/overnight/run.sh current motors docs/overnight/flight_motion.gd --save
bash docs/overnight/run.sh current blimp docs/overnight/airship.gd all
```

## Corner signs and diners

**Corner Neons.blend** contains the nine cabinet sizes and designs installed at 15 corners, with three distance levels each. The name combines the business identifier with the panel height in centimetres. The existing sign text remains in the lettering system. The SPIN washer is mounted on the horizontal bands between the curved panes. A complete cycle of its moving highlights takes 2.24 seconds.

**Diner Slider.blend** supplies the seven roof signs. The cast bases penetrate the roof membrane by 29 mm. Daylight, rain and the power restoration sequence change the shaders on the sign cabinets and the rooftop sculptures. The circuit check compares the restored image with the initial lit image and tests that the washer animation stays inside its door.

```sh
"$bpy" -B docs/overnight/advertising.py
"$bpy" -B docs/overnight/slider.py
"$engine" --headless --path . --script res://docs/overnight/pack_neons.gd
"$engine" --headless --path . --script res://docs/overnight/pack_slider.gd
bash docs/overnight/run.sh current shopLayout tests/island.gd
bash docs/overnight/run.sh current circuits docs/overnight/neon_check.gd --save
bash docs/overnight/run.sh current marquee docs/overnight/advertising.gd all
```

## Signs, seating and street planters

**Street Names and Seating.blend** and **Evening Draft and Street Bins.blend** supply the four breakaway models. Their text, newspaper and the reading light remain live. Each casting has one indexed surface and three levels of detail. Exposure, coating and wood grain stay attached as the prop turns. The meshes have a common origin with the existing gameplay objects, including the sidewalk offset beneath bins and newspaper racks.

Run `contact.py` after regenerating either scene. It uses SciPy to derive the convex vertices and supporting planes, relative to the pivot height of each object. The packers put these in the mesh metadata. A hit updates only the loose objects. Close to a curb the game samples the road and raised sidewalk under each potential contact. The tumble test applies a fixed impact, measures the final clearance of the actual mesh and checks that the reading prompt returns after an off-camera reset.

**Corner Planter.blend** holds three levels of the precast surround. Its 88 instances share sector batches. The existing soil, tree roots, planting, contact shadows and 1.37 × 1.38 m obstacles stay in place. The stone, copper ties, liner and loose bark have separate finishes.

```sh
"$bpy" -B docs/overnight/streetkit.py
"$bpy" -B docs/overnight/curbside.py
"$bpy" -B docs/overnight/planters.py
"$bpy" -B docs/overnight/contact.py
"$engine" --headless --path . --script res://docs/overnight/pack_streetkit.gd
"$engine" --headless --path . --script res://docs/overnight/pack_curbside.gd
"$engine" --headless --path . --script res://docs/overnight/pack_planters.gd
bash docs/overnight/run.sh current contacts tests/street_objects.gd
bash docs/overnight/run.sh current resets tests/street_visibility.gd
bash docs/overnight/run.sh current fixtures tests/junctions.gd --check-junctions
bash docs/overnight/run.sh current impacts docs/overnight/tumble.gd all
bash docs/overnight/run.sh current furniture docs/overnight/furniture.gd all
```

## Shop windows and equipment

**Shop Displays.blend** holds seven casings for the side and rear windows. All 260 share the shop's existing glass, lettering and entrance arrows. Each case uses one surface with three levels of detail. The glazing and the shop sign stay visible as the mouldings simplify. The shader shares wood, stone and metal finishes with upstairs casements.

**Wall Condenser.blend** supplies the pressed steel housings and caged fans for 98 exterior walls. The game skips four walls behind police counters. The motors use the simulation clock, stop when power fails and hold still for photos. The display test checks the moving area against the actual projected fan bounds.

```sh
"$bpy" -B docs/overnight/cabinets.py
"$bpy" -B docs/overnight/condenser.py
"$engine" --headless --path . --script res://docs/overnight/pack_cabinets.gd
"$engine" --headless --path . --script res://docs/overnight/pack_condenser.gd
bash docs/overnight/run.sh current fanTest docs/overnight/display_check.gd --save
bash docs/overnight/run.sh current elevations docs/overnight/sideways.gd all
bash docs/overnight/run.sh current service docs/overnight/service.gd all
```

## Restaurant entrances and glazed tile

**Fired Stoneware.blend** contains 72 individually formed tiles in a 1.8 m repeat. Offset rows reuse half a tile at either edge. The baker samples the mesh on a 1536 × 1536 grid, recording height over a 6 mm range, fired colour variation, roughness and glaze coverage in linear RGBA. The shader aligns the running bond across separate wall pieces using the block position and wraps the same courses around the round columns.

**Diner Exteriors.blend** contains the entrance towers, signs, canopies, corner columns and parapets. Each mesh has three detail levels. The existing doors, interior displays, text and lighting controls stay live. The junction test checks the orientation of all 277 pieces against the individual shop transforms. The lighting test checks the tile relief, the visible triangle counts and the lit trim through a power cycle.

```sh
"$bpy" -B docs/overnight/stoneware.py
"$bpy" -B docs/overnight/dinerkit.py
"$engine" --headless --path . --script res://docs/overnight/pack_stoneware.gd
"$engine" --headless --path . --script res://docs/overnight/pack_dinerkit.gd
bash docs/overnight/run.sh current dinerParts tests/junctions.gd --check-junctions
bash docs/overnight/run.sh current dinerTests docs/overnight/diner_check.gd --save
bash docs/overnight/run.sh current restaurants docs/overnight/diners.gd all
bash docs/overnight/run.sh current entrances docs/overnight/gates.gd all
```

## Elevated railway

**Railway Columns.blend** has two column heights, a two-column crosshead and a short cantilever. The two single-column sites have a 1.5 m offset, so the bearings stay below the longitudinal girders. The game turns the short assembly to face into the road. Each pier keeps its existing vehicle collision, pavement clearance and camera bounds. **Elevated Track.blend** covers a 23 m span. The polished head of each rail is 0.955 m below the car floor and 0.726 m from the centre. There are 36 timber sleepers with spring plates and hex screws per span. The deck and sleepers share the route transform. The original distance limit on the sleepers stays in place.

**Track Ballast.blend** contains 7,593 pieces of crushed rock before duplicating chips at tile edges. The 1.15 m repeat fits twenty times along a span. The 1024 × 1024 linear bake holds height, shaded reflectance and two tangent normal components. The shader uses the same scale on both lines. Only the amber marker lights lose power in a blackout. The hazard panels are reflective.

```sh
"$bpy" -B docs/overnight/ballast.py
"$bpy" -B docs/overnight/viaduct.py
"$bpy" -B docs/overnight/railbed.py
"$engine" --headless --path . --script res://docs/overnight/pack_ballast.gd
"$engine" --headless --path . --script res://docs/overnight/pack_viaduct.gd
bash docs/overnight/run.sh current railLight docs/overnight/rail_check.gd --save
bash docs/overnight/run.sh current railway docs/overnight/viaduct.gd all
```

## Metro stations

**Metro Stations.blend** contains two lift towers and six platform assemblies. The top of the lift has one doorway facing the platform. The two street entrances keep their station names, call buttons and original approach points. The teal and orange materials use the route palette. The canopy, supports, guard sections, four-seat benches and sign cabinets follow the same platform orientation. Each guard run fits the opening for that station. The sign text, timetables, route selection and train doors remain under game control.

During daylight, the lift towers, roofs, platforms, girders and piers cast shadows from their most distant Blender silhouettes. Shadow meshes only carry positions and normals. Each repeated support shares exactly the same transforms in the view and the shadow pass. The full set of three levels remains available to the camera.

The Metal junction test reads the instance transforms and compares the bearings, pier locations, bench bounds, uprights and lift openings. The metro test exercises the lift prompts, interchange, train movement, boarding and mission. The independent graphics checks use the three actual mesh levels and compare powered, unpowered, rainy and restored views.

```sh
"$bpy" -B docs/overnight/concourse.py
"$engine" --headless --path . --script res://docs/overnight/pack_concourse.gd
bash docs/overnight/run.sh current trainGame tests/metro.gd
bash docs/overnight/run.sh current stationFit tests/junctions.gd --check-junctions
bash docs/overnight/run.sh current stationLights docs/overnight/station_check.gd --save
bash docs/overnight/run.sh current stops docs/overnight/stations.gd all
bash docs/overnight/run.sh current railCost docs/overnight/rail_cost.gd
# Requires the local 3.8.0 baseline snapshot. Compare the same cameras and city with only the old railway.
bash docs/overnight/run.sh oldrail oldRailCost docs/overnight/rail_cost.gd
```

## Street advertising

Each of the 13 sponsors has a separate collection, studio lights and an orthographic camera in **Roadside Studio.blend**. Select the matching camera and enable that collection to see an individual product. The renders are transparent 640 × 640 Cycles plates. The night lighting, halftone pattern, ink colours, rain, product placement and text remain adjustable in the game. Every board shares a single three-level **Street Advertising.blend** mesh. At 23 sites each picture is paired with two live lines of type. The floodlights and type follow the street circuit in Critical Ass.

```sh
"$bpy" -B docs/overnight/sponsor_shoot.py
"$bpy" -B docs/overnight/billboards.py
"$engine" --headless --path . --script res://docs/overnight/pack_billboards.gd
bash docs/overnight/run.sh current billAds docs/overnight/billboards.gd all
bash docs/overnight/run.sh current billBulbs docs/overnight/billboard_check.gd --save
bash docs/overnight/run.sh current billInstall tests/island.gd
bash docs/overnight/run.sh current billStory tests/critical_ass.gd
```

## Independent shops and warehouse entrances

**Independent Shops.blend** groups the displays by trade. Enable one of the 24 collections to render both sides through the shared orthographic camera. Each 1024 × 320 image shows stock in front of a deeper room. The game shifts the shelves by 11 cm in depth and the room by 94 cm. The paired window mesh includes the leaded glass above each bay. As the street loads, `shop_rows.gd` reuses that mesh across 64 stores, updates the paint and products, and hides the pair again for a house or another kind of business.

**Warehouse Joinery.blend** contains the recessed entrance shutter, twin shop windows and shipping case in three levels of detail. The shutter sits behind the swinging door. The cases occupy the original two spots at each of 14 warehouses. Only the cases use the wood shader settings. The packer checks the material on every face, including bevels, and rejects wood on the metalwork.

```sh
"$bpy" -B docs/overnight/arcade.py
"$bpy" -B docs/overnight/loading.py
"$engine" --headless --path . --script res://docs/overnight/pack_loading.gd
bash docs/overnight/run.sh current shopStreet docs/overnight/indie.gd
bash docs/overnight/run.sh current shopFreight docs/overnight/loading.gd
bash docs/overnight/run.sh current shopPower docs/overnight/loading_check.gd --save
bash docs/overnight/run.sh current checkStreet tests/junctions.gd --check-junctions
bash docs/overnight/run.sh current checkDoors tests/open_city.gd
```

## Doors and ground-floor windows

**Shop Entrances.blend** contains the shop door, apartment door, house door and two frames, each at three detail levels. The pivot is at the hinge. Hardware and glazing travel with the leaf. The shop preview uses the street angle to place the door inside the preview camera’s clipping plane. The visitor sees a push bar on the reverse. The player’s house retains its plum paint and has its own door scale. The threshold tests check the player’s wrist against the hardware on both sides.

**Curtains and Blinds.blend** holds four sets of drapes and four sets of blinds. Cycles renders the folds, cords and slats with alpha. Pack these layers in a windowed Metal session so Godot can read the saved texture array back and compare every mip level. The address map assigns eight window treatments to the apartment and office tiles. The glass, fabric, furnishings and far wall have separate depths. Signed shops still display their own stock.

```sh
"$bpy" -B docs/overnight/entrances.py
"$engine" --headless --path . --script res://docs/overnight/pack_entrances.gd
"$bpy" -B docs/overnight/drapery.py
"$engine" --windowed --resolution 320x180 --path . --script res://docs/overnight/pack_drapery.gd
bash docs/overnight/run.sh current metalDoors docs/overnight/entrance_check.gd --save
bash docs/overnight/run.sh current swingD docs/overnight/thresholds.gd all
bash docs/overnight/run.sh current porchB docs/overnight/landings.gd all
bash docs/overnight/run.sh current pinesB docs/overnight/breezy.gd all
bash docs/overnight/run.sh current neighboursA docs/overnight/neighbours.gd
bash docs/overnight/run.sh current windowTest tests/restaurant_render.gd --save
for test in island thresholds open_city walk_in bungalow burglary pest_control lighting shifts continuity counters photo directory critical_ass; do
    bash docs/overnight/run.sh checks "entrance_$test" "tests/$test.gd"
done
```

## Houses and slate roofs

**Porch Details.blend** has sets for the garden cottages, patio houses, hill villas and townhouses. Each includes a folded mailbox, post and flag, eaves, rain pipes, lamps, columns and shutters or sunshades. The balcony rails use turned spindles at close range. The street, shadows and far views share the same positions. Each house uses the existing wall condenser on the back wall. Rebuild that model with the shop set.

**Street Numerals.blend** uses the project’s Barlow Bold for ten brass dies. The Cycles texture sits on a single mailbox plate. The four channels of each instance store the address digits. The player’s lot has an empty plate under the existing HOME sign.

**Slates and Pantiles.blend** holds two overlapping roof samples. The baker reads back height, reflectance, cavity light and wear from the two panels. The same slate texture covers the pitched roofs in town. **Roof Windows.blend** adds the dormer, stepped flashing, masonry stack and fired clay pots. The 11 buildings share two visible layouts and two reduced shadow layouts. Their rooms use the existing Cycles sets.

```sh
"$bpy" -B docs/overnight/house_numbers.py
"$bpy" -B docs/overnight/porches.py
"$bpy" -B docs/overnight/shingles.py
"$bpy" -B docs/overnight/dormers.py
for model in porches shingles dormers; do
    "$engine" --headless --path . --script "res://docs/overnight/pack_$model.gd"
done
bash docs/overnight/run.sh current testPost docs/overnight/porch_check.gd --save
bash docs/overnight/run.sh current testFlue docs/overnight/dormer_check.gd --save
bash docs/overnight/run.sh current coursesC docs/overnight/eaves.gd all
bash docs/overnight/run.sh current dormersB docs/overnight/eaves.gd chimneys ridge rooflights roofstreet dormer dormerbay dormerslate chimneysgold ridgegold rooflightsgold roofstreetgold dormergold dormerbaygold dormerslategold chimneysrain ridgerain rooflightsrain roofstreetrain dormerrain dormerbayrain dormerslaterain
bash docs/overnight/run.sh current suburbsC docs/overnight/suburbs.gd all verify
bash docs/overnight/run.sh current residentialDrive docs/overnight/suburbmeter.gd
bash docs/overnight/run.sh checks testHouses tests/island.gd
bash docs/overnight/run.sh checks testPower tests/lighting.gd
```

The headless rendering server drops per-instance transform buffers. The Metal capture with `verify` reads them back, comparing each building's lot, orientation, door number, shadow and outdoor fan with the game directory. The short residential drive uses forced offscreen frames. Its median frame intervals measure the cost of rendering fixed camera routes, with no display refresh wait. Use the separate live Gust Avenue test to check the signed app under normal play.

## Windward and Crosstown trains

**Metro Cars.blend** contains eight fittings in three levels of detail. The near meshes are visible when the file opens. Unhide the remaining objects to edit the simplified shapes. The Blender origin of each fitting stays at its installation datum. The horizontal spacing between objects is only for inspection.

The game attaches each cab, sliding door, bench, window bay, gangway, ceiling, bogie and cooler to the existing train. The shader reads the line colour from each instance. Tags 25 and 26 mark the windscreen and reversible headlamps. Tags 29 and 30 identify route enamel and fabric. Tags 31 through 33 identify the fan blades and the two moving wiper finishes. Rain activates only the leading cab’s wipers. The simulation supplies the rotations so pausing for a photo also holds the moving equipment.

```sh
.build-tools/native/model-arm/bin/python -B docs/overnight/carriages.py
.build-tools/native/Godot.app/Contents/MacOS/Godot --headless --path . --script res://docs/overnight/pack_carriages.gd
bash docs/overnight/run.sh checks checkTrains tests/metro.gd
bash docs/overnight/run.sh checks checkStops tests/timetable.gd
bash docs/overnight/run.sh current trainCheckMotion docs/overnight/train_check.gd --save
bash docs/overnight/run.sh current rollingFinal docs/overnight/rolling.gd windwardarrival windwardhead windwardcab windwardlamps windwardtail windwardplatform windwardclosed windwardsaloon windwardwindow windwardseating windwardstrap windwardmap windwardinterior windwardend windwardslide39 windwardslide66 windwardopen windwardthrough windwardbogie windwardjoint windwardside windwardroof windwardexpress crosstownarrival crosstownhead crosstowncab crosstownlamps crosstowntail crosstownplatform crosstownclosed crosstownsaloon crosstownwindow crosstownseating crosstownstrap crosstownmap crosstowninterior crosstownend crosstownslide39 crosstownslide66 crosstownopen crosstownthrough crosstownbogie crosstownjoint crosstownside crosstownroof crosstownexpress windwardgoldarrival windwardgoldhead windwardgoldlamps windwardgoldplatform windwardgoldsaloon windwardgoldopen windwardgoldexpress windwardrainarrival windwardrainhead windwardrainlamps windwardrainplatform windwardrainsaloon windwardrainopen windwardrainexpress crosstownrainarrival crosstownrainhead crosstownrainlamps crosstownrainplatform crosstownrainsaloon crosstownrainopen crosstownrainexpress
bash docs/overnight/run.sh current trainTimeNew docs/overnight/train_measure.gd
# Use the isolated local 3.8.14 snapshot for the paired timings.
bash docs/overnight/run.sh oldstock trainTimeOld docs/overnight/train_measure.gd
mkdir -p .build-tools/overnight/current/stock_reference
cp .build-tools/overnight/oldstock/scripts/{metro_stock.gd,metro_window.gdshader,rail_finish.gdshader} .build-tools/overnight/current/stock_reference/
bash docs/overnight/run.sh current stockAB docs/overnight/stock_measure.gd
```

The packer checks the treads against the existing rail height, the boarding and gangway openings and the clearance around the destination display. The railway tests run a full opening and closing cycle at both platform sides. The Metal test checks draw distances, material changes, rain and moving parts. The gallery captures keep passengers out of the shots so the fittings stay visible.

## The 17 river crossings

**River Crossings.blend** contains an eight-piece bridge kit in three resolutions. Local X follows the lane and Y is height above the road. The hanging cables reach the existing 10.8 m support positions. The original road material supplies the paving, above separate deck girders. Each 2.7 m guardrail follows the coastal polynomial at both endpoints. The largest discrepancy at its midpoint is less than 5 mm.

```sh
.build-tools/native/model-arm/bin/python -B docs/overnight/riverworks.py
.build-tools/native/Godot.app/Contents/MacOS/Godot --headless --path . --script res://docs/overnight/pack_crossings.gd
bash docs/overnight/run.sh checks bridgeIsland tests/island.gd
bash docs/overnight/run.sh checks bridgeTraffic tests/coast_drive.gd
bash docs/overnight/run.sh current bridgeLightA docs/overnight/crossing_check.gd --save
bash docs/overnight/run.sh current bridgesRepeat docs/overnight/crossings.gd suspendapproach suspendcrossing suspendrail suspendpier suspendsoffit suspendpost suspendriver suspendspan suspendtower suspendcrest suspendtruss suspendcable bowapproach bowcrossing bowrail bowpier bowpost bowriver bowspan bowcap bowjoint bowbrace channelapproach channelcrossing channelrail channelpier channelsoffit channelpost channelriver channelspan channelcap causewayapproach causewaycrossing causewayriver causewaypost coastroadcrossing coastroadspan suspendgoldapproach suspendgoldriver suspendgoldcrest suspendgoldtruss suspendgoldrail bowgoldriver bowgoldcrossing bowgoldjoint channelgoldriver channelgoldcap channelgoldrail causewaygoldcrossing suspendrainapproach suspendrainriver suspendraincrest suspendraintruss suspendrainrail bowrainriver bowraincrossing bowrainjoint channelrainriver channelraincap channelrainrail causewayraincrossing verify
bash docs/overnight/run.sh current bridgeTimeNew docs/overnight/crossing_measure.gd
```

The Metal pass with `verify` reads back the actual transforms and checks all 408 rail sections, 68 piers, 204 underside assemblies, 56 lamp posts, 12 towers, six overhead trusses, six cables and 16 arches. Each mesh has a separate shadow based on its outer shape. The isolated fixture test checks all three detail levels, wet materials, daytime lighting and restoration after a power cut.

## Quays and moored boats

**River Moorings.blend** contains six models, each in three resolutions. Local X faces the river on the dock, channel markers and boarding ladder. The dock and its boat share one frame, turned to follow the bank. The boat rolls and pitches as one piece. Two lines use finish 9 to pin their outer ends to the cleats. Photo mode holds the simulation clock. Docks have no new collision volumes. A vehicle crossing the railing lowers the corresponding panels, lamps and their shadows until recovery.

```sh
.build-tools/native/model-arm/bin/python -B docs/overnight/boatyard.py
.build-tools/native/Godot.app/Contents/MacOS/Godot --headless --path . --script res://docs/overnight/pack_moorings.gd
bash docs/overnight/run.sh checks riverSafety tests/tide.gd
bash docs/overnight/run.sh checks mooringFit tests/island.gd
bash docs/overnight/run.sh current mooringLightC docs/overnight/berth_check.gd --save
bash docs/overnight/run.sh current berthsShip docs/overnight/berths.gd tenderwalk tenderhull tenderabove tenderline tenderbow tenderfender tendermotor tenderoars tenderpier tenderladder tenderlow tenderall cutterwalk cutterhull cutterbow cutterfender cuttermotor cutterabove cutterall doryhull dorypier doryoars dorylow quaypostpost quaypostedge quaypoststreet quaypostbase quaypostcourse quaypostlamp dockwallpost dockwallstreet dockwallbase dockwalllamp ropewalkedge ropewalkbase ropewalkcourse tendergoldhull tendergoldline tendergoldmotor tendergoldoars tendergoldpier tendergoldlow cuttergoldall dorygoldhull quaypostgoldstreet quaypostgoldlamp dockwallgoldbase ropewalkgoldcourse tenderrainhull tenderrainline tenderrainmotor tenderrainoars tenderrainpier tenderrainlow cutterrainall doryrainhull quaypostrainstreet quaypostrainlamp dockwallrainbase ropewalkraincourse verify
bash docs/overnight/run.sh current berthTimeNew docs/overnight/berth_measure.gd
```

The reference views use the same camera list with `baseline berthsBase` and omit `verify`. The Metal check reads back all 992 rail sections, 165 lamps, 158 rub posts, 16 wall ladders and both line ends at each of the 14 docks. The isolated render checks power loss and restoration, wet finishes, breakaway geometry, motion and all three detail levels. For the paired timing test, set `prior` to a source tree from 3.8.16. Only the river is swapped in this test.

```sh
ref=.build-tools/overnight/current/quay_reference
mkdir -p "$ref"
cp "$prior/scripts/quay.gdshader" "$ref/"
sed 's@res://scripts/quay.gdshader@res://quay_reference/quay.gdshader@g' "$prior/scripts/river.gd" > "$ref/river.gd"
bash docs/overnight/run.sh current quayAB docs/overnight/quay_measure.gd
```

The skyline window and roof strips were also rebuilt with the bevel finish inherited from each parent part. The script `edge_audit.py` looks for vertices where the first material meets a different one. This identifies candidates for review, including legitimate material transitions. Run the two skyline builders and packers above to reproduce the textures. The gallery uses the addresses from the skyline survey.

## Checking the whole street

```sh
bash docs/overnight/run.sh baseline avenueBase docs/overnight/avenue.gd all
bash docs/overnight/run.sh current avenue18 docs/overnight/avenue.gd all
bash docs/overnight/run.sh baseline fleetDayBase docs/overnight/fleet.gd nose bodies
bash docs/overnight/run.sh baseline fleetRainBase docs/overnight/fleet.gd nose rain rear bodies
bash docs/overnight/run.sh current fleetRelease18 docs/overnight/fleet.gd rear nose
bash docs/overnight/run.sh current fleetStorm18 docs/overnight/fleet.gd nose rain rear bodies
```

Use `v12 nose rear` as the fleet arguments to inspect the guide from both sides and the connection to the side lamp. Add `rain` to test the lit front with the turn signal on.

### Measuring the same street views

Use the frozen 3.8.0 project in `.build-tools/overnight/baseline` for the original. The current project supplies the updated game. The four passes below run in sequence, with the original first and last. Keep other GPU work paused. Each run samples 24 fixed views using the same camera code as the gallery. The printed medians include frame scheduling and offscreen drawing. For live driving, see the [signed app comparisons](Paired-3.8.18.txt).

```sh
bash docs/overnight/run.sh baseline costOldA docs/overnight/avenue_cost.gd all
bash docs/overnight/run.sh current costNewA docs/overnight/avenue_cost.gd all
bash docs/overnight/run.sh current costNewB docs/overnight/avenue_cost.gd all
bash docs/overnight/run.sh baseline costOldB docs/overnight/avenue_cost.gd all
python3 -B docs/overnight/avenue_cost.py costOldA costNewA costNewB costOldB
```

The Blender sources are self-contained. Run `.build-tools/native/model-arm/bin/python -B docs/overnight/check_sources.py` from the project root to load all scenes with embedded scripts disabled, check geometry and list unpacked dependencies. The supplied scenes retain the original bevel colors. If you regenerate the earliest models, the shared kit now uses the parent material on beveled faces, so some edge colors can differ.

## Rebuilding the comparison

`gallery.py` reads the isolated test runs. The original 3.8.0 captures are kept under the baseline folder. Use new names for the current capture runs to compare another change. The gallery copies the matching frames and source scenes to the local distribution folder. It needs no network connection.

```sh
python3 -B docs/overnight/gallery.py --wheels fleetRelease18 --fleet fleetRelease18 --heritage fleetRelease18 --paving chipsA --shops shopD --architecture cornersB --windows framesD --pavilion pavilionC --offices officeC --decks deckD --skyline beltFinish --equipment roofCheckC --palms palmC --signals signalA --streetlights lampB --trees treeFinal --flowers bedB --airship airC --advertising adC --furniture furnB --impacts impactC --elevations sidesC --service serviceC --diners dinerC --gates gatesC --rail railShade --stations stationShade --billboards billC --loading caseA --independent indieA --entrances swingD --homes porchB --pines pinesB --interiors neighboursA --suburbs suburbsC --eaves coursesC --dormers dormersB --trains rollingFinal --bridges bridgesRepeat --moorings berthsShip --avenue avenue18 --headlights fleetRelease18 --fleet-rain fleetStorm18
swift docs/overnight/gallery.swift
```
