# After Hours 3.8.30 graphics

[Compare the tank](../index.html#pier-hero) · [See the jump](../index.html#pier-leap) · [Explore the skyline](../index.html#night-raked) · [Visit the studio](../index.html#night-studio) · [Performance and verification](performance.md)

Open the gallery from a local checkout. Drag across the image or press a version button to see a full frame. The twelve comparisons use the same camera paths and game clocks in the 3.8.29 and 3.8.30 Mac exports. The gallery copies are 1600 × 900. The views of the tank include the chase camera and the two angles used in the trailer.

The Mac views use Metal at 2560 × 1440. The labelled Windows checks use OpenGL. The game loads compressed Godot meshes on both platforms. Blender is only needed for editing.

Blender 4.5.18 LTS read back all 47 new [.blend sources](../sources/). The [tank hull](../sources/NorthPier.blend) contains 642 separate mesh objects, the [tread link](../sources/TrackShoe.blend) contains 14 and the [office sets](../sources/night_floors.blend) contain 2,540. The importer combines the artwork into game assets before export.

## Directional shadows at the waterfront

Nine rigid assemblies have dedicated [Blender shadow geometry](../dock_shadows.py). The concrete barriers, cargo and light heads keep their outer profiles. There is open space between steam pipes and under lamps. The [importer](../import.gd) checks the bounds and packs positions and normals separately from the three camera meshes. The [railway shadow helper](../../../scripts/rail_civil.gd) gives both sets of instances the same transforms. The rotating fans, selectable hall numbers, animated tank and breakaway mill keep their original materials in the shadow pass.

For a clean rebuild, generate the visible models and the shadow shapes before importing the nine static pieces. The individual sections below include the other parts and materials.

```sh
python3 docs/graphics/freight.py
python3 docs/graphics/quay.py
python3 docs/graphics/powerhouse.py
python3 docs/graphics/dock_shadows.py
godot --headless --path . --script res://docs/graphics/import.gd -- CargoLong PierKerb PierFender PierLight ControlGate FlueRail StackCage SteamRack JettyBeacon
```

For this check the Mac camera held still. The test switched all nine batches between the dedicated meshes and their normal artwork, then switched back. The seven comparisons below use the 3.8.30 release pack on Metal. Visible geometry counts stayed identical across the three draws. The original and repeat counts using the new meshes matched in every shot.

| Camera | Visible triangles | Shadows using artwork | Dedicated shadows | Reduction |
| --- | ---: | ---: | ---: | ---: |
| Start | 232,353 | 344,100 | 304,047 | 11.6% |
| Front quarter | 358,405 | 422,196 | 337,932 | 20.0% |
| Chase | 251,517 | 406,592 | 366,539 | 9.9% |
| Cans | 367,561 | 527,379 | 442,331 | 16.1% |
| Exhaust | 204,808 | 446,583 | 362,403 | 18.8% |
| Side | 215,623 | 243,296 | 158,248 | 35.0% |
| Jump | 270,007 | 311,539 | 226,491 | 27.3% |

These percentages measure changes in submitted shadow triangles. Timing depends on the camera, renderer and other workloads. The OpenGL compatibility renderer reports zero for this shadow counter. The [pier test](../../../tests/pier.gd) checks the station and the pier. The [apron](../../../tests/pier_apron.gd) and [container](../../../tests/freight_render.gd) tests also check instance placement and colour on both renderers.

## Hot Drop and Pizza Butt

| Original counter | New counter |
| --- | --- |
| ![Pizza pans in 3.8.29](pan-before.jpg) | ![Two cut pizzas with individually baked ingredients](pan.jpg) |

![Open Hot Drop order](hot-drop.jpg)

Walk up to the practice order to fold the lid. The box is closed when delivered and reopens on replay. It uses the street surface at both ends of the route. The same pepperoni pie is served at every Pizza Butt alongside a garden pizza. Only the active restaurant needs the two pans. Pickup distance, controls, prices and rewards are unchanged.

[Pizza models](../pies.py) use the shared [Blender fitting tools](../fixtures.py). The editable sources are in [sources](../sources). The baker traces short occlusion rays against Blender geometry, stores the results in vertex colours, and builds three meshes per item. The kitchen shader combines these with the existing baked crust, relish and enamel maps. The OpenGL path uses two texture units.

To reproduce the assets from the repository root, use Python with Blender 4.5's bpy, NumPy and SciPy, then the game's Godot 4.7 editor binary.

```sh
python3 docs/graphics/pies.py
godot --headless --path . --script res://docs/graphics/import.gd -- Pepperoni Garden BlackPan HotDrop Fold
```

The isolated `tootorial` and `counters` suites check pickup, delivery, replay, changing businesses and the deep dish purchase.

## North Pier

Finish **Carbon Copies** to unlock Len’s **Tanks for Nothing** at North Pier. See [the mission list](../../../scripts/episodes.gd) for the unlock rules.

![TOOT 01 in daylight](toot-01.jpg)

| Trailer camera | New mission mesh |
| --- | --- |
| ![Original vehicle](pier-before.jpg) | ![New vehicle](pier.jpg) |
| ![Original jump](launch-before.jpg) | ![New jump](launch.jpg) |

The 112 track shoes follow the distance travelled by each side of the vehicle, including reverse and pivot turns. The four wheel types and both belts use five instanced batches. The suspension, horn, gauge and cloth respond to the mission clock and controls. The charge readout comes from the mission state. Collision, fuel, damage, steering, and rewards still use the original simulation.

[Engine deck](engine.jpg) · [Windows 11 OpenGL view](windows-pier.jpg)

The [chassis](../service_hull.py), [running gear](../running_gear.py) and [instrument](../brass.py) are separate Blender assemblies. [Cycles materials](../enamel.py) pack the enamel and casting response into two seamless mipmapped textures. To regenerate them, run these commands from the repository root.

```sh
python3 docs/graphics/service_hull.py
python3 docs/graphics/running_gear.py
python3 docs/graphics/brass.py
python3 docs/graphics/enamel.py
godot --headless --path . --script res://docs/graphics/import.gd -- NorthPier TrackShoe RoadWheel ReturnWheel Idler Sprocket Sousaphone PierFlag
godot --headless --path . --script res://docs/surfaces/compile.gd -- --detail coach_enamel crawler_iron
```

Blender writes the two texture node graphs in `.build-tools/detail/tiles`. Copies of the authored graphs are included in [sources](../sources). The isolated `pier` test covers the closed track path, independent steering, horn, pressure gauge, pause, checkpoint, shadow, jump, mission completion and replay. The comparison camera follows the North Pier sequence in [the trailer camera script](../../overnight/film/action.gd) at frames 42 and 115. The previously released trailer has not been changed.

## Seven rooftop silhouettes

| Glass crown at night | Same camera during a blackout |
| --- | --- |
| ![Lit rooms under the raked screens](glass-crown.jpg) | ![Reflections on the dark roof](blackout.jpg) |

The [rooftop library](../rooftops.py) replaces generic equipment or trim on 121 buildings. The island groups these roofs into 35 batches by shape and location. There are 26 [stepped lanterns](spire.jpg), 19 split glass screens, 16 [observation decks](belvedere.jpg), 32 paired service towers, 26 [roof terraces](terrace.jpg) and two unique landmarks.

The model is fitted to the upper plate after setbacks. Each design has three levels of detail and keeps its silhouette in the long view. The 256 m small-prop cutoff does not apply to these assemblies. All seven families use city power for their interior lamps, trim and beacons. Rooms use the shared Cycles interiors, and decorative crowns add no occupiable floors.

```sh
python3 docs/graphics/rooftops.py
godot --headless --path . --script res://docs/graphics/import.gd -- Summit FoldedGlass Belvedere Stacks Terrace
```

The isolated `island` suite checks address coverage, each mesh's bounding box, the batched materials, continuous visibility and model budgets. It also verifies the existing street facade, roof equipment, apartments and skyline photo mission.

## 97.3 The Draft and Silver Crest

![Radio mast and the harbour lights](uptown.jpg)

| 97.3 at the north end of town | Silver Crest by the water |
| --- | --- |
| ![Mast and broadcast suite](radio.jpg) | ![Curved stainless canopy](crest.jpg) |
| ![View of the mixers through the glass](studio.jpg) | ![Meeting room](meeting.jpg) |

The [radio station](station.jpg) sits above the twenty-ninth floor at grid (−4, −15). Four faces share its open lattice mast. The distant model uses simplified 97.3 numerals with strokes over 30 cm wide. The [curved tower](needle.jpg) at (8, −19) has four glass sails over an executive suite. Both have continuous rooms behind the mullions. These two silhouettes retain 484 and 556 triangles in the far view. The other 119 buildings keep their assigned designs.

```sh
python3 docs/graphics/landmarks.py
godot --headless --path . --script res://docs/graphics/import.gd -- TheDraft SilverCrest
```

The Blender export checks the normal of every printed face at each detail level. The island test checks the two addresses, and the renderer test reads back the glass of both rooms on either side of a [power failure](silence.jpg).

[Windows GL broadcast view](studio-gl.jpg)

## Glass returns

| Full wall light | Metal ribs and glass | Along the slope |
| --- | --- | --- |
| ![First pass](diffuser.jpg) | ![New windows](return.jpg) | ![Furnished interiors](glazing.jpg) |

The 19 [raked crowns](raked.jpg) have three windows across each tall side. Two narrow light strips pick out the corner posts. Horizontal members meet the mullions at the floor lines. The [inclined roof](standing-seam.jpg) has standing seams and projecting louvres. At 464 triangles in the distant mesh the glass and corner lights remain separate from [across the channel](channel.jpg).

The room behind each bank of panes now spans three or four bays. The same window shader handles the observation decks and terraces. Rebuild with the rooftop commands above. Pass `FoldedGlass` to both commands to update just this model.

## Office windows after dark

| Previous one-room windows | Law library across four panes |
| --- | --- |
| ![Original glass from the same address](single-pane.jpg) | ![Library shelves, chairs and pendant lamps](library.jpg) |

[Same library on Windows](windows-library.jpg) · [Broadcast control room](control.jpg) · [Night offices seen from above](night-offices.jpg)

The [Blender file](../sources/night_floors.blend) contains eight original rooms, each six metres wide. The trading floor, library, model studio, hotel, control room, lounge, canteen and strategy suite each use a rear plate and a separate foreground. Cycles keeps the shadows of hidden objects in both passes. The game traces a view through the whole room, clips furniture at the side walls and uses the existing ceiling and parquet on steep views. Each floor divides into whole suites. Lamps switch together inside a suite, with a separate shade and dimmer for each pane.

The 16 layers share an 8.1 MB resource. Each layer has its own mip chain. These windows require no extra scene nodes or per-frame CPU updates. Windows OpenGL reuses the shared building array for glass and masonry, reducing the material's total from 13 texture slots to 11. The daylight offices, apartments and storefronts keep their prior room sets.

```sh
python3 docs/graphics/night_floors.py
godot --path . --script res://docs/graphics/night_floors.gd
godot --path . --rendering-method forward_plus --script res://tests/skyline_render.gd -- --expected-renderer=forward_plus
godot --path . --rendering-method gl_compatibility --script res://tests/skyline_render.gd -- --expected-renderer=gl_compatibility
```

Packing and testing the arrays require a graphics device. The test checks every layer, changes the office images to black and white controls, and reads back a mixed street. Only the office should respond.

## Reflections at the waterfront

| Original HDR reflections | Corrected night sky |
| --- | --- |
| ![White glare across office towers](hdr-before.jpg) | ![Same tower windows in moonlight](night-port.jpg) |

A solar disc in the daytime HDR cloud plate was bright enough to light the sky a second time at night. Squaring this value for cloud contrast produced glare in the filtered environment map. The [sky shader](../../../scripts/cloud_layer.gdshader) now rolls off those highlights before calculating night cloud contrast. The moon, lightning and [sunset](sunset.jpg) retain their independent light sources.

The live `skyline_render` test uses an HDR fixture to check the night sky facing the photographed sun, the visible moon and the daylight sky. Both rendering methods passed. The isolated `lighting` and `weather` tests also passed through changes of time, wet materials and eight climates.

## Structure along the skyline

| Original city at night | New crowns, rooms and steelwork |
| --- | --- |
| ![Skyline before the night pass](city-before.jpg) | ![Aerial approach past 97.3](city-structures.jpg) |

![Diagonal braces and projecting transfer ledge](transfer.jpg)

[Fluted piers](flutes.jpg) · [Corner fins](fin.jpg) · [Illuminated spandrels](spandrels.jpg) · [Lift ventilation](lift.jpg) · [Windows 11 view](windows-frames.jpg)

The [five Blender assemblies](../steelwork.py) fit all 235 outer office buildings of eleven storeys or more. The generator places 472 fluted piers, 552 folded aluminium corners, 230 spandrels, 134 four-storey diamond braces and 150 louvred lift sections. The 1,538 assemblies share 37 sector batches. Their lowest-detail meshes total 115,384 triangles across the island before frustum culling.

The new parts replace the simple supports where present. Braces clear the sunshades and columns start again at setbacks. The wall shader darkens the glass and masonry at physical contact points. Each address shares the roof lighting palette, and the grid controls the fixtures during outages. No extra shadow maps or dynamic lights are allocated.

```sh
python3 docs/graphics/steelwork.py
godot --headless --path . --script res://docs/graphics/import.gd -- FlutedPier SteelWing Spandrel Diagrid LiftSpine
```

The isolated `island` suite reconstructs each placement, checks the shop and rooftop clearances, and reconciles the resulting counts against the in-game batches.

## North Pier and the freight audit

| Previous container | New lock bars and pressed steel |
| --- | --- |
| ![Original pier freight](freight-before.jpg) | ![Gas City Freight at the pier](freight.jpg) |

[Inspection stamp](audit.jpg) · [Rain at the freight yard](freight-rain.jpg)

The [short and long boxes](../freight.py) have separate fold spacing and share the same hardware sizes. The ten long containers at North Pier form one batch. The three short containers in the yard form another and keep their existing labels, inspection sensors and stamps. The two loading lights sit above the labels so the instructions stay visible. At a distance both boxes keep their folded sides and the long box retains the Gas City wordmark. The long and short models reduce to 1,820 and 1,104 triangles respectively.

The [Cycles corrosion material](../salt.py) packs galvanised relief, rust and rain tracks into a single tile. The shader adds oxide along the lower edges and under the fittings. Paint and weathering vary between boxes.

```sh
python3 docs/graphics/salt.py quay_rust
python3 docs/graphics/freight.py
python3 docs/graphics/dock_shadows.py
godot --headless --path . --script res://docs/surfaces/compile.gd -- --detail quay_rust
godot --headless --path . --script res://docs/graphics/import.gd -- CargoShort CargoLong
```

The isolated `pier` suite checks the number, position and size of each stack, plus clearance around the signs.

## PU Pay Invoice Mill

| Old pier at night | Breakaway mill |
| --- | --- |
| ![Yellow windows](mill-before.jpg) | ![The new factory after hours](mill.jpg) |
| ![At the top of the jump](mill-leap.jpg) | ![Failed lighting circuit on impact](mill-collapse.jpg) |

[Payroll entrance](payroll.jpg) · [Sash window](sash.jpg) · [Sawtooth roof](sawtooth.jpg) · [Approach across the quay](far-freight.jpg)

The [factory](../mill.py) uses fourteen brick bays, one entrance and five roof lanterns. Each piece is a single draw with three levels of detail. The marquee has Barlow lettering with metal returns. The building retains its original twenty impact pivots, the separate sign and the same damage thresholds. The animated light circuit trips in stages. Each bay keeps its own room number and glass perspective through the collapse.

```sh
python3 docs/graphics/mill.py
godot --headless --path . --script res://docs/graphics/import.gd -- MillBay MillDoor MillAttic MillSign
```

The isolated `pier` suite checks every pivot and mesh, a partial hit, total loss of power, mission completion, payout and replay.

## North Pier lighting and safety gear

| Original lighting | New pair of nine-lens heads |
| --- | --- |
| ![Old light](lamp-before.jpg) | ![Galvanised mast and floodlights](lamp.jpg) |

[Quay at night](quay.jpg) · [Mooring bitts](bitts.jpg) · [Beacon and reflector](beacon.jpg) · [Windows 11 material check](windows-beacon.jpg)

The [harbour fittings](../quay.py) form three batches. Each side has forty sloped concrete barriers, fourteen rubber fenders with mooring bitts and navigation beacons, and seven masts with paired optics. Light pools align to the mast spacing on the deck. They use the existing material without extra dynamic lights. The nearest overhang is more than fifteen metres from the centre of the driving lane.

```sh
python3 docs/graphics/quay.py
python3 docs/graphics/dock_shadows.py
godot --headless --path . --script res://docs/graphics/import.gd -- PierKerb PierFender PierLight
godot --path . --script res://tests/pier_apron.gd
```

The isolated `pier` suite verifies the mounting locations. The standalone device test compares all 122 transforms and tints to live instance buffers. Both Mac Metal and Windows OpenGL passed.

## Vertex colours on Windows

| OpenGL with no instance tint | Explicit white instance tint |
| --- | --- |
| ![Dark freight paint](windows-ink-before.jpg) | ![Restored freight artwork](windows-ink.jpg) |

On Windows 11 under Parallels, an instanced mesh with a custom data channel and no tint channel lost its vertex colour. A neutral tint preserves the Blender pigment in both rendering methods. Freight units, window surrounds, all 288 garden flowers and both pest meshes now provide it.

The standalone [device test](../../../tests/freight_render.gd) samples the printed area of the actual model under controlled lighting. The affected GL path changed from zero bright pixels to 7,604. The same region on Metal retained 7,604 bright pixels. The `detail`, `island`, `pest_control` and `pier` suites check the in-game placements and mission states.

```sh
godot --path . --script res://tests/freight_render.gd
godot --path . --rendering-method gl_compatibility --script res://tests/freight_render.gd
```

## Working apron

| Old lane geometry | Painted concrete |
| --- | --- |
| ![Original raised strips](deck-before.jpg) | ![Filtered markings](deck.jpg) |

[Worn paint](lane-paint.jpg) · [Rain](lane-storm.jpg) · [Moving headlamps](tank-beam.jpg)

The [Cycles tile](../salt.py) combines broom strokes, aggregate, spalled paint and drainage patterns at 1,536 pixels. The [surface shader](../../../scripts/wharf.gdshaderinc) uses it to break up the concrete and its wet reflections. A continuous deck replaces 161 individual slabs and 58 raised paint strips. Filtered joints follow the old spacing. The hazard stripes, dashed lines and container bays share the surface at every distance.

The tank projects light onto the deck from its current pose, including the jump height and the rear brake light state. Each of the three pickup rings casts a small pool of light at night and each can has contact shading. The `pier` test verifies the pose, map dimensions and removal of pickup lighting.

```sh
python3 docs/graphics/salt.py wharf
godot --headless --path . --script res://docs/surfaces/compile.gd -- --detail wharf
```

## Tread marks

[Measured tread](imprint.jpg) · [Turning on the apron](steer.jpg) · [Reversing through rain](wet-reverse.jpg)

The [impression tool](../impression.py) opens the actual [Blender link](../sources/TrackShoe.blend) and casts 65,536 rays from below. Three contact maps capture the steel cleat, compression of the rubber and smear across damp concrete. The same 201 mm pitch drives the belt and the spacing of its impressions. A single reusable batch holds up to 768 marks. They fade after 4.62 seconds of mission time.

```sh
python3 docs/graphics/impression.py
godot --headless --path . --script res://docs/surfaces/compile.gd -- --detail impression
```

The `pier` suite compares a 45-tick run and a 180-tick run over the same distance. Both leave 45 prints per side. It also checks reversing, recycling, drying, skipping the airborne section, resuming on landing and clearing the marks on replay.

## Clearance at full steering lock

[Across the pier](freight-limit.jpg) · [At payroll](mill-limit.jpg)

A turn across the lane revealed that the original cargo row could clip the nose and bell. Both rows now sit 16.14 m from the centreline. The mill moved back 1.1 m. The driving limits, jump ring at −84 m, pickup positions and damage radii stay fixed. The `pier` test measures the sweep of the chassis and the bell against both kinds of obstacle at all three detail levels.

## Power station outage

| Previous shutdown | Offline | Restart |
| --- | --- | --- |
| ![Residual lighting](residual.jpg) | ![No green reflection](off.jpg) | ![Restarted cooling tower](restart.jpg) |

The steam and its green light share the same mission switch. The tower material now has a separate supply parameter from the working pier. Red navigation lights remain visible. The `critical_ass` suite checks the crossing, each circuit, resuming, retries and restoration. The `pier` suite checks normal operation including changes in wind.

## Turbine hall and cooling plant

| Original pier view | Rebuilt station | Night |
| --- | --- | --- |
| ![Before](plant-before.jpg) | ![Across the water](plant.jpg) | ![Night shift](plant-night.jpg) |
| ![Turbine hall](turbine.jpg) | ![Power failure](offline-gate.jpg) | ![Windows GL bay inspection](win-hall.jpg) |

The station now has eight numbered service bays, a central control entrance, [steam pipes and twelve working fans](header.jpg), [stack galleries with safety cages](gallery.jpg) and six hooded lights clear of the approach. These seven Blender assemblies share one material and use seven instanced draws per pass. Losing power stops the fans, darkens the bay windows and switches the entrance to emergency lighting. The hall uses the same night interiors as the city.

```sh
python3 docs/graphics/powerhouse.py
python3 docs/graphics/dock_shadows.py
godot --headless --path . --script res://docs/graphics/import.gd -- ControlGate GeneratingHall AirCooler FlueRail StackCage SteamRack JettyBeacon
```

The `pier` and `critical_ass` suites check the station and its power state. The images above use the Metal game cameras and a Windows GL inspection of the same station assemblies.

## Tank engine deck

| Idling | Accelerating | From behind |
| --- | --- | --- |
| ![Caps at idle](idle.jpg) | ![Exhausts open](rev.jpg) | ![Twin stacks and radiator guards](chassis.jpg) |

The [chase view](turbine-view.jpg) looks across the two radiator fans and the counterweighted caps. The [Blender hull](../service_hull.py) includes both moving assemblies. The shader rotates their geometry about the pins and spindles inside the same draw. The motion responds to speed, acceleration and turning. Stopping for the phone freezes the mechanism. Restarting the mission resets it.

[Windows GL check](exhaust-gl.jpg) · [Mechanical tests](../../../tests/pier.gd)

Rebuild with the North Pier commands above. The `NorthPier` hull includes the louvres, fans, hinge pins and flaps at the game's operating scale.

## Exhaust in motion

[At speed](running.jpg) · [Passing the freight](pickup.jpg) · [Normal chase camera](chase.jpg)

Each bank releases vapour from the position of the pipe mouth, including the pitch of the hull during a jump. A single batch reuses 120 quads. The three channels of a 512-pixel Cycles tile supply horizontal roll, vertical motion and density. Each puff inherits a fraction of the vehicle speed, shifts with the wind and fades near the camera. The mission clock stops for the phone. The `pier` suite checks two simulation rates, recycling, time wrapping and clearing after a relocation.

```sh
python3 docs/graphics/vapour.py
godot --headless --path . --script res://docs/surfaces/compile.gd -- --detail exhaust
```
