# Gas City · After Hours 3.8.39

[Open the interactive gallery](../index.html#62-arcade) from a local copy of the game. Drag the divider or use the **Earlier** and **Updated** buttons. Use the arrow keys to move between captures. The 21 pairs show individual changes during development. The mission sections below include spoilers.

[Desktop results](desktop.md) · [Lighting](#moving-sunlight) · [Architecture](#upper-floors) · [Faces](#eye-depth) · [Animation](#starts-bends-and-brakes) · [Cars](#passing-traffic-in-clearcoat-glass-and-the-inside-mirror) · [Image stability](#what-happens-during-a-camera-pan) · [Storms](#lightning-from-the-storm-front) · [Dolphins](#dolphin-jumps) · [Gas](#gas-in-three-dimensions) · [Street life](#pedestrian-wardrobes) · [Missions](#live-from-the-pier)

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

## Shop lighting

The arcade throws magenta light across the pavement and the coupe. A few blocks away the coffee shop casts a warmer pool over the curb. Try walking between the windows in the rain and watch the light move over sleeves, hair and painted metal.

| Location | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| Arcade | [![Old arcade](arcade-before.jpg)](arcade-before.jpg) | [![Arcade](arcade.jpg)](arcade.jpg) |
| At the window | [![Old light](arcade-near-before.jpg)](arcade-near-before.jpg) | [![Light on a player](arcade-near.jpg)](arcade-near.jpg) |
| Coffee | [![Old coffee shop](coffee-before.jpg)](coffee-before.jpg) | [![Coffee shop](coffee.jpg)](coffee.jpg) |

[spill_views.gd](spill_views.gd) places the playable character and coupe beside the real doors at 10:10 PM. The game reuses a pool of wide, unshadowed lights around the camera. A wall facing the sun provides an approximation of reflected daylight. Night lighting uses the shop trim, opening schedule and the building circuit from Critical Ass. The lighting and critical_ass suites exercise both the pool and its power supply.

## Ground contact

Nearby residents use the final animated ankle and toe poses for their shadows. Soles cast a crisp contact edge with a softer shadow that weakens as the shoe rises. Compatibility also projects the limbs and vehicle body along the current sun direction. The tire contact patch is shorter and darker under the compressed tread and follows the steering angles. A jump lifts the car's contact shadow. The tank keeps its continuous tread footprint.

| View | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| Walking | [![Earlier stride](stride2-before.jpg)](stride2-before.jpg) | [![Sole contacts](stride2.jpg)](stride2.jpg) |
| Front wheel | [![Earlier tire](rubber-before.jpg)](rubber-before.jpg) | [![Tire contact](rubber.jpg)](rubber.jpg) |

[contact_views.gd](contact_views.gd) samples the same walker at three points in a stride. The locomotion suite checks both shoes against the animated rig. Fleet, footwork, impacts and panic cover axle positions, gait, rollover and recovery.

## Freight District

Walk behind Air Biscuit Express to see the cantilevered hoist and a meter cabinet on the rear wall. Cast bases, weathered steel, brick piers, opal lamps and a concrete coping replace the striped corner blocks. The new fittings use the same city power and rain signals as the other buildings.

| Scene | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| Upper storey | [![Earlier frame](mill-close-before.jpg)](mill-close-before.jpg) | [![Riveted steel](mill-close.jpg)](mill-close.jpg) |
| Freight entrance | [![Earlier rear wall](mill-back-before.jpg)](mill-back-before.jpg) | [![Hoist and switchgear](mill-back.jpg)](mill-back.jpg) |

Use [district_views.gd](district_views.gd) with `--blocks=mill` after the Godot argument separator for the matched views. The island suite checks that cabinets are solid and hoists clear pedestrians. A camera exclusion box follows each hoist.

### Rebuilding the fittings

The [Blender source objects](../sources/) have named components and materials. In a Python environment with Blender 4.5 bpy, NumPy and SciPy, run the commands below from the repository root. Substitute a local Godot 4.7 executable for `godot` as needed.

```sh
python3 docs/graphics/3.8.39/districts.py FoundryFrame FreightHoist SwitchBoard
godot --headless --path . --script res://docs/graphics/import.gd -- FoundryFrame FreightHoist SwitchBoard
```

The Blender script exports three independent meshes with baked short-range occlusion. The Godot importer indexes the meshes and packs the three levels into one compressed resource per model. Only the packed assets are required at runtime.

## Upper floors

Brownstones now have open fire escapes with return stairs and grated landings. Look for copper finials and planted balconies below mansard roofs, sewn teal canvas on the coastal blocks, and deep bronze-edged sunshades in the financial district. Each type shares its mesh across windows on the same block.

| Scene | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| Wharf | [![Old ironwork](wharf-side-before.jpg)](wharf-side-before.jpg) | [![Return stairs](wharf-side.jpg)](wharf-side.jpg) |
| Mansard | [![Old stone building](mansard-side-before.jpg)](mansard-side-before.jpg) | [![Planted balcony](mansard-side.jpg)](mansard-side.jpg) |
| Coffee | [![Old windows](coffee-side-before.jpg)](coffee-side-before.jpg) | [![Shade cloth](coffee-side.jpg)](coffee-side.jpg) |
| Office | [![Old tower](tower-close-before.jpg)](tower-close-before.jpg) | [![Sunshades](tower-close.jpg)](tower-close.jpg) |

Use the same Blender and import commands with `IronLanding ReturnStair BelvedereRail RivieraShade ExchangeFins`. The [district driver](district_views.gd) checks the live MultiMesh transforms, bounds, mesh budgets and stair alignments before capturing frames. The headless island suite checks mounted parts and triangle counts. Godot's dummy renderer discards the per-instance transforms.

## Through the shop windows

All 42 main-street branches have the actual furniture, floors and menus visible through their glass. Watch a lamp or a counter through the door as you walk past. The camera sees the same object from different angles through each of the three openings. The etched glass inherits the door hinge. The staffed room takes over on approach.

| Scene | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| Taco Hut | [![Display](bell-counter-before.jpg)](bell-counter-before.jpg) | [![Tiles and menu through the window](bell-counter.jpg)](bell-counter.jpg) |
| Slider Palace | [![Display window](castle-entry-before.jpg)](castle-entry-before.jpg) | [![Furnished floor](castle-entry.jpg)](castle-entry.jpg) |

[Counter views](counter_views.gd) covers six businesses at two distances. [Counter bake](counter_bake.gd) runs in a clean test project with an isolated save profile. Run it as a headless Godot script when the shop recipes or locations change, then copy the resulting `assets/detail/counters` directory. The 42 files contain 1,780,999 vertices and total about 24 MiB. The street requests up to four meshes at once, starting 36 m away. The eight-entry address cache is shared with walk-in service. Only one furnished street room is drawn, within 11.4 m. Distant windows retain their cheaper parallax displays. The directory and walk-in suites check branch identity, occlusion, cache bounds, the live door and the mesh handover.

## Recessed shop entrances

Angled jambs bring the opening forward under the awning and set the door back in shadow. A bronze or chrome edge, ribbed glass, low kick plates and a metal threshold frame the entrance. The three existing colonnade and oven designs keep their own surrounds. The door retains its original hinge, handle and approach path.

| 3.8.38 | 3.8.39 |
| --- | --- |
| [![Original café](coffee-entry-before.jpg)](coffee-entry-before.jpg) | [![Brass doorway](coffee-entry.jpg)](coffee-entry.jpg) |

Bake `BrassRecess ChromeRecess` with [streets.py](streets.py) and the same importer used for the upper floors. The three meshes use 1,936, 360 and 144 triangles. The island suite checks every vertex against the 1.62 m opening. The walk-in and threshold suites exercise the door animation.

## Rain on masonry

Window ends and roof drains leave separate streaks. The drops follow variations in the surface, pick up rust at damaged flashing and deposit carbonate along their edges. Deeply eroded patches expose rough grain. The result changes relief, colour and reflectivity as the wall gets wet. The upper-floor sign bay has no sill or drip paths.

| Drizzle | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| Brownstone | [![Old brick](ochre-shower-before.jpg)](ochre-shower-before.jpg) | [![Chipped brick under the cornice](ochre-shower.jpg)](ochre-shower.jpg) |
| Mill | [![Old wall](ware-shower-before.jpg)](ware-shower-before.jpg) | [![Leaching under the mill beam](ware-shower.jpg)](ware-shower.jpg) |

[erosion.py](erosion.py) uses NumPy and SciPy to move moisture down eight 512 × 512 sheets. Run the script from the project directory, then use a Godot graphics device with `--script res://docs/graphics/3.8.39/pack_fields.gd -- sill_erosion`. The packer checks every mip on readback. Both renderers reuse one texture array across all masonry materials. [Masonry views](masonry_views.gd) tests five architectural styles from the same camera positions.

## Rooftop equipment

The pitched shoes of fourteen paired flues sit on the ridges of the sawtooth mill roofs. Six downtown offices now have ballasted microwave dishes with separate dishes, feed horns, conduit and obstruction lights. Thirty-two restaurants have kitchen roof exhausts with a service switch, grille, wiring and sealed junction box. The blade assembly spins separately inside the stationary housing on the same simulation clock as the wall fans. Both stop when the generator goes offline and in photo mode.

| View | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| Mill | [![Old skylight](flues-before.jpg)](flues-before.jpg) | [![Paired flues](flues.jpg)](flues.jpg) |
| Office | [![Old mast](radio-before.jpg)](radio-before.jpg) | [![Microwave dish](radio.jpg)](radio.jpg) |
| Kitchen | [![Restaurant roof](stove-before.jpg)](stove-before.jpg) | [![Guarded fan](stove.jpg)](stove.jpg) |

Rebuild `MicroLink TwinFlue ExtractorFan` with [plant.py](plant.py) and the standard importer. Run [plant views](plant_views.gd) with both renderers and the island, camera, photo and Critical Ass tests.

## Receiving lanes

The island has 392 loading canopies, 34 wheeled bins and 72 deliveries on exchange pallets. The new fittings sit over the existing shutters. Light from the canopy reaches people, cargo and pavement at night, using the same fixture pool as the downtown shops. The channels in front of the shutters and the 3.09 m setback on each side of a through lane keep traffic moving. The ground and collision tests reject steep or obstructed placements.

| Service court | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| Night delivery | [![Closed shutter](alley14-before.jpg)](alley14-before.jpg) | [![Lit receiving dock](alley14.jpg)](alley14.jpg) |
| Sanitation | [![Side street](dock9-before.jpg)](dock9-before.jpg) | [![Hinged lids and fork channels](dock9.jpg)](dock9.jpg) |
| Pallet | [![Old sill](dock13-before.jpg)](dock13-before.jpg) | [![Packing bands and freight](dock13.jpg)](dock13.jpg) |

Use [receiving.py](receiving.py) for `DockSeal RefuseSkip ShippingPallet`. The four bits after the paving style, stored as multiples of 1/64 in the palm band, select the orientation and load type. The ground can now shade the footprint without another texture lookup. [Service views](service_views.gd) checks the actual instance transforms before capturing six addresses. The island, traffic, driving and lighting suites check placement, collision, clearance and power.

## Civic clocks

Four copper lanterns now tell the same time as the phone and HUD. The four faces of each tower have raised Roman numerals, brass bezels, glass dials and separate hands with counterweights. One pair of rotations drives all sixteen dials. Clock motion follows simulation time through a pause, time jump or blackout. Power only affects illumination.

| Local time | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| 10:10 AM | [![Previous tower](clock-0-610-before.jpg)](clock-0-610-before.jpg) | [![Lantern and two dials](clock-0-610.jpg)](clock-0-610.jpg) |
| 8:22 PM | [![Previous dial](clock-0-1222-dial-before.jpg)](clock-0-1222-dial-before.jpg) | [![Night dial](clock-0-1222-dial.jpg)](clock-0-1222-dial.jpg) |

Rebuild `CivicClock` with [civic.py](civic.py) and the district importer. The [view script](civic_views.gd) records the front and side hands at both times. Check the city_clock, island, street_visibility, lighting, metro and critical_ass suites.

## Eye depth

The irises now sit behind a curved, refractive surface. When the camera moves, pigment shifts under the reflection while the corners and blood vessels remain seated in the lids. Each lead has a separate fit for the eyelid shadows and wet lower margin. All residents use the same optical path and sky response. This is an analytical approximation with a filtered catchlight. It does not trace another scene view per eye.

| 3.8.38 | 3.8.39 |
| --- | --- |
| [![Before](cornea-before.jpg)](cornea-before.jpg) | [![Refracted iris and lid contact](cornea.jpg)](cornea.jpg) |

[Capture the cast](cast_views.gd) with `--cast=1`, `2`, `leads`, `locals` or `everybody`. The [lid study](lid_fit.gd) measures eyelid margins in the rendered rest and smile poses. Use it in place of a graphical test script for a new fit. The [eye test](../../../tests/eye_render.gd) also varies the incident ray while holding the lids and aim still. The shift measured about 1.92 to 2.21 mm across two players and three residents on Metal and Compatibility. Both renderers test visibility and closure for 52 eyes, temporarily hiding glasses to see behind them. Player eyewear stays on in the game.

## Brow and lash fit

The [Blender study](../sources/Brows.blend) holds two cropped orbital surfaces and four articulated brows. In the game both complete heads keep the same number of vertices. Each pair of brows has 789 hairs, with short upright strands toward the nose and longer overlapping strokes flowing toward the temples. The bases sit just inside the skin. The end of each lash on the first lead now curls with the lid.

| Lead | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| Pull My Finger | [![Old arch](cast1-eyes-before.jpg)](cast1-eyes-before.jpg) | [![Refitted brows and lashes](cast1-eyes.jpg)](cast1-eyes.jpg) |
| Heartbreaker | [![Old arch over frames](cast2-eyes-before.jpg)](cast2-eyes-before.jpg) | [![Refitted brows above the aviators](cast2-eyes.jpg)](cast2-eyes.jpg) |

Start with [the contact bake](../3.8.32/hairshade.md). Run [brows.py](brows.py) with Blender's Python, NumPy and SciPy, then `godot --headless --path . --script res://docs/graphics/3.8.39/pack_brows.gd`. The packer checks the prior head topology, positions and all four custom channels outside the refit before building either model. Run portraits, principals, wardrobe, cast and the standalone performers test. Inspect the result with eye_render, portrait_render, driving_pose_render and [cast views](cast_views.gd).

## Acting and articulation

Both leads now release the lip seal gradually, roll the corners into the cheeks on a laugh, and move the tongue separately on spoken vowels. A small change to the bevel and height of the incisors breaks up the straight edge. In a full smile the central 2 mm of Heartbreaker's visible enamel measured about 4.7 mm high, down from 6.3 mm.

| Expression | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| Partial laugh | [![Sides opening first](cast1-grin61-before.jpg)](cast1-grin61-before.jpg) | [![Gradual release](cast1-grin61.jpg)](cast1-grin61.jpg) |
| Full smile | [![Previous smile](cast2-grin100-before.jpg)](cast2-grin100-before.jpg) | [![Rounded smile](cast2-grin100.jpg)](cast2-grin100.jpg) |
| Dialogue | [![Previous vowel](cast2-word58-before.jpg)](cast2-word58-before.jpg) | [![Vowel with tongue lift](cast2-word58.jpg)](cast2-word58.jpg) |

[Smile views](smile_views.gd) shows five expressions, two angles and three speech shapes on each live player. [Smile render](../../../tests/smile_render.gd) measures geometry with a colour key after the live deformation. The separate portrait_render test measures the actual enamel in colour. Run both as part of `-CheckGraphics` on each renderer.

## Light through the hair

A 48-direction Blender bake measures how far light reaches each knot through the actual scalp, swept locks and fine strands. A connected mesh filter retains the seams between locks. The game uses their average exposure and directional bias to shade the cut from the sky and street lamps as the actor turns. Reflected and transmitted light follow the guide tangent. The shoulder section also follows the torso. The bake uses 14,896,656 rays. It measures the resting volume, so swinging strands keep their local visibility as they move. No extra meshes, samplers or render passes are required.

| View | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| Forehead | [![Original side part](cast1-roots-before.jpg)](cast1-roots-before.jpg) | [![Short cut in sunlight](cast1-roots.jpg)](cast1-roots.jpg) |
| After dark | [![Former lighting](cast1-late-before.jpg)](cast1-late-before.jpg) | [![Shaded temples](cast1-late.jpg)](cast1-late.jpg) |
| Wet hair | [![Gloss at night](cast2-wet-before.jpg)](cast2-wet-before.jpg) | [![Directional sheen](cast2-wet.jpg)](cast2-wet.jpg) |

Run [fibre_light.py](fibre_light.py) after the brow fit, then [pack_fibres.gd](pack_fibres.gd) with headless Godot. Inspect the [baked exposure in Blender](../sources/HairTransfer.blend) and [hair views](hair_views.gd) in the game. The importer checks both original meshes per lead and only populates the second custom channel on hair. The portraits test checks the directional bounds and distribution on all four layers.

## Part and shoulder guides

The short crest above Heartbreaker's part now follows the main wave. The larger locks disappear under the side of the cut at staggered heights. The rear section swings behind the forward one, and the tips beside the glasses bend around the frame.

| View | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| Temple | [![Exposed tufts](cast2-sweep-before.jpg)](cast2-sweep-before.jpg) | [![Tucked rear locks](cast2-sweep.jpg)](cast2-sweep.jpg) |
| Hairline | [![Strands over brow](cast2-roots-before.jpg)](cast2-roots-before.jpg) | [![Fitted turn](cast2-roots.jpg)](cast2-roots.jpg) |
| Side part | [![Old fall](cast2-locks-before.jpg)](cast2-locks-before.jpg) | [![Frame clearance](cast2-locks.jpg)](cast2-locks.jpg) |

Run [strand views](strand_views.gd) with `--cast=2` on both graphics paths. In the fixed oblique shot, the test keys the swept cap blue, fine fibres gold, short roots white, rear locks green and the forward fall red. It checks two windows for exposed ends and verifies both layers still render. Use [hair views](hair_views.gd) to check the same shot under game lighting.

## Fitted denim on the player rigs

[Denim.blend](../sources/Denim.blend) includes the two waist forms, rear patches, folded front openings, a change pocket, a fly and four domed rivets per pair. [denim.py](denim.py) projects each panel onto its own body, interpolates the original bone weights from the hit triangle and turns the fabric edges back into the trouser mesh. Relative to the original bind body each pair adds 1,360 vertices and 2,270 triangles at the closest distance. The panels join the same surface before the six reduced meshes are built. No new body draw or material slot is needed. The shirt still moves independently.

The topstitching follows the panel coordinates. A strip from the same denim photograph replaces its baked-in seams so those lines cannot cross the pockets. The red woven tab only appears on one of the indigo pockets. The black coated pair uses quieter thread and darker hardware.

| Camera | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| Indigo, back | [Before](cast1-pocket-before.jpg) | [Patches and yoke](cast1-pocket.jpg) |
| Indigo, front | [Before](cast1-hem-before.jpg) | [Openings and fasteners](cast1-hem.jpg) |
| Coated denim | [Before](cast2-pocket-before.jpg) | [Tonal stitching](cast2-pocket.jpg) |

Rebuild using the [performer instructions](../../performers/README.md). The performers suite now runs in the standard test list and checks the panels, both thigh influences, the waist, all weight sums and the single-surface skin. Run principals, wardrobe and locomotion too. Use [dress_views.gd](dress_views.gd) with `--cast=leads` to inspect standing, walking, sprinting and night views on Forward+ and Compatibility.

## Wrist and palm fit

Both bodies now converge on the same elliptical wrist section as the separate hand scan. The Blender rig transfers the last section to the hand bone before the open edge. The terminal rings roll inside each other, with matching tangents, skin tint and environmental light across the bend. The grip shapes, finger joints and palm atlas stay intact. Use the [body build](../../performers/README.md) to recreate the resources.

[Front before](wrist1-1-front-before.jpg) · [Front after](wrist1-1-front.jpg) · [Profile before](wrist1-0-side-before.jpg) · [Profile after](wrist1-0-side.jpg)

[The fixture](wrist_views.gd) uses game meshes with the elbow and palm visible against blue. The new wrist_render graphics test removes all bands and samples both sides of the silhouette with fists open and closed. Across the eight combinations, the biggest edge step on each renderer was one pixel at about 0.47 mm per pixel. It also measures light discontinuities down the middle of the joint. For motion and attachments run performers, cast, footwork, boxing, swim_stroke and principals.

## Street watch and bangles

The on-foot watch now has the blue enamel face that was previously visible in the driving model, plus a crown, lugs, buckle and leather strap. The three stacked bands on the other wrist and the gold bangles taper to the new forearm shapes. All four accessories use the same forearm roll as the body, remain part of the sleeve draws and follow the elbow.

[Blank dial](timepiece-before.jpg) · [Working dial](timepiece.jpg) · [Bangles before](bangles-before.jpg) · [Bangles after](bangles.jpg)

The hour and minute hands on foot and in the cabin now follow the city clock. The sweep hand uses actor time, avoiding two full rotations per second during normal play. Both pause for a photo. The wrist_render fixture compares [2 PM](two.jpg), [5.45 PM](five-forty-five.jpg) and a separate seconds advance. Repeating the same time produced zero changed pixels on both renderers. Also run city_clock, driving_pose_render, photo, cast, performers, footwork and boxing.

## Separate cotton responses

[The editable scene](../sources/Gathers.blend) contains six Blender simulations and the resulting fit shapes. Each shirt takes a standing load and two opposite forward reaches. [gathers.py](gathers.py) filters out bulk movement the skeleton already supplies. It bounds the sharpest changes around the side seam and transfers the radial offset and change in normal onto the shirt. The inside and outside move together. Each actor has one tension spring for the direction change and the existing two rings and cloth contacts at the waist. Wet cloth responds more slowly. The game loads three vertex channels per shirt and does no Blender work at runtime.

| Player | Waist detail | Moving |
| --- | --- | --- |
| Pull My Finger | [Before](finger-cloth-before.jpg) / [After](finger-cloth.jpg) | [Before](cast1-dash-before.jpg) / [After](cast1-dash.jpg) |
| Heartbreaker | [Before](singer-cloth-before.jpg) / [After](singer-cloth.jpg) | [Before](cast2-walk-before.jpg) / [After](cast2-walk.jpg) |

Follow the [knit build](../../detail/README.md). The detail test verifies the new fields, opposing reaches, reversed lining normals and pinned regions. Peak changes were 5.57 and 5.34 mm. The performers test exercises direction changes, recovery, wetness and long frames at 30, 60 and 120 Hz. The cotton_render fixture isolates the jersey under fixed light and switches shoulders on the actual mesh. Both renderers changed thousands of pixels across the knit with zero changed pixels in the binding and reset checks. Use [dress_views.gd](dress_views.gd) for street lighting and the stride poses.

## Shoes through a turn and stop

The runner owns actual distance, speed, steering, impacts and footfall timing. [foot_plant.gd](../../../scripts/foot_plant.gd) uses those values to carry a planted contact forward in street space while the other foot recovers. It limits twist, reach and crossing, releases the foot through toe-off, then lets the existing terrain and joint solvers place the leg. At a stop, the airborne foot finishes its arc and the support foot can step in after the transfer. Duration follows remaining travel. Teleports, scripted poses, launches, boxing and kicks drop the contact history.

[step_views.gd](step_views.gd) drives the runner through the same jog, curve, sprint and brake for both players. See the [turn before](plant1-061-before.jpg) and [after](plant1-061.jpg), the [brake before](plant1-114-before.jpg) and [after](plant1-114.jpg) and the [second player's brake](plant2-114.jpg) and [recovery](plant2-122.jpg). Use the motion test to measure contact, as individual frames only show pose.

`step_transition` compares the same rig with and without the placement pass. On the 60 Hz curve the sum of ball-of-foot travel over 30 consecutive flat-contact pairs fell from 203.6 mm to below 0.06 mm for both players. These figures are from the flat fixture, exclude heel and toe roll and do not measure all possible surfaces. At 30 and 120 Hz both players retained the control's contact count. A separate sweep varies release timing and grip. All 24 stops settled and peak ankle speed after the root stopped was under 2.89 m/s. Also run performers, footwork, sprint, air, boarding, boxing, swim_stroke and stunt.

## Starts, bends and brakes

The street player has six short additional captures from Ian Mason's 100STYLE dataset (CC BY 4.0, [credits](../../../assets/ART-CREDITS.txt)). Each supplies hip angles, chest, gaze relative to chest, and two arm channels. The [extractor](transitions.py) removes travel, filters and resamples them to 32 frames. It removes the posture already contributed by the gait cycles. The new runtime layer mirrors the recorded weight transfer for opposite turns and leading arms, blends by speed and lets the shoulders settle after a halt. Action poses keep priority.

| Neutral file | Straight reference | Start | Brake | Bend |
| --- | --- | --- | --- | --- |
| FW | 574–653 | 239–301 | 162–233 | 2786–2882 |
| FR | 498–544 | 281–346 | 161–244 | 1390–1494 |

Place the original two BVHs as described in the [motion guide](../../motion/README.md). Run `python -B docs/graphics/3.8.39/transitions.py` with NumPy and SciPy. Run step_transition, locomotion, performers, footwork, sprint, foot_patrol and boxing. The step test also checks symmetry, continuity at clip boundaries and recovery at 30, 60 and 120 Hz.

| [Start before](launch-before.jpg) | [Curve before](corner-before.jpg) | [Brake before](deceleration-before.jpg) |
| --- | --- | --- |
| [Start after](launch.jpg) | [Curve after](corner.jpg) | [Brake after](deceleration.jpg) |

## Shoulder movement in the crowd

Street rigs within 26 m use the same six motion captures as the leads, weighted for the residents' shorter steps. The captured head turn leads the rib cage and the arms follow as the walker slows down. `citizen_transfer.gd` measures each completed step before the AI chooses the next one. Only the spine, head and arms receive additive rotations. Losing the camera, reusing a rig, taking damage, sparring, panic and directed performances suspend this layer.

`locomotion` checks for a real forearm shift and gaze change in the imported skeleton while the ankle stays still. It also exercises stopping, disabling and reusing a rig. Rechecked `step_transition`, `panic`, `locals`, `street`, `foot_patrol`, `island` and `boxing`.

## Faces around the island

A returning resident keeps their bone structure, haircut, hair colour and degree of greying between walks and taxi rides. The first eight IDs retain their original age draws. In the first 120 residents, 16 have substantial silver through the hair. The others include dark, warm, lightly greying and blonde cuts. Silver comes in sooner at the temples. Wrinkles under the lower lids and around the smile move with the face.

| Resident | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| Curls | [![Previous](years-curly-before.jpg)](years-curly-before.jpg) | [![Today](years-curly.jpg)](years-curly.jpg) |
| Beard | [![Previous](years-beard-before.jpg)](years-beard-before.jpg) | [![Today](years-beard.jpg)](years-beard.jpg) |
| Long hair | [![Previous](years-long-before.jpg)](years-long-before.jpg) | [![Today](years-long.jpg)](years-long.jpg) |

[years.py](years.py) samples six adult MakeHuman shape pairs with Blender's BVH. The fit uses visible polygon area, registers the lid margins in depth and approximates displacements with eleven radial basis functions. Run with the Blender environment used for the other bakes to regenerate `years_fit.gdshaderinc`. The vertex shader deforms skin, beard and mouth together and tilts the normal with the gradient of the field. All ages share eleven street meshes. The two leads keep their separate faces.

[locals_views.gd](locals_views.gd) captures the same nine IDs and poses at two angles. `portraits` checks the age range and that individual faces match between walker and passenger. `portrait_render` switches off the shape correction and silver in separate passes and measures a change at the cheek and crown with an unchanged eye socket on both renderers.

## Street tailoring

Five builds on each adult pattern now carry a different distribution of fabric over the upper hip, belly, ribs and shoulder blades. Pockets, snaps and lapels attach after these adjustments. Duty belts retain their original fit. The compressed table is about 60 KB, used once per garment in the shared outfit cache.

| View | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| T-shirts | [![Previous](cut-tee-before.jpg)](cut-tee-before.jpg) | [![Today](cut-tee.jpg)](cut-tee.jpg) |
| Jackets | [![Previous](cut-suit-before.jpg)](cut-suit-before.jpg) | [![Today](cut-suit.jpg)](cut-suit.jpg) |

1. Run [resident_patterns.gd](resident_patterns.gd) with Godot headless in a development copy to write the unmodified T-shirt rings to `.build-tools/graphics/locals`.
2. Run [merchant.py](merchant.py) with the Blender environment and that directory as its argument. It fits ten high resolution cloth panels, compresses them against the lining using pinned hems and shoulder seams, then resamples the resulting folds to the original topology. [StreetPatterns.blend](../sources/StreetPatterns.blend) includes the Blender setups and the fitted game surfaces.
3. Run the Godot script again with `-- --compile` to create `resident_cut.res`. Run [tailor_views.gd](tailor_views.gd) for six rows of five builds at three angles.
4. `wardrobe` checks ten different displacement fields, locked seams and the range of actual shirt depth. Also checked `performers`, `quick_bites`, `locomotion`, `boxing` and `locals`.

## Creases in the sun

| Same build with the previous relief | New relief |
| --- | --- |
| [![Earlier knee and cuff](cuff-before.jpg)](cuff-before.jpg) | [![New knee and cuff](cuff.jpg)](cuff.jpg) |

The earlier image here is the intermediate 3.8.39 build with the new jacket already fitted. In [tailor_views.gd](tailor_views.gd), the knee in `cuts1-front` at x 284, y 990 (51 × 59 px) had a fine luminance variation of 10.26 / 255. The new bake measures 2.36. Two patches on `cuts2-front` at (1181,1001,47,59) and (1301,998,63,62) went from 10.12 and 12.23 to 3.54 and 4.23. These are spatial measurements in still Metal frames at 2560 × 1440. Take the standard deviation of Rec. 709 weighted RGB minus a Gaussian blur of 0.95 px on each crop.

[pressure.py](pressure.py) compresses three cloth tubes against a lining in Blender, with separately pinned hems and a small twist. [Compression.blend](../sources/Compression.blend) has the simulation setups. Run [pack_fields.gd](pack_fields.gd) with `-- pressure` to pack the slopes, relief and print wear. All three layers share the original texture slot. Mip filters can now average slopes before shading. `wardrobe` checks each slope field, actual dyed pixels and all three animated geometry levels. It also runs in `-CheckGraphics` on both rendering paths.

## The Finger's side part

| Camera | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| High three-quarter | [![Previous](finger-part-before.jpg)](finger-part-before.jpg) | [![New](finger-part.jpg)](finger-part.jpg) |
| Chase | [![Previous](finger-back-before.jpg)](finger-back-before.jpg) | [![New](finger-back.jpg)](finger-back.jpg) |

[sidecomb.py](sidecomb.py) fits both banks of a swept part against the real head, with short curved locks over the ear and across the rear of the crest. The persistent mesh adds 120 locks and the close groom adds 720 finer strands. The two existing draw calls, cap behaviour and distance cutoffs are unchanged. [hair_views.gd](hair_views.gd) with `--cast=1` includes high, side, rear, wet and night views.

The bake measures geometric coverage by tracing 2,400 rays over the temple strip against the main shell and scalp separately. The number that reached the outer hair first rose from 667 to 2,378. Maximum separation was 9.01 mm. This is a local check of mesh coverage before the shader feathers the ends. `portraits` verifies the tangents, comb directions and coverage of all 162 angular bins in the packed game assets.

Run [fibre_light.py](fibre_light.py) as before. It now calls [sidecomb.py](sidecomb.py) before tracing both heads and both grooms. The packers validate the shared head and animation data and recognize the marked part at the end of the two Finger meshes. Finish with [pack_fibres.gd](pack_fibres.gd) even after a brow-only rebuild.

## Passing traffic in clearcoat, glass and the inside mirror

[Matched 3.8.38 view](gloss-12-before.jpg) · [3.8.39](gloss-12.jpg) · [Night before](pass-22-before.jpg) · [Night after](pass-22.jpg)

![Passing a red SUV at the crossing](gloss-12.jpg)

The blue coupe picks up the wheels and doors of a vehicle beside it. Its rear-view glass can pick up a following car outside the camera's view. On High with rays enabled, the game uploads at most 640 bytes per changed frame across all panes and painted panels. Eight nearby vehicles share one distance atlas. A slab test rejects the host and empty paths before tracing. The shader chooses the nearest surface, including the vehicle's orientation, colour, brake state and power at each of the four lamp circuits. The door crown is shallower below the shoulder line so the reflection has room to travel. Balanced skips this pass.

These are approximations at 6 cm resolution. Fine trim, occupants, decals and dents do not resolve in a reflected car. The reflection fades between 11 and 19 m from the panel and 17 and 28 m from the camera. No extra scene camera or per-car render target.

To rebuild, run [traffic_moulds.gd](traffic_moulds.gd) with an isolated profile, run [traffic_volume.py](traffic_volume.py) in Blender Python with the directory of 15 binary meshes, copy the resulting `traffic.volume` to `.build-tools/graphics/models/`, then run [pack_traffic.gd](pack_traffic.gd) with a graphics device. It checks all 96 planes after reload. [traffic_views.gd](traffic_views.gd) takes the street shots. `traffic_render` checks all 15 shapes, orientation, hidden vehicles, paint occlusion, RT off and self rejection. Breaking one rear circuit removed 656 of 1,312 lit pixels on Metal and 649 of 1,298 on Compatibility.

## Storefronts at their own addresses

[Silent But Deli before](deli-glass-before.jpg) · [After](deli-glass.jpg) · [Slider Palace before](slider-glass-before.jpg) · [After](slider-glass.jpg)

![The deli and the pickle sign reflected in the coupe](deli-glass.jpg)

The High vehicle shader looks up the actual wall intersected by a ray. Each of 95 locations has two orthographic exposures with the front at 384² and each return wall at 128². The 190 compressed layers occupy 23.8 MiB on the GPU. The city grid records the layer at each central or outlying commercial address. Silent But Deli uses the position and normal of its entrance so the tower keeps its floor data and lighting. Blackouts dim the signs and interior, and the light follows the clock through twilight. Other buildings and upper floors retain their existing procedural reflections. Balanced retains the inexpensive Puff Street environment on Forward+.

The images are static. They include displays, signs and interiors, with no moving pedestrians or vehicles baked into the street. The glass and paint trace moving traffic separately. [shop_faces.gd](shop_faces.gd) captures 760 wall views from the live game under Metal with an isolated profile. Copy its `user://shop_faces.res` to `assets/detail/` after the byte-for-byte reload check. Rebuild after renaming or relocating shops. [storefront_views.gd](storefront_views.gd) takes the street shots. The island test checks the 95 addresses. The `shop_render` test compares 14 projected views on each renderer with the original texture data and switches the power off. Maximum mean absolute RGB error on the fronts was under 2% of full scale on both paths.

## Wing mirrors that turn with the doors

[Coupe before](wing-11-before.jpg) · [Following SUV](wing-11.jpg) · [Clear lane](away-11.jpg) · [Old saloon before](wing-3-before.jpg) · [After](wing-3.jpg)

![A vehicle behind the coupe, outside the view of the camera](wing-11.jpg)

The silvering follows the Blender lens, with a tighter radius on the passenger side. [mirror_fit.gd](mirror_fit.gd) reads the lens centres from the 12 modern designs and two older donors. The wagon has separate centred meshes on its door brackets. The glass keeps its reference frame when a door opens, including the wagon's original collision offset. The older saloons recess the end of the stalk to clear the lens. There are no additional closed-car draws.

Rays skimming a hood have a minimum stride and a larger step budget. Mirror glass samples the slope just outside the surface for the reflected vehicle's highlights. This is still a coarse 6 cm field, visible at the 11° inspection zoom in [wing_views.gd](wing_views.gd). The `traffic_render` checks returned zero gaps across 3,410 hood and windshield probes. The updated trace removed 632 of 1,259 brake pixels on Metal and 602 of 1,204 on Compatibility with one broken circuit. `boarding` tests both hinges, transitions and a deflected estate bracket.

## Door and dashboard lighting

[Boarding before](reading-before.jpg) · [After](reading.jpg) · [Driver before](at-wheel-22-before.jpg) · [After](at-wheel-22.jpg)

![Night drive in the coupe](driver-2.jpg)

The front glass transmits more light than the smoked rear windows. At grazing angles reflections take over, and distant panes close up before the 22 m cabin cutoff. One set of lamps follows the current vehicle. Opening either door lights the upholstery and the curb, then the overhead bulb fades over 0.63 seconds. The instruments give the driver a softer fill at night. A shared lamp keeps the cost independent of traffic density.

[console_lamp.py](console_lamp.py) builds the Blender fixture with two ribbed lenses. [cabin_fit.gd](cabin_fit.gd) measures headliner clearance. The boarding suite checks both hinges on all 15 shells, passenger pickup, fading, suspension and teardown. The wiper, driving pose, instrument cluster and optics render tests passed on Metal and Compatibility. [dome_views.gd](dome_views.gd) records the matched exposures, including the dashboard and seat corrections above.

## Sand, road spray and drying paint

[Street before](coast-car-before.jpg) · [After](coast-car.jpg) · [Sill before](sill-dust-before.jpg) · [After](sill-dust.jpg) · [Open door](sill-door.jpg)

![Sand along the two wheel arches and the sill](coast-car.jpg)

[Clean wheel](tread-clean.jpg) · [Coast run](tread-sand.jpg) · [Ten seconds after rain](sill-wet.jpg) · [After service](sill-serviced.jpg)

Each car carries its own dirt and moisture through the current run. The finish samples actual distance and road material ten times per second or less, excluding long jumps and respawns. Dry pavement leaves a little salt. Sand coats the rocker panels much faster. Spray still reaches the car while the asphalt is wet. A parked car washes clean in sustained rain, and driving speeds drying. Repairs and resprays clear the deposits. These are visual changes with no effect on handling or saves.

[silt.py](silt.py) simulates four 5.12 m strips of spray, impacts, runoff and mineral edges. Run it with NumPy and SciPy, then [pack_fields.gd](pack_fields.gd) with `-- tread_throw`. The paint shader reuses the window stop slot for surface history. Tyres and rims share a coarser update, including the street wheel proxy. Distant parked vehicles continue drying without updating draws. The last, single-mesh horizon proxy keeps its baked finish.

[spray_views.gd](spray_views.gd) samples the coastal path before photographing the same vehicle back at the crossing. The fleet test checks accumulation, repair, hinges, wheel proxies and drying out of view. Simulated paint moisture on a parked car after the storm was 0.8125 at ten seconds and zero at sixty seconds. The tyre, optics, traffic, motor, crumple and wiper render checks passed on both graphics paths.

## Brake lights in a queue

[Waiting car before](queue-before.jpg) · [Running lights](follow.jpg) · [Braking](queue.jpg) · [Fog](fog.jpg)

![Signal light on the grille of the following vehicle](queue.jpg)

[Pedestrian before](footbrake-before.jpg) · [Brake light](footbrake.jpg) · [Turn signal](indicator.jpg)

Brake lamps and flashing turn signals now throw red and amber onto nearby surfaces above the road at night and in wet weather. A horizontal halo gathers around each bright lens in fog. The dipped headlamp patterns and asphalt reflections keep their separate optical passes. The spill uses one additional instanced draw, with a maximum of two volumes per vehicle. It fades from 16 to 24 metres. Short clearance checks per illuminated side limit the reach at walls and traffic. Surface orientation and depth come from the camera, so a fully transparent surface won't catch this pass.

[queue_views.gd](queue_views.gd) records the pedestrian and the following grille. The power suite checks both turn signals and circuit outages on all 15 bodies. The lamp return suite checks light colour, idle versus braking, mist and an opaque blocker. Mean red on the test wall rose from 0.087 to 0.304 on Metal. The blocked patches were black on both renderers. The existing low beam and lens checks passed as well.

## Live instruments in the coupe and patrol cars

[Dash before](city-dash-before.jpg) · [After](city-dash.jpg) · [Parked](parked-dash.jpg) · [Original screen](city-lcd-before.jpg) · [Heading north](city-lcd.jpg) · [After turning](turn-lcd.jpg)

![Actual phone guidance on the centre screen](city-lcd.jpg)

The two Blender needles read speed in mph and engine speed in thousands of rpm. Their scales, printed marks and centre pins belong to the dashboard in [Garage.blend](../sources/Garage.blend). [parts.py](../../detail/parts.py) creates the model. The traffic and touring dashboard shaders share digit shapes. Each car has its own readings. The display and lamps go dark with the ignition.

The phone supplies up to eight upcoming route segments. Position, yaw and route update even at a constant speed. An orange marker appears only at a confirmed end. A partial route stays open. A patrol car driven by an officer has its own heading and speed with no player route. There is no second navigation calculation or live map camera. [navigator_bake.gd](navigator_bake.gd) draws the base map once from the atlas and the occupied lots at one pixel per metre. Copy its checked `user://navigator.res` to `assets/detail/` after road changes.

The detail test checks independent cars, turns, partial and cleared pins. The cluster render test samples the needle at two speeds and engine loads and checks the route before and after a right turn on Metal and Compatibility. [panel_views.gd](panel_views.gd) places an inspection camera inside the cabin.

## A clearer view through the wheel

[Before](straight-view-before.jpg) · [After](straight-view.jpg) · [Left lock](left-view.jpg) · [Right lock](right-view.jpg) · [Night](night-spoke.jpg)

![Swept spokes and the driver's hands](straight-spoke.jpg)

The blue car keeps its 32 mm grip, steering axis and original contact angles. The horn pad sits lower and both spokes sweep down around the instruments. The [Blender wheel](../sources/TouringWheel.blend) has a saddle-stitched inner seam, leather joints, perforations, thumb switches and a blue enamel badge. The button markings light up with the ignition. These switch details are cosmetic. The model uses one draw with 11,700, 3,744 or 992 triangles and leaves the eleven passenger designs and the police vehicles alone.

Build [touring_wheel.py](touring_wheel.py) with `TouringWheel`, then run the graphics importer with that key. Both images in the wheel comparison use the new gauges. [grip_views.gd](grip_views.gd) inspects through the wheel and over the driver's shoulder. Rays from the inspection point to 51 targets on the marks and needle sweeps reached 35 targets with the new spokes versus 20 before. The fleet suite checks those rays, switch power and leather thickness. The driving pose and cluster renders passed on both graphics paths.

## What happens during a camera pan?

[The same view](motion_views.gd) of the elevated tracks, trestle, a night street and the skyline was rendered in High (2× MSAA + FXAA) and TAA on an M5 Max. These are native crops during the pitch change, before changing the sleeper shader.

| High | TAA |
| --- | --- |
| [![High track](msaa.jpg)](msaa.jpg) | [![Temporal track](temporal.jpg)](temporal.jpg) |

TAA reduced average camera-aligned brightness variation on the tracks from 3.33 to 1.27 levels out of 255. Edge contrast also fell from 16.08 to 12.28. On stopping, the average absolute difference from the settled frame was 0.18 levels with High and 2.72 with TAA. Small signs, window frames and the transverse rail bridge lose definition. High keeps its existing settings. The next steps target the surfaces that flicker.

| Metal at 2560×1440 | Day median ms | Storm median ms | Storm p95 ms |
| --- | ---: | ---: | ---: |
| High, first pass | 10.86 | 11.37 | 12.12 |
| TAA, first pass | 12.09 | 17.92 | 21.57 |
| TAA, repeat 1 | 13.02 | 13.48 | 14.41 |
| High, repeat 1 | 11.98 | 12.60 | 13.42 |
| High, repeat 2 | 12.66 | 12.52 | 13.43 |
| TAA, repeat 2 | 14.09 | 13.56 | 14.53 |

The first slow storm pass didn't recur in two reversed-order repeats. These are wall times waiting for frame presentation in an isolated moving camera test with ordinary gameplay processing paused. They include variation from other work on the machine. Use the shipped application benchmark for play performance.

Use the same procedure as for the lighting views, adding `--disable-vsync --max-fps 0 --rendering-method forward_plus` before `--script`. Put `--repeat` after the argument separator for two opposite-order timing passes, or `--standard --no-bench` to capture only High pans. Each pass warms for 120 frames, then times 300 without any readbacks. A separate pan pass saves PNGs and 28 RGB crops per view in the profile. Run `python3 motion.py "path to profile game data"` with NumPy and SciPy. The analysis registers 24 frames with the known camera rotation, reports per-pixel standard deviation sampled at two-pixel intervals, and compares the last moving frame and three stops to a frame 22 ticks after stopping. Animated objects, lighting and interpolation error contribute to those figures.

## Windward and Crosstown track beds

[![Updated track bed at the same camera position](creosote.jpg)](creosote.jpg)

The 36 timber sleepers, heel plates and clamps in each 23 m bay still come from [the Blender rail bed](../../overnight/railbed.py). When the spacing of the timbers falls below 11 projected pixels, the metal stops glinting and the profile gradually sinks into the gravel. A filtered footprint takes over, aligned with the tops of the timbers and accounting for the dark vertical face at low angles. The switch is complete before a group of five spans can leave the scene.

| Same 24-frame pan | Old mean variation | New mean variation | Pixels over 10 levels, before → after |
| --- | ---: | ---: | ---: |
| Distant timbers | 15.83 | 3.62 | 71.34% → 8.03% |
| Midrange fasteners | 11.19 | 5.65 | 55.81% → 15.89% |
| Foreground | 4.20 | 4.25 | 9.47% → 9.92% |

These are small regions of the track defined in [motion.py](motion.py). Across the entire central crop mean variation went from 3.33 to 3.19. The foreground still uses the original detail. [railbed_render](../../../tests/railbed_render.gd) checks both orientations at 18, 113 and 152 m with a fixed orthographic scale. It confirms readable timber and stone at the correct phase, plus identical frames with and without distant geometry. The instance tag uses opaque mesh paint with white RGB to preserve the vertex colours in Compatibility.

## Window ironwork seen from the train

[Two camera sweeps](ride_views.gd) follow 831 m of Windward in daylight and 348 m of Crosstown after dark. They place the eye at 1.626 m above the train datum, looking forward without the car obstructing the view. [The closer survey](sash_views.gd) looks back at the same central district from the air and from street level.

| View | Former distance cuts | Graded meshes |
| --- | --- | --- |
| Noon | [![Bare building at noon](casements-12-before.jpg)](casements-12-before.jpg) | [![Trim and plantings at noon](casements-12.jpg)](casements-12.jpg) |
| Night | [![Bare building at night](casements-22-before.jpg)](casements-22-before.jpg) | [![Trim and plantings at night](casements-22.jpg)](casements-22.jpg) |

The original ranges removed a whole lot's upper railings, stone surrounds, flowers and casements at 46, 51, 77 and 103 m respectively. Across the historic centre 259 guards and 556 surrounds now have four levels each, ending at 24 and 8 triangles. Both retain the original close meshes and material bindings. The existing three levels carry the 1,597 upper frames and 94 flower boxes. Their last level remains visible with the architecture. The startup pass for small street props now preserves these choices even with deferred mesh bounds.

In the 14 High survey frames, keeping the trim cost 3 to 71 additional draws. The change in triangles ranged from a saving of 32,688 to an increase of 7,096. The additional draws are the cost of keeping each building's own culling bounds. The gallery uses native crops of the 18° long lens view. Separately captured [daylight](windward.jpg) and [night](crosstown.jpg) contact sheets show both lines.

Recreate the levels in [WindowIrons.blend](../sources/WindowIrons.blend) with [window_irons.py](window_irons.py) under Blender Python, then run [pack_irons.gd](pack_irons.gd) headless as in the [detail kit](../../detail/README.md). The detail suite verifies the saved index buffers and every mounted group after the street pass runs.

## Rooftop machinery

| Distance view | Four operating fans |
| --- | --- |
| [![Original far mesh](roof-bed-before.jpg)](roof-bed-before.jpg) | [![Roof with blades and grilles](roof-bed.jpg)](roof-bed.jpg) |

The lightest of the three Blender meshes now has 1,132 triangles for both condenser banks together. It retains all four rolled collars, motors and sets of six blades, plus the central cabinet and connected copper elbows. The same packed pivots drive all 284 rotors on 71 roofs. The banks, hooded vents and tanks stay attached beyond the old 120 and 144 m cuts. All use the same surface and power grid as the original close models.

The [Blender generator](../../overnight/mechanical.py) writes [Roof Plant.blend](<../sources/Roof Plant.blend>) and the [roof components](../../overnight/pack_mechanical.gd). [condenser_render](../../../tests/condenser_render.gd) reads back each set of indices at a common scale. It checks movement inside every collar, stationary housings, paused time, power loss and factory glazing. [sash_views.gd](sash_views.gd) supplies the matched roof crops.

## Roof contact and runoff

| Surface | Previous | With equipment marks |
| --- | --- | --- |
| Mineral felt | [![Original banks](chillers-sun-before.jpg)](chillers-sun-before.jpg) | [![Banks with contact](chillers-sun.jpg)](chillers-sun.jpg) |
| Wet tank deck | [![Original tank](tank-rain-before.jpg)](tank-rain-before.jpg) | [![Tank footings in rain](tank-rain.jpg)](tank-rain.jpg) |

[roof_marks.py](roof_marks.py) reads the Blender source at full detail. A 25 mm grid samples the mounting pads from below and casts 64 cosine-weighted rays across the hemisphere at open locations. A separate runoff pass moves deposits across the felt, guided by the height variation and fall of the deck. The four layers contain the banks, banks with a tank, banks with an extractor, and skylights. A setback tower omits these imprints on its clear lower deck. Weather changes how the pooled film reflects the sky.

Use [pack_fields.gd](pack_fields.gd) with `-- roof_marks` to pack the four channels of contact, sediment, oxide and rain exposure, including all mip levels. The [camera pass](roof_views.gd) uses live rain, clouds and moving fans. The graphics check removes the equipment itself and compares the same points on a blank roof with each installed layout. Direct specular light is disabled in that check to isolate diffuse shade from glare.

## Evening workshops and apartments

| Window | Earlier in this build | New Cycles exposures |
| --- | --- | --- |
| Sign repair and stockroom | [![Apartment curtains at work](sign-shop-before.jpg)](sign-shop-before.jpg) | [![A neon slice and shelves](sign-shop.jpg)](sign-shop.jpg) |
| Bottling hall | [![Previous mill](bottling-before.jpg)](bottling-before.jpg) | [![Steel tanks](bottling.jpg)](bottling.jpg) |
| Apartment | [![General wash](bookcase-before.jpg)](bookcase-before.jpg) | [![Picture lights and lamp](bookcase.jpg)](bookcase.jpg) |

[The ten fixed views](flat_views.gd) use actual addresses on the west side at 21:50. Eight apartments retain their daytime floor plans. Individual reading lights, a stereo, screen bounce and shelf lighting change the look after sunset. Four workshop sets replace domestic curtains in industrial buildings day and night. Each frontage has a main work area and the adjoining rooms show desks or parts storage. The existing animated office staff can cross behind the benches.

Run [night_windows.py](night_windows.py) in Blender 4.5 with Cycles to rebuild [Evening.blend](../sources/Evening.blend) and 24 passes. Supply them with the [existing tower passes](../3.8.32/suites.md) to [night_floors.gd](../night_floors.gd) in Godot with a display. Layers 42–53 pack the rear wall and premultiplied foreground side by side. The material clips the furniture against the room box and limits both mip taps to their own elevation. This adds 6.9 MB on disk and uses the same sampler on both renderers.

The skyline graphics test probes the three ranges independently with black and white replacements. Metal detected 1,787 office, 711 residential and 605 industrial samples. Compatibility detected 1,329, 640 and 580 respectively. All dimmed with the power off. No sample crossed to another building in this test. The reflected-floor switch test also passed on both renderers.

## Keeping lit windows steady in motion

The wall shader now integrates both edges of a narrow rail. When a pixel straddles two windows, it uses the neighboring tenant's actual light switch and tint for the overlapping area. The neighboring room uses an average transmission value to keep the expensive furniture projection to one per pixel.

[glazing_render.gd](../../../tests/glazing_render.gd) moves four towers one pixel in quarter steps with screen-space AA off. A jump is an intermediate sample differing from the interpolated endpoints by more than 0.103 on a 0–1 display scale. The test also checks brightness and contrast so a blank or heavily blurred wall fails.

| Distance | Metal vertical, before → after | Metal horizontal | Compatibility vertical | Compatibility horizontal |
| --- | --- | --- | --- | --- |
| 334 m | 0.48 → 0.14% | 3.39 → 0.82% | 0.37 → 0.07% | 2.98 → 0.69% |
| 752 m | 1.26 → 0.36% | 2.15 → 0.35% | 0.05 → 0.00% | 1.36 → 0.04% |
| 1,100 m | 4.73 → 0.47% | 4.23 → 0.40% | 0.91 → 0.01% | 2.66 → 0.06% |

Run the [motion driver](motion_views.gd) with `--standard --facades --no-bench` and [score the frames](motion.py). On Metal High with regular MSAA and FXAA at 2560 × 1440, registered whole-crop deviation over 24 frames changed from 1.81 to 1.63 across the bay, 2.96 to 2.82 from above the rail line and 2.12 to 1.97 along the street. Mean edge strengths changed from 10.12 to 9.74, 15.24 to 14.93 and 12.49 to 12.13 respectively. The measurements include blinkers, moving signs and real room light changes.

## Lit rooflines and the 97.3 tower

[sky_lamps.py](sky_lamps.py) reads the highest Blender mesh from each of the eleven skyline families. It rasterizes all four elevations with nine samples per texel. Use [pack_fields.gd](pack_fields.gd) with `-- sky_lamps` to pack the 44 slices and their mip chains. The red and green channels hold separate light coverage for the trim and white station numerals. Blue stores the depth weighted by the light coverage, and alpha holds building coverage. The instance colour alpha identifies the source shape. This keeps the original shared material, draw batches, aircraft blinkers and room switches.

The material transitions from geometry to integrated coverage on the actual roof as pixels widen from 36 to 147 mm in model space. Depth testing against the baked emitter avoids projecting letters onto a recessed studio. The numerals have a separate filter to maintain their counters and gaps.

[crown_render.gd](../../../tests/crown_render.gd) tests every elevation, checks instance addressing, measures the break between the illuminated digits and moves all eleven buildings by one pixel in eighth steps. The mean absolute departure from linear motion fell from .03185 to .02552 on Metal and .03659 to .02794 on Compatibility. Both resolved four groups of strokes on the test sign. The real 24-frame pan across the station and antenna measured 4.923 display levels of registered variation, down from 5.304. The wider rooftop strip across the bay measured 2.760, down from 2.881. [motion.py](motion.py) reports each crop with the full view.

## Mechanical penthouses

| Address | Earlier in this build | Blender replacements |
| --- | --- | --- |
| Three-band housing, day | [![Old housing](intake-before.jpg)](intake-before.jpg) | [![New fluted housing](intake.jpg)](intake.jpg) |
| Same roof after sunset | [![Old bands](lit-intake-before.jpg)](lit-intake-before.jpg) | [![Recessed cove](lit-intake.jpg)](lit-intake.jpg) |
| Paired towers | [![Old piers](twin-masts-before.jpg)](twin-masts-before.jpg) | [![Radio shafts](twin-masts.jpg)](twin-masts.jpg) |
| Stepped vent | [![Old terraces](terraces-before.jpg)](terraces-before.jpg) | [![Three intakes](terraces.jpg)](terraces.jpg) |

[Fixed cameras](mech_views.gd) visit a west-side housing, twin antenna shafts and a stepped enclosure. [penthouses.py](penthouses.py) and the regular graphics importer build `BeaconRoom CascadeVent RadioShaft`. The 66, 25 and 44 installations share 18 batches. The top slab, fan footprint and operating clearances follow the original plan. The three shapes keep 228, 528 and 216 triangles respectively at long range.

A camera ray at the brightest streaks traced back to rooftops near (−81, 57, 287) and (242, 48, −241). Each old light strip occupied a thin box in front of a second box. The new fixtures integrate their light over the width of the pixel and maintain coverage on both fins and backing when individual parts become too small to resolve. [The motion check](motion.py) measured 9.606 → 5.024 and 13.427 → 7.201 display levels of temporal deviation on those two roof crops. Both use the 24-frame Metal High pans in `--facades` mode. The island suite verifies the count, reach, maximum detail reduction and mounting heights. Both renderers also check the five illuminated sections with and without power at 81, 201 and 317 mm per pixel.

## Pickets and guide lights along the river

| Angle | Earlier in this build | Filtered infill |
| --- | --- | --- |
| Across the bend | [![Plain openings](grille-before.jpg)](grille-before.jpg) | [![Fan pattern](grille.jpg)](grille.jpg) |
| Night approach | [![Rails](brass-before.jpg)](brass-before.jpg) | [![Pickets](brass.jpg)](brass.jpg) |

All 408 bridge sections retain the solid main posts, deck shoes, cap rails and original shadow silhouettes. The close view uses the detailed geometry. Between 5 and 10.5 mm per pixel a filtered view of the same 2.7 m grille comes in. One additional draw per visible span covers both sides. The coastal sections share their curved frames with the physical posts. The bridge graphics suite checks all 48 curved bays on both rendering paths, their alignment within 5 mm of the road boundary, and the lamp response from 6.9 to 32 mm per pixel.

After [the existing Blender export](../../overnight/riverworks.py), run [bridge_panels.py](bridge_panels.py) with NumPy and SciPy. It classifies welded pieces in the three original levels and rasterizes the full fan at nine samples per texel. The channels contain painted steel, brass, reflector and total coverage. Run [pack_fields.gd](pack_fields.gd) with `-- fanlight` and [pack_crossings.gd](../../overnight/pack_crossings.gd) to rebuild both files. [The camera test](motion_views.gd) accepts `--standard --no-bench --river`. On Metal the 24-frame registered deviation fell from 7.203 to 5.787 levels across the daylight rail and 1.749 to 1.310 by the night markers. River reflections are moving in both tests.

## Cable silhouettes in motion

| Earlier in this build | With cable coverage | At the deck |
| --- | --- | --- |
| [![Suspension before](hangers-before.jpg)](hangers-before.jpg) | [![Suspension after](hangers.jpg)](hangers.jpg) | [![Hangers](rib.jpg)](rib.jpg) [Railing detail](rail-close.jpg) |

[The same conversion](bridge_panels.py) records the axis and length of each pair of suspenders in Arch.seats and Suspension.seats. At 32 mm per pixel [bridge_wire.gdshader](../../../scripts/bridge_wire.gdshader) takes over from the modeled strands. The 298 pairs follow their original mountings. Integrating the width of the two ropes over a pixel accounts for the viewing angle and the overlap as one passes behind the other.

The bridge graphics test pans across a uniform bright background in nine steps. At 229 mm per pixel, apparent suspension thickness varies between 35.79 and 35.86 mm on Metal and 37.20 and 37.91 mm on Compatibility. [Game views](span_views.gd) show both close and distant components. [The motion survey](motion_views.gd) with `--standard --stays --no-bench` checks the cables against traffic, buildings and water. Here are the 24-frame Metal results at 2560 × 1440. The improvement is local. Across the whole views the deviation changed by at most 0.01 levels.

| Cable crop | Temporal deviation in display levels | Pixels with deviation over 10 levels |
| --- | --- | --- |
| Arch | 3.020 → 2.538 | 6.51% → 4.56% |
| Suspension | 5.686 → 4.157 | 18.66% → 8.59% |
| Hangers | 5.854 → 4.479 | 17.58% → 9.80% |

## Lightning from the storm front

| View | Earlier in this build | Same instant, directional flash |
| --- | --- | --- |
| Bridge | [![Earlier night river](flash-river-before.jpg)](flash-river-before.jpg) | [![Lit river and steel](flash-river.jpg)](flash-river.jpg) |
| Crosswalk | [![Earlier street](flash-bean-before.jpg)](flash-bean-before.jpg) | [![Car and pavement](flash-bean.jpg)](flash-bean.jpg) |

[Between strikes](flash-intermission.jpg) · [Above the city](flash-high.jpg) · [Repeat the four views](storm_views.gd)

The existing 447 ms flash and delayed thunder now drive a separate street light from 73% of the way up the channel in the cloud dome. It has no extra shadow maps. It follows the bolt through the storm and switches off between flashes or when a weather override takes over. The sun, moon, grid power, thunder delay and frequency stay independent.

[The sky and its reflection](../../../scripts/storm.gdshaderinc) share the same channel. Wet pavement, windows, mirrors and the river broaden its image with roughness. Direct sky draws the four fine branches. Vehicle paint receives the broad sky and specular light only. Adding the fractal to its existing damage, clear coat, traffic and building calculations made the Metal compiler exit on the M5 Max. The isolated material checks and full scene both exercise this path.

The graphics test scans a mirror before, during and after a flash. The mean red peak across the channel rose from 0.040 to 0.801 on Metal and 0.016 to 0.414 on Compatibility. Inserting a solid building between the mirror and sky left the sampled reflection unchanged with the flash on or off. The weather and lighting suites check the position, timing, return to normal exposure and manual interruption.

## Wind, streaks and rain on the move

| View | Earlier in this build | Rain moving through the world |
| --- | --- | --- |
| At the crossing | [![Curtains](rain-turn-before.jpg)](rain-turn-before.jpg) | [![Individual drops](rain-turn.jpg)](rain-turn.jpg) |
| Crosswind | [![Wet daytime car](rain-crosswind-before.jpg)](rain-crosswind-before.jpg) | [![Wind-driven drops](rain-crosswind.jpg)](rain-crosswind.jpg) |

[Light drizzle](rain-fine.jpg) · [Looking straight down](rain-vertical.jpg) · [Render the four views](rain_views.gd)

[Rainfall](../../../scripts/rainfall.gd) submits four concentric volumes of 12, 24, 48 and 96 m across in four draws. A full storm uses up to 46,550 seeds before view and range clipping. Drizzle submits 31% of the seeds. Each drop has a stable position, width, exposure and terminal velocity. The travel integrals wrap at the common volume width, including at integer multiples for faster drops. A change of wind bends the trajectory. The short shutter trail follows relative camera velocity and collapses into a bead along the line of fall. The drops can pick up light from the real moving headlights, street lights, shop windows and the lightning channel.

[The GPU check](../../../tests/rain_render.gd) measures a camera roll against the same frame rotated back, both wind directions, a frozen photo, cycle wrap, a moving camera and the view down the fall line. At 1024 × 640, residual roll error relative to total blue-channel intensity was 0.010% on Metal and 0.016% on Compatibility. An 8-energy local test lamp increased the summed blue channel from 2,984 to 4,615 and from 972 to 1,351 respectively. Compatibility reserves highlight range before the transparency blend.

The [Metal High timing run](motion_views.gd) with `--standard --repeat` uses a moving camera, 120 settling frames and 300 measured frames at 2560 × 1440. Before the storm lighting and rain work the wet pass averaged 11.74 ms, p95 12.65 ms. With both changes it averaged 11.79 ms, p95 12.82 ms. Both had zero measured wet frames above 16.67 ms. These are individual development runs on the M5 Max. The weather, lighting, metro, street visibility and photo checks cover the rest of the integration.

## Platform roofs and sheltered doorways

| Buns Square | With shelter | Below City Hall |
| --- | --- | --- |
| [![Rain reaches the sign](platform-before.jpg)](platform-before.jpg) | [![Rain outside the boarding area](platform.jpg)](platform.jpg) | [![Street under the elevated station](below-platform.jpg)](below-platform.jpg) |

[Cover views](cover_views.gd) · [Sparse index](../../../scripts/shelters.gd)

The roof index covers 10 station roofs, their 10 platforms, 204 bridge slabs including the two curved crossings, 392 receiving bays, 774 canvas shades and 46 storefronts. A 204,288-byte texture stores the dimensions under the 1,064 affected city cells. Each drop tests only the roofs over its own lot and upwind margin. The last 2.5 m of lateral drift let rain blow beneath an open edge. This approximates shelter from these specific structures. It does not simulate wind turbulence around buildings or use the moving train as a roof.

[The rain render test](../../../tests/rain_render.gd) adds a roof over the left half of a view, places another floor beneath it and checks from both sides of the upper deck. In still air under the roof, summed light on the covered half fell from 525.95 to 0.02 on Metal and 166.72 to zero on Compatibility. The open half changed by less than 0.01 in each run. A crosswind restored part of the rain only when it blew in from the open side.

## Water rising against the curb

| View | Earlier in this build | Current |
| --- | --- | --- |
| Inlet | [![Dry slots in storm](grating-before.jpg)](grating-before.jpg) | [![Overflow](grating.jpg)](grating.jpg) |
| Road level | [![Static gutter](stormwater-before.jpg)](stormwater-before.jpg) | [![Stream](stormwater.jpg)](stormwater.jpg) |

[Drizzle](drizzle.jpg) · [Clearing](after-rain.jpg) · [Night](midnight-runoff.jpg) · [Views with falling drops hidden](drain_views.gd)

The water follows the actual 100 public works inlets, preserving their quest locations. The road feeds a shallow basin. Below the rim, water recedes slowly along the curb. Above 15 mm the rate increases as it spills into the openings. Each storm has a short lag between rainfall, peak flow and the clearing street. Timed events hold the depth and restore the previous current and animation phase on return. Road grip continues to use the existing weather film.

After [foundry.py](../../overnight/foundry.py), run [runoff.py](runoff.py) under Blender Python with SciPy and NumPy. It samples the high-resolution inlet in Foundry.blend, detects 18 openings covering 0.10656 m² and solves steady distributed flow with the iron slots as outlets. The residual between total inflow and discharge must be under 0.01%. Run [pack_fields.gd](pack_fields.gd) with `-- gutter` for the two 192 × 1920 layers. The first contains velocity, camber and distance to openings, the second capillary slopes, streaks and foam. The game advances the water level and moves tracers along this baked field. It does not solve fluid dynamics for every block each frame. Only six nearby strips can draw and they leave the draw list when dry.

[The GPU test](../../../tests/gutter_render.gd) reads a fixed 432 × 270 view over plain pavement. It counts pixels changing by more than 0.026 in blue relative to dry pavement. Drizzle, storm and 15 seconds of drainage produced 47,873, 68,509 and 35,530 on Metal and 46,943, 67,381 and 34,512 on Compatibility. A frozen frame and the dry return must match their respective controls.

## A moving wind sea around the island

| View | Earlier in this build | Short waves |
| --- | --- | --- |
| Beside the ferry | [![Calm](wind-ripples-before.jpg)](wind-ripples-before.jpg) | [![Changing reflections](wind-ripples.jpg)](wind-ripples.jpg) |
| Above a squall | [![Squall](wind-deep-before.jpg)](wind-deep-before.jpg) | [![Crest breakup](wind-deep.jpg)](wind-deep.jpg) |

[Sea views](sea_views.gd) · [Editable Blender ocean](../sources/Wind%20Sea.blend) · [Baker](short_sea.py)

A 9 × 9 m patch of Blender Ocean provides 128 time samples at 16 Hz. The bake removes the low frequencies already represented by the shared swell, inverts horizontal displacement to find the surface over each sample and measures the local loss of area on the crests. It blends the signed displacement over the two seconds of extra simulation before computing slope, height and compression. Use Blender Python with SciPy, then [pack_fields.gd](pack_fields.gd) with `-- wind_sea`. The slope change at the wrap measured 0.03492 versus 0.03458 on average. All seven mip levels round-tripped for each frame.

[The shader](../../../scripts/wind_sea.gdshaderinc) blends adjacent samples and adds smaller ripples on a different bearing at a second playback rate near the viewer. These waves vary reflections and whitecaps while the original swell still controls boat, swimmer and waterline height. The game needs no Blender process.

The harbor test holds the camera 6.74 m above the water and samples seven frames at 48 Hz spanning the end of the first eight-second cycle. Mean luminance changes were 0.0124–0.0137 on Metal and 0.0131–0.0142 on Compatibility. Freezing the tide clock gave zero change in both runs. Replacing only the wave array with neutral values changed mean luminance by 0.0374 and 0.0381 respectively.

## Accelerated test playback

The tide, impact and street guide tests can load and start several positional sounds within one physics tick. They now suspend playback and let the mixer receive and retire those streams before freeing the scene. All three passed together without resource warnings. A separate verbose tide run also showed no remaining audio resources. The game audio path is unchanged.

## Surf and backwash

| Waterline | Short waves alone | Advected foam |
| --- | --- | --- |
| Afternoon | [![Before](roller-before.jpg)](roller-before.jpg) | [![Spilling surf](roller.jpg)](roller.jpg) |
| Night | [![Before](roller-night-before.jpg)](roller-night-before.jpg) | [![Offshore at night](roller-night.jpg)](roller-night.jpg) |

[Swash](swash.py) solves transport and decay in a moving 28 × 8.41 m strip over three breaking waves. Wind eddies, a slower current in the roller and the return flow carry new bubbles into thinning foam behind the wave. After one warm-up period the maximum error on wrap was 1.33 × 10⁻⁸. Run with NumPy and SciPy, then [pack_fields.gd](pack_fields.gd) with `-- swash`. The 96-frame array is read on both renderers. Its placement follows the actual bent wave phase and closes around the island after 168 repeats.

At 19 m above the breakers the harbor test compares against empty foam channels. The bright span down each column varies from 57 to 109 pixels on Metal and 43 to 86 on Compatibility (10th–90th percentile). Frame changes stayed within 0.0134–0.0143 through the loop at 48 Hz and dropped to zero with a fixed tide time.

## Rain on swells

| Identical storm, near water crop | |
| --- | --- |
| [![Regular rings](sea-rings-before.jpg)](sea-rings-before.jpg) | [![Variable rain impacts](sea-rings.jpg)](sea-rings.jpg) |

[Shared capillary waves](../../../scripts/impact_rings.gdshaderinc) now take an explicit time, so the asphalt still uses the scene clock while the sea uses the swimmer's. The ocean samples the rain field twice with different scales, bearings and rates. Each new impact has its own position. The surface slope and the smaller wind waves distort the response.

The harbor test isolates the ripple pass in a storm. After half a second, 0 of 786 strong responses remained in the same pixel on Metal, 54 of 2,647 on Compatibility. Both images were unchanged with the clock stopped. The pavement, tire spray, lamp reflection, gutter and tread tests also ran on both paths.

## Beach shape and wave interference

| Wind | One incoming direction | Crossing waves |
| --- | --- | --- |
| Calm | [![Calm](wave-trains-before.jpg)](wave-trains-before.jpg) | [![Crossing swell](wave-trains.jpg)](wave-trains.jpg) |
| Storm | [![Storm](shallows-before.jpg)](shallows-before.jpg) | [![Crossing swell](shallows.jpg)](shallows.jpg) |

The [shared shoaling equation](../../../scripts/shoaling.gdshaderinc) combines the amplitude and phase of two wave trains before sharpening the crest. The normal follows the gradient of the distance from each bay, including the tangential component of the second swell. Both the normal ocean and the fine race mesh store this gradient. The updated foam span is 36–103 pixels on Metal and 26–81 on Compatibility.

[Height comparison](../../../tests/harbor_render.gd) samples 4,224 actual mesh positions in calm and rough conditions. Both renderers agreed with the swim calculation within 1 mm. A separate test found the old deep water shortcut cut through 164 of 3,840 shoreline bearings. The shortcut now starts beyond the outermost possible breaker. [Swim stroke](../../../tests/swim_stroke.gd) checks the full coast at five depths, with a maximum discrepancy of 0.279 mm.

## Passenger ferry and coastal launch

| View | Earlier in this build | Remodeled boats |
| --- | --- | --- |
| Ferry Gassy | [![Stern](boat-keel-before.jpg)](boat-keel-before.jpg) | [![Ferry](boat-keel.jpg)](boat-keel.jpg) |
| Sundeck | [![Old seating](boat-rails-before.jpg)](boat-rails-before.jpg) | [![Deck](boat-rails.jpg)](boat-rails.jpg) |
| Breaking Wind | [![Launch](boat-launch-before.jpg)](boat-launch-before.jpg) | [![Launch at sea](boat-launch.jpg)](boat-launch.jpg) |

[Blender shipyard](slipway.py) · [Ferry](../sources/IslandFerry.blend) · [Launch](../sources/CoastLaunch.blend) · [Matched views](fleet_views.gd)

Build `IslandFerry CoastLaunch` and pack through [the mesh importer](../import.gd). The seven ferries and eleven launches share two rigid meshes with 51,224 / 31,016 / 3,452 and 26,620 / 15,920 / 2,240 triangles. Each hull draws once per pass, including shafts, screws, guard rails, deck fittings, cabin hardware, fenders, animated flags and rotating radar. The fleet retains the original routes, registration lettering, paint assignments and navigation lights.

The [trim test](../../../tests/harbor_render.gd) compares the long wave supporting each end to the rigid hull attitude at 64 headings and 64 times. On Metal, mean absolute vertical error for the ferry fell from 36.7 to 15.2 cm and for the launch from 23.4 to 12.8 cm. Compatibility reached 15.0 and 12.6 cm respectively. The comparison excludes the fixed draft offset and retains each version’s running angle.

## Wheelhouse and lower saloon

| At night | Solid tinted panels | Glazed cabins |
| --- | --- | --- |
| Port | [![Port](warm-port-before.jpg)](warm-port-before.jpg) | [![Saloon](warm-port.jpg)](warm-port.jpg) |
| Bridge | [![Opaque](captain-before.jpg)](captain-before.jpg) | [![At the wheel](captain.jpg)](captain.jpg) |

[Launch operator](helm.jpg) · [Below the sundeck](saloon.jpg) · [Cabin source](wheelhouse.py)

Run [crew_forms.gd](crew_forms.gd) before the shipyard bake. It extracts two existing residents and the seated driving rig. Blender reduces the portraits and uniforms separately at each of three distances. The two crews have moving heads. The bridge and passenger windows are actual openings with one additional transparent draw per vessel sharing the same wave transform. Sills, ceiling lamps, chart plotters, seats and hand poles occlude the view through the opposite side. Remaining closed bulkheads have privacy glazing.

With the cabins fitted, the ferries draw 60,649 / 36,715 / 4,829 solid triangles plus 452 glass triangles. The launches draw 31,408 / 18,182 / 2,951 plus 56. The harbor test moves the camera to each helm, then hides the glass alone. Day and night luminance changed by 0.026–0.066 across the two renderers. Repeating the pose with time stopped gave zero change.

## Hull reflections

| View | Box approximation | Sampled ships |
| --- | --- | --- |
| Ferry | [![Ferry before](mirror-hull-before.jpg)](mirror-hull-before.jpg) | [![Ferry bow](mirror-hull.jpg)](mirror-hull.jpg) |
| Launch | [![Launch before](mirror-launch-before.jpg)](mirror-launch-before.jpg) | [![Launch bow](mirror-launch.jpg)](mirror-launch.jpg) |

After the shipyard bake run [reflected_hulls.py](reflected_hulls.py) with Blender Python, then [pack_traffic.gd](pack_traffic.gd) with `-- --hulls`. The original vehicle path, without arguments, still reproduced its 96 slices byte for byte. A new 60-slice field contains distance, paint weight, neutral trim and lamp or glazing coverage. Sampling intervals are 8 cm for the launch and 12 cm for the ferry. Incoming rays transform into the same pitched and rolled frame as the deck. Both paint and window lighting remain live when the hull leaves the frame.

On both renderers, upward probes into the launch reflection narrowed from 96 pixels amidships to 76, 54, 28, 14 and 0 beyond the stem. The ferry measured 96, 74, 52, 26, 12 and 0. The original night test separately verifies a warm return in the water when the ferry passes.

## Waves behind turning vessels

| View | Straight trailing bands | Pressure and wash |
| --- | --- | --- |
| Launch turning | [![Tangent](launch-turn-before.jpg)](launch-turn-before.jpg) | [![Curved](launch-turn.jpg)](launch-turn.jpg) |
| Two screws | [![Ferry](propellers-before.jpg)](propellers-before.jpg) | [![Wake](propellers.jpg)](propellers.jpg) |

[Wake views](wake_views.gd) sample each route at one-second intervals for the sharpest turns. [Pressure solver](pressure_wake.py) takes the waterline of each evaluated Blender hull and calculates the linear gravity-wave response of the translating pressure patch at 10.4 and 6.85 m/s. A second pass carries bubbles from the breaking crests and the two screw positions into the return flow. Run with NumPy and SciPy, then pack with [pack_fields.gd](pack_fields.gd) and `-- ship_wake`. The wake changes surface normals, light and foam without changing the height used for collision.

The renderer samples nine positions and tangents along 80 m of the actual route. The overhead test looks down 40 m behind each vessel and compares the centroid of the visible wake with the earlier ship position. The tangent control missed by 55–81 pixels. The curved wake was within 5.9 pixels on Metal and 2.5 on Compatibility. [Harbor](../../../tests/harbor.gd) also checks history across the route seam on both full circuits.

## Spray in the air

| Waterline | Windblown spray |
| --- | --- |
| [![Launch](spray-bow-before.jpg)](spray-bow-before.jpg) | [![Across the cutwater](spray-bow.jpg)](spray-bow.jpg) |

[Drop shader](../../../scripts/bow_spray.gdshader) estimates the water height and slope at launch on each side of the hull, then integrates gravity, velocity and wind. Individual streaks and soft mist share one batch of 1,900 quads. Its contribution fades by 82 m and the draw retires at 88 m. The harbor test compares both bows with and without spray, changes only the crosswind, then checks a repeated frame with the clock held. Metal measured a 0.0045 and 0.0100 change in mean luminance with the wind. Both paths gave zero for a repeat.

## Swimming with the pod

| [Crossing](swim_views.gd) | Earlier wake | With surface history |
| --- | --- | --- |
| Turn from above | [![Straight wake](loft193-before.jpg)](loft193-before.jpg) | [![Trails](loft193.jpg)](loft193.jpg) |
| Re-entry | [![Previous](swim190-before.jpg)](swim190-before.jpg) | [![Bubbles](swim190.jpg)](swim190.jpg) |

The mission keeps 2.42 seconds of disturbances on a 32 m square of ocean. One 512² canvas pass accumulates height, bubbles and boost tint for all four travellers, including entry points from animated wrists, vents and beaks. Surface slopes, short waves and submerged bubbles break up this sheet in the ocean shader. Samples stay at their original locations when a swimmer changes direction. The patch expires on the ladder and frees its viewport on departure.

At 30, 60 and 144 Hz the largest position difference from the reference path was 0.069 mm. The two renderers each counted 1,653 bubble pixels and 278 carrying dye. Shifting the patch with a fixed observer changed mean image luminance by less than 0.00000003. The expired image matched the clean control. The campaign test also covers pause, resume, splash types and exit.

## Dolphin jumps

[![Launch](breach-before.jpg)](breach-before.jpg) [![After steering](breach.jpg)](breach.jpg)

Previously the swimmer's instantaneous position and the height of the wave below the animal were added to every airborne frame. In the same turn at 193 m, each member of the pod now steers and banks while submerged, commits to a direction 325 ms before takeoff and aims the jump between two predicted surface heights. The flukes, splash direction and pose use the animal's own velocity. Swimming controls, mission dialogue and encounter times are unchanged.

The [stroke test](../../../tests/swim_stroke.gd) exercises the three bodies at 30, 60 and 144 Hz with a sudden acceleration and reversal. In 1,128 airborne samples, the largest departure from 9.81 m/s² was below 0.000001 m/s². The largest difference between measured and commanded horizontal velocity was 0.015 m/s in world coordinates.

## The pod through the waves

| Moment | Opaque water | Through the surface |
| --- | --- | --- |
| Below the swimmer's right shoulder | [![Before](swim160-before.jpg)](swim160-before.jpg) | [![Refraction](swim160.jpg)](swim160.jpg) |
| In flight | [![Before](cross193-before.jpg)](cross193-before.jpg) | [![Reflection](cross193.jpg)](cross193.jpg) |

Run [dolphin_glass.py](dolphin_glass.py) after [Bottlenose](../bottlenose.py), then [pack_traffic.gd](pack_traffic.gd) with `-- --pod`. The export reads the Blender skin and samples nearest surface distance and countershading every 25 mm. Its long axis occupies the texture row. A 64-slice depth gave an exact round trip through the compatibility driver, which had repeated a slice in a 56-slice test.

When the pod is present the sea traces both the reflected ray and the ray bent into the water. Light attenuates by channel. Each animal has its own scale, attitude, three control points from the animated spine and flukes, and a soft cast shadow in the water. This approximates fin motion and fine skin detail at the resolution of the field. The harbor test hides the skin itself, moves the flukes below and above the water, and measures their effect on the waves. The empty image returns after the pod leaves on both renderers.

## Gas in three dimensions

[Pulse.blend](../sources/Pulse.blend) has three offset nozzles and a 4.4 m gas domain. [entrainment.py](entrainment.py) drives the source for 5–9 frames at 25 fps. To reproduce, run the standalone Blender 4.5 LTS binary from the project root with `-b --factory-startup --python-exit-code 1 --python docs/graphics/3.8.39/entrainment.py`. The bake uses a 144³ Mantaflow grid for 70 frames and removes the temporary cache on normal exit. The Python-only Blender package failed to initialize its fluid module on the test machine. The standalone build worked. Blender is only needed to make new assets.

Run [pulse_volume.py](pulse_volume.py) and [eddies.py](eddies.py) with NumPy and SciPy. Run [pack_traffic.gd](pack_traffic.gd) once each with `-- --pulse` and `-- --eddies`. These store 32 ages in a single 256×256×128 texture and a smaller seamless field of turbulent velocities. A six-direction calculation of extinction inside the smoke supplies the local scattering direction. The GPU interpolates ages and integrates density from the camera to the first opaque surface. Street lamps, headlights, daylight and the position of the viewer affect the result. Gusts and vehicle slipstreams change the shape in world space. The underlying game rules for movement, detection and cost are unchanged.

[Plume views](plume_views.gd) exercises the same city, car and two releases from three angles. In [the graphics test](../../../tests/plume_render.gd) a black wall through the middle of the gas left 75% of green-channel intensity. Moving it in front of the cloud reduced that to zero. Returning the camera to its original position reproduced the original frame. Both renderers pick up blue light from an actual nearby lamp, allow the camera to enter the cloud, and clear the last trace on expiry.

To measure draw cost use `--time --paired` on the preview driver. The test alternates a hidden and visible release along the same arc, reverses order six times, discards six frames after each switch and samples 192 frames per state at 2560×1440. The earlier effect used seven quads per cloud. The volume uses one draw and rejects empty corners, clips to scene depth and reduces the number of samples in dissipating or weak releases. The same isolated project used the previous gas script for the comparison.

| Warm Metal run on M5 Max | Previous median increment | Volume, two runs |
| --- | ---: | ---: |
| Two sprint bursts | 0.09 ms | 0.28 / 0.14 ms |
| Five rapid releases | 1.10 ms | 1.41 / 1.22 ms |
| Close beside the player | 0.41 ms | 1.51 / 1.35 ms |

The single-release differences were negative in all three runs, within the variability of a warming scene. The repeated-release p95 ranged from 17.68 to 18.33 ms for the volume and from 16.17 to 17.22 ms in the matching hidden controls. This is a stress case and can exceed the 16.67 ms budget.

| Camera | Seven layers | Bounded volume |
| --- | --- | --- |
| Street | [![Day](pulse-day-before.jpg)](pulse-day-before.jpg) | [![Day](pulse-day.jpg)](pulse-day.jpg) |
| Following the player | [![Rear](pulse-aft-before.jpg)](pulse-aft-before.jpg) | [![Rear](pulse-aft.jpg)](pulse-aft.jpg) |
| After dark | [![Night](pulse-night-before.jpg)](pulse-night-before.jpg) | [![Night](pulse-night.jpg)](pulse-night.jpg) |

## Double exposure

| [Photo mode](duo_views.gd) | Camera-facing layers | Volumes fixed to the marks |
| --- | --- | --- |
| Orbit | [![Old orbit](studio-turn-before.jpg)](studio-turn-before.jpg) | [![New orbit](studio-turn.jpg)](studio-turn.jpg) |
| Portrait lamps | [![Old light](studio-night-before.jpg)](studio-night-before.jpg) | [![New light](studio-night.jpg)](studio-night.jpg) |

Each actor has three stationary parcels at different stages of the Blender simulation. The portrait lights also illuminate the smoke. The photo test checks that a live orbit leaves all six transforms and ages fixed, that the accusation poses select the correct side, and that the gas toggle leaves the player's cooldown untouched.

## Eyes on the photographer

| Fixed gaze | Follow the lens |
| --- | --- |
| ![Before](eyeline-before.jpg) | ![After](eyeline.jpg) |

The same [orbit](duo_views.gd) at −0.65 radians now directs both faces towards the actual camera. Each actor takes up to 7.7° of yaw and 5.3° of pitch through the posed neck, with the remaining angle and close-range convergence applied at the eyes. Head turns relax as the camera passes behind. All offsets derive from the original mark, so a round trip or stationary camera leaves the subjects still. The two accusation poses retain their sideways glances.

## Air behind a passing car

[![Translation](draft-before.jpg)](draft-before.jpg) [![Circulation](draft.jpg)](draft.jpg)

[Drive a car through the plume](draft_views.gd) at 9.5 m/s. The six pairs of recorded positions, velocities and remaining lifetimes matched exactly. At each visible vehicle the game samples differences in flow at six points. Air moving down the centre and paired vortices behind the pillars deform the density field. That deformation decays independently after the car moves on. The opposite sides of a test car differed in mean green-channel response by 0.0171 on Metal and 0.0074 on Compatibility. After settling the difference from the original image was zero on each renderer.

## Three palm crowns

[![Before on the rail avenue](sabal-before.jpg)](sabal-before.jpg) [![Pleated fans](sabal.jpg)](sabal.jpg)
[![Before outside Taco Hut](phoenix-before.jpg)](phoenix-before.jpg) [![Date palm](phoenix.jpg)](phoenix.jpg)

[Render both streets](grove_views.gd) using the planting coordinates. [Sabal](../sources/Sabal.blend) carries 29 pleated fans and a collar of split leaf bases. [Phoenix](../sources/Phoenix.blend) carries 31 pinnate fronds, dates and clipped diamond-shaped bases. Run [grove.py](grove.py) in the Blender Python environment and then [pack_grove.gd](pack_grove.gd) in Godot. The two silhouettes step down from 33,562 and 43,398 triangles to 280 and 296. Each species repeats its shared detail level through the switch to the distant draw. A grove uses a single species and the corresponding low-detail shadow, preserving the number of batches. Planting by address keeps the random sequence, existing collision positions and 4.70 m crown joints intact. The outer shore favours the original coconut palms.

Both rendering methods produced all 14 views. `street_visibility` checks downtown and island planting and matching shadow meshes. `detail` checks material bands, wind data, bounds and level counts. The island, street, lighting and weather suites also passed.

## Six sidewalk plantings

[![Original rosettes](agave-before.jpg)](agave-before.jpg) [![Century plants](agave.jpg)](agave.jpg)
[![Original gold](strelitzia-before.jpg)](strelitzia-before.jpg) [![Bird of paradise](strelitzia.jpg)](strelitzia.jpg)
[![Original rose](hibiscus-before.jpg)](hibiscus-before.jpg) [![Hibiscus](hibiscus.jpg)](hibiscus.jpg)

[Same planters, same seed](border_views.gd). The three original rosettes alternate with [three new borders](../sources/Borders.blend). Variegated agaves have waxy ridges and dry points. Strelitzia has paddle blades and bright orange sepals above a curved bract. The hibiscus has overlapping petals and projecting stamens. Low grass surrounds a 38 cm planting radius for the flared tree trunks. The same world-space breeze that moves the palms bends the stems above their roots. Run [borders.py](borders.py) then [pack_borders.gd](pack_borders.gd). Each planting still takes a single draw with four levels of detail. `island` checks all six types alongside the original 288 labelled plants.

## Pedestrian wardrobes

[![Earlier 25–29](outfits25-before.jpg)](outfits25-before.jpg) [![New 25–29](outfits25.jpg)](outfits25.jpg)
[![Earlier 49–53](outfits49-before.jpg)](outfits49-before.jpg) [![New 49–53](outfits49.jpg)](outfits49.jpg)

[Two groups one face cycle apart](street_outfits.gd) isolate this change on the same 3.8.39 street. The 50 background walkers downtown and 36 in the reusable island pool wear 53 head and garment combinations. All six everyday patterns fit both body families. Each gets a reproducible selection of cloth, legwear, ink and one of 23 dyes. Uniforms, wedding guests and named actors retain their roles. The distant shader uses the actual hat flag and the average contribution of grey hairs. The pool test saw 17 hats, none on long or afro styles, and 28 distant hair colours with a visible silver contribution.

[Reconstruct the fitted mesh cache](outfit_cost.gd) three times headless on Apple M5 Max. Picking all six cuts independently for each size took a median 1.264 seconds for 72 meshes. Sharing a rack of three patterns per size took 1.056 seconds for 60 meshes and saved 291,239 vertices while increasing the number of head and garment combinations from 51 to 53. The earlier four-colour downtown scheme needed 50 meshes. This timing covers mesh preparation alone. Pool recycling, continuity, wardrobe, street and panic tests passed.

## Things to carry

[![Earlier pedestrian](held-coffee-before.jpg)](held-coffee-before.jpg) [![Coffee break](held-coffee.jpg)](held-coffee.jpg)
[![Earlier walk](groceries-before.jpg)](groceries-before.jpg) [![Grocery run](groceries.jpg)](groceries.jpg)

[![Drink](sip.jpg)](sip.jpg) [![Messages](texting.jpg)](texting.jpg) [![Cloth bag](tote.jpg)](tote.jpg)

[Bake three items](errands.py) and import `SidewalkCoffee TextMessage Groceries` with [import.gd](../import.gd). Editable [cup](../sources/SidewalkCoffee.blend), [phone](../sources/TextMessage.blend) and [bag](../sources/Groceries.blend). [Six people in three poses](carry_views.gd) on Metal and Compatibility. The upper arm, forearm, palm and fingers solve to the handle or case. An idle customer raises a cup to the fitted lip point. A phone invites a glance when the owner is free. The canvas bag swings as a damped pendulum. Reactions, the beach and fighting clear the hand. Releasing a rig back to the pool clears its motion.

The recycle suite checks 2,304 poses across 24 carriers. The largest resting gap between the drinking slot and lip target was 0.009 mm. This checks attachment points, excluding expression displacement in the face shader. Eight phone fits had zero hand vertices through the display and 41–59 within 3 mm of the case. Maximum overlap at a grip was under 1.8 mm. The bag reached 0.188 radians of swing. All three items reuse a single material and one mesh per type.

## Elbows and wrists in close shots

| Before the arm refit | Same raised phone, fitted rig |
| --- | --- |
| ![The elbow spike and overlapping forearm](elbow-before.jpg) | ![Reweighted elbow and continuous arm](elbow-after.jpg) |

The same Blender arm surface now runs from the shoulder to the hand. The previous extra skin sleeve crossed the underlying forearm. A short transition joins its actual open boundary to the 40-point hand at all three levels of detail. The inner elbow follows the arm exclusively, including when it drops below the collarbone mask. The phone shot above uses `carry_views.gd`, resident 39, stage 1, Metal. Both views include the new hand props.

After `docs/performers/bake.py`, pass `-- --residents` to `docs/performers/compile.gd` to rebuild just these two meshes. Run `performers`, `wardrobe` and `recycle` for both rig weights, all joins and finger clearance. For a mesh survey run `arm_survey.gd` in a fresh disposable profile with the `.build-tools/performers` directory, then `arm_overlap.py` with Blender Python. The survey counts right-arm triangles touching a non-neighbour once per pose, including covered skin and natural contact. It covers 25 residents in bind and twelve samples each of idle, walk and run. Incidences fell from 122,458 to 1,206. Beyond the 602 mm station they fell from 105,827 to zero. The remaining intersections occur inside the deep elbow folds on two raised arms, residents 20 and 30.

## Sidewalk tables

| Fartisan Coffee before fitting | With the outdoor table |
| --- | --- |
| ![Empty window bay](bistro-before.jpg) | ![Two bentwood chairs and a cast pedestal](bistro.jpg) |

Thirteen restaurants across five brands have a fixed table for two in the left window bay. The benches and their reading prompts stay on the other side. Restaurants with a news rack or an advertising pole in the walking lane keep their old layout. `bistro.py PavementBistro` builds [the editable chairs and table](../sources/PavementBistro.blend), including the brass ferrules, curved back rails and napkin tray. Import `PavementBistro` through `docs/graphics/import.gd` for the three mesh levels. `lunch_views.gd` records the street and window views. The `island` suite checks sidewalk height, camera clearance, the walking lane and the door path at each address.

## Coffee and conversation

| Furniture only | During lunch |
| --- | --- |
| ![Fartisan Coffee setting](breakfast-before.jpg) | ![Two customers talking over coffee in the window bay](breakfast.jpg) |

Five pairs of skinned residents share 13 sites with disjoint 70 m ranges for each pair. The far pose stays seated. Limbs, cups, mouth poses and eye contact animate near the camera. A solo guest can have company at lunch, and some addresses still serve a late shift. Rain and a power failure suspend new seating. A party in shot finishes the current visit until the camera turns away. These are silent background conversations. They don't take street pedestrians away from missions.

The four train poses remain unchanged. The new dining clips accommodate each chair height and each diner's build, with the knees forward and the feet drawn back from the cast pedestal. Run `seat_fit.gd` with a disposable profile and an empty `.build-tools/graphics/models` work directory, then `seat_contact.py` in Blender Python. Columns report overlaps with the table, lower legs of the furniture, seat and back. Over 8 phases on all 10 diners the only contacts are at the seats. This measures the skinned clothes and bodies. Portraits and hand props are separate. `counters` exercises every location, paired gaze and drinking, weather changes in frame, shift changes and stopping the rigs when empty. `lunch_views.gd` shows all five brands.

## Served at the table

| Before lunch arrives | Lunch at Slider Palace |
| --- | --- |
| ![Before the order arrives](window-orders-before.jpg) | ![Sliders and a coffee](window-orders.jpg) |

| Fartisan Coffee | Slider Palace | Pizza Butt | Taco Hut | The Dutch Oven |
| --- | --- | --- | --- | --- |
| ![Croissant with berries](DanishPlate.jpg) | ![Two patties and sesame on brioche](DoubleSlider.jpg) | ![Pepperoni and olives](CornerSlice.jpg) | ![Fried corn taco with salsa](StreetTaco.jpg) | ![Hot chili with sour cream](ChiliBowl.jpg) |

Run `kitchen.py` in Blender Python, then import `DanishPlate DoubleSlider StreetTaco CornerSlice ChiliBowl` with the common importer. The three detail levels bake short-range occlusion into the food and the subdivided dish, including the wells below the food. The table shader places contact shadows under served dishes and the caddy. The `counters` test checks menu assignment per address, plate height and edge clearance, dish LODs and cleaning up the contact shading after service. `lunch_views.gd` takes all five close-ups in the game.

## Live counter staff

| Unstaffed preview | Working counter |
| --- | --- |
| ![View through the laundry window](laundromat-before.jpg) | ![The clerk on duty](laundromat.jpg) |

Street windows and shop interiors share the same cast and laundry drums. The visible employee walks between the ends of the counter and the register, with a slower pace between meal rushes. When the door opens, that employee continues in the walkable room and returns to the register. After the player walks away all the offscreen animations stop. The laundry drums run during open hours in the window and on demand inside, provided the power is on.

Use `shift_views.gd` to photograph the real windows. `walk_in` advances past both stations, cuts and restores power, checks the late shift, streams out the employee and tests continuity across the door. `thresholds` checks the shopkeeper pool throughout moving camera shots, including skipped entrances and exits.

## Kitchen uniforms

| Before | Fartisan Coffee | Taco Hut |
| --- | --- | --- |
| ![Counter staff in street clothes](linen-before.jpg) | ![Fitted linen with brass eyelets](linen.jpg) | ![Taco Hut uniform](taco-uniform.jpg) |

Twelve food counter staff get separate bibs, straps, brass eyelets, waist tapes and double pockets, fitted over the simulated street shirts. The woven border and shop colours follow the garment as the staff walk and reach. Five non-food employees retain their own outfits. Kitchen staff have extra elbow clearance in the idle and walking poses.

To rebuild, run `resident_patterns.gd -- --dressed`, then `line_cook.py` in Blender Python and `line_cook.gd` in Godot. The editable file is [Line Cooks.blend](../sources/Line%20Cooks.blend). Run `apron_survey.gd` on an isolated profile, then `apron_contact.py` with Blender Python on the same workspace. No apron intersections with the shirt or sleeves were found in 288 sampled skinned poses (12 idle and 12 walking per cook, before shader surface detail). `walk_in` also verifies the fit, bone bindings and cloth coordinates of every uniform and its assignment in every store. Use `shift_views.gd` for the window photographs.

## Greeting motion

The shoulder, elbow and wrist blend the two captured greetings as unit rotations. This keeps their scale stable even when a greeting starts on a paused frame and the player turns to different speakers. The `locals` test repeats 180 standing and passing poses and checks that all three rotation determinants remain within 0.0000021 of one. Both forms of the wave also run through the `performers` reach tests.

## City deliveries

| Unloaded | In service |
| --- | --- |
| ![Plain pickup](freezer-before.jpg) | ![Insulated Slider Palace body](freezer.jpg) |
| ![Unloaded van](pizzavan-before.jpg) | ![Pizza Butt catering order](pizzavan.jpg) |

![GC Post parcels in the pickup](parcels.jpg)

Six of the eight working pickups and vans run their existing routes with Slider Palace cold stores, GC Post parcels or Pizza Butt catering crates. The other two have clear rear windows. The player's car, private vehicles and mission pickups retain their original fittings. The new racks clamp onto the tonneau ribs and follow suspension compression, impacts and repairs. Open loads share the vehicle's rain, road dust and cleaning history. Enclosed cargo stays dry.

Run `deliveries.py` in Blender Python and import `ColdChain RushParcels StoreRun`. Each load uses one surface with three levels of detail. The `fleet` test checks body and deck clearance, deliveries by route, suspension transforms, deposit registration, damage and repair. `freight_views.gd` photographs the same moving vehicles staged on the same crossing in each build.

## Water main repairs

| Before | Day shift |
| --- | --- |
| ![Open pavement](watermain-before.jpg) | ![Street crew repairing a water main](watermain.jpg) |
| ![Handle and throttle](breaker.jpg) | ![Battery beacon at night](roadworks.jpg) |

Four curb sites leave the inner walk open. The reflective barricade, cones, wheeled power unit, aggregate and cut are a single draw per site. The amber battery lamps follow game time. Operators work staggered day shifts and stay off wet pavement. A shift change waits until the crew is out of shot. Only active sites add the operator's camera bounds, hand tool and posing work.

Run `roadworks.py` with Blender Python, then import `WaterMain PavementBreaker`. The compiled six-second operator clip transfers the load into the trunk, holds the feet, and solves both wrists at the handles. `street_objects` tests the bypass with a 42 cm player radius, camera and solid boundaries, shift transitions, and 968 paired hand/ankle samples across the four actors. Peak wrist target error was under 0.02 mm and ankle drift under 0.001 mm. The test also checks skinned finger and palm clearance in three poses per operator. The nearest points were 15.6–17.7 mm from the axes of the 17.5 mm rubber grips. Use `paving_views.gd` for daytime, hand and night views.

## Checkpoint reloads

A skeleton can publish its last contact pose after the previous street's viewport has detached. The shoe shadow now checks both the rig and viewport lifetime. The `tootorial` test forces that final callback on the way back to a saved story checkpoint and checks the real scene reload, including the enabled wallet.

## First Alert Weather on North Pier

| Before | Field unit |
| --- | --- |
| ![Former stage](unit-before.jpg) | ![Hardwood planks and pier rails](unit.jpg) |
| ![Former live shot](mast-before.jpg) | ![Field mic and wind sleeve](mast.jpg) |

The bolted hardwood platform, fenders, ring buoy and railings share a 27,392 triangle near mesh. The field microphone hinges at the foot. Wind bends the ripstop sleeve and accelerates the cup rotor, which coasts back down as the gust passes. The yellow mark and broadcast timing remain in world space and mission time.

Build `weather_unit.py` and import `WeatherPier FieldMic SeaBreeze Anemometer`. Use `forecast_views.gd` for the broadcast frames and the `forecast` suite for equipment, pause, timing, retries, payouts and replay.

## North Pier ferry offices

| Before | Walk-up and seaward elevations |
| --- | --- |
| ![Ferry](tickets-before.jpg) | ![Ticket windows](tickets.jpg) |
| ![Shore](seaward-before.jpg) | ![North Pier from the water](seaward.jpg) |
| ![Ticket windows after dark](ticket-night-before.jpg) | ![Counter lights and neon](ticket-night.jpg) |

Two routes share a painted clapboard terminal with intercoms, document trays, side shutters, portholes, downpipes and vents. The new casing leaves the active window system in charge of the doorway. The two boarding points keep their original approaches and 6.2 × 3 m solid footprints. Verge planting now excludes both pads without consuming different random draws along the shore. The work lights follow the blackout circuit.

Build `tickets.py` and import `PierOffice` for 14,937 / 7,471 / 1,320 triangles in one surface. `ticket_views.gd` installs the real swinging entrances. Run `pier` for both gate identities, clearance, batch inputs, route colours and the mission itself.

## Citywide door test

The `open_city` test walked through all 2,160 addresses on the new build. The 42 furnished storefronts need two checks at the door. Their transparent pane and frame must inherit the opening leaf's mesh and hinge and the entrance must recover its original finish on departure. The deli keeps its dedicated shopfront. The test still checks the original door geometry for every address and the original finish for every other entrance.

## Fairground purchase regression

The player can regain up to a 16% reserve after resting for two seconds. On the midway route that lifted gas from 15% to 16% before the third order. The `midway` suite now checks the reserve after waiting, then the precise $2 debit and 32-point refill across two button presses at each of the six stalls. Both `midway` and `sprint` pass without changing recovery or purchase rules.

## The North Pier strand

| Before | After |
| --- | --- |
| ![Beach pole](shade-before.jpg) | ![Seamed canvas](shade.jpg) |
| ![Underside](stretchers-before.jpg) | ![Stretchers and runner](stretchers.jpg) |
| ![Mat](terry-before.jpg) | ![Bound towel with fringe](terry.jpg) |

Build `strand.py` and import `Parasol BeachTowel`. Tension holds each panel at the bent cane. A gust moves the scallops, with the same constraint on both rows of piping. The cloth and the telescopic frame stay in one moving batch. The towels stay behind when the canopy rolls down the beach. Both meshes have three levels of detail, down to 508 / 60 triangles. Open fabric panels have consistent outward normals so neighbouring strips light together.

Use `strand_views.gd` for both renderers. The `island` and `street_objects` suites include all 138 beach placements, matched collision extents, fringe clearance and a 23 m/s collision followed by an offscreen reset.

## Coastal rain covers in renderer tests

The graphics fixture now builds the actual shelter index alongside each bridge. The GPU readback checks both curved railings and all twelve rain slabs per crossing. `bridge_render` passed on Metal and Compatibility.

## Estate mirror and wiper inspection

The `windscreen` test now distinguishes the three body panels cut at the door from the two mirror components bolted to it. With rain active, it verifies the opposite mirror stays put, both moving pieces return, the blade stays on the cowl and the split windscreen tracks the linkage through the opening.

## Live from the pier

| First pier pass | Edited broadcast |
| --- | --- |
| ![News intro](news-crew-before.jpg) | ![Behind the crew](news-crew.jpg) |
| ![Master shot](news-return-before.jpg) | ![The gust](news-return.jpg) |
| ![Glance](news-glance.jpg) | ![Back to the lens](news-tag.jpg) |

The camera slides with the walk up the pier. Cut behind the crew and then to the wind meter, return to the player and lock the view before the timed voice cue. During the reaction the character turns at the hips, follows the sleeve with their eyes and neck, and turns back with a slight grin. The portrait focus follows the actual face. Both optional edits can be skipped using Space, Enter or A. The omitted time still counts toward the finish time. Neither input fires a gust.

Build `field_camera.py` and import `NewsCamera`. The three-level tripod, focus rings, tally light and waveform monitor are a single 13,722 / 6,028 / 1,164 triangle mesh. Run `forecast_views.gd` for the day sequence or pass `--cast=evening` for the other lead after dark. The `forecast` test covers both skips, muted retries, cue framing, eyelines, pause, lens restoration, payouts and record time. `locals` and `portraits` check street faces after sharing the look target code.

## Room-scale gas

| Before | Dense centre and six trailing volumes |
| --- | --- |
| ![Sofa with sprites](eviction-cloud-before.jpg) | ![Gas curving around the sofa](eviction-cloud.jpg) |
| ![Hall](hall-cloud-before.jpg) | ![Hall from above](hall-cloud.jpg) |

The exterminator and clock missions now use the Blender smoke cache. The game clips each growing volume at the same partitions and high furniture used for line of sight. Each pixel stops at the first opaque surface. Only the original gameplay radius decides who is hit and who hears the blast. The house renders at most seven local volumes in the private mission layer. Their age follows the mission, so it freezes on pause.

Run `heist_floor`, `burglary` and `pest_control` for room confinement, open doors, timing, restarts and both jobs. `extermination_views.gd` reproduces the blast series and the queen's escape using an isolated checkpoint.

## Evacuation routes

| Shortest path | Shared door opening |
| --- | --- |
| ![Tight queue](escape-lanes-before.jpg) | ![Multiple escape paths](escape-lanes.jpg) |

A fleeing pest now has a lateral preference, yields to traffic and checks both legs of a bend before changing its route. The gate stays clear all the way to the sidewalk. The body pitches down as the front legs cross a tread and recovers on level pavement. A single extra instanced draw covers the contact shadows, including under the queen's crown.

In `pest_control` the all-at-once drill clears 63 workers at 30, 60 and 120 Hz. For one room at a time, count workers within 26.3 cm of an earlier worker outside a 1.56 m radius from the bait, every 60 Hz frame. The share of close samples fell from 45.0% to 8.6% in the laundry, 53.5% to 5.4% in the kitchen and 38.0% to 6.1% in the lounge. The slowest individual room now clears in 6.74 seconds. The route test checks the outer gate and steps too.

## Through the front door

Pest in Peace now changes cameras only after the third successful hit on the queen. The lens follows her actual route and height down the steps, then cuts to the sidewalk on her own side of the gate. Hold Space or A to keep watching from the floor plan. The result returns to the player, with no extra wait for the last insect, reward or checkpoint. The door and lights are removed when returning to the plan or leaving the job.

Build BreezyPorch with [porch.py](porch.py) and [import.gd](../import.gd). The address, porch lights, shaded ceiling and open door close off the exposed section of the cutaway house for the low shot. The three meshes contain 15,431, 6,189 and 1,764 triangles. [extermination_views.gd](extermination_views.gd) visits both cuts at 30 Hz. [pest_control.gd](../../../tests/pest_control.gd) also checks pause, the manual view, framing, visibility and payout.

* Threshold [before](eviction-before.jpg) and [after](eviction.jpg)
* Steps [before](treads-before.jpg) and [after](treads.jpg)

The porch mesh is allocated when the house is furnished. The gear check can query the range upgrade on an empty mission without allocating a detached render instance. Run `gear,pest_control` to cover both paths.

## A crown for the close-up

[Before](regalia-before.jpg) and [after](regalia.jpg) at the same frame on the landing. The spun brass profile is hollow, with rolled edges, individual prongs, pearls and inset tourmalines and garnets. Flat gemstone facets and curved brass reflect two broad highlights in the porch camera. Only the queen uses those highlights. The 63 workers keep their existing geometry.

Run `insect(lod, True)` in [pests.py](../pests.py) at levels 0, 1 and 2 and import Queen. This produces 1,940 / 6,298 / 11,038 triangles in one mesh. [pest_control.gd](../../../tests/pest_control.gd) checks the metal and stone codes and single draw surface. Reproduce with [extermination_views.gd](extermination_views.gd) at run-39.

## Till Death Do Us Fart

[pastry.py](pastry.py) builds FondantBase, FondantMiddle, FondantTop and FirstDance. Each tier fits the old 32 cm pitch. The removable top carries a glazed miniature of Jules and Dev. Separate piped petals, leaf tips, draped icing, pearls and satin selvages use baked contact shading. Four meshes replace the individual primitive decorations on the wedding car.

[pastry_views.gd](pastry_views.gd) uses the wedding checkpoint intersection and real debris integration. [street.gd](../../../tests/street.gd) covers lean, recovery, the attached figures and retry cleanup.

| Scene | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| Wedding car | [before](wedding-car-before.jpg) | [after](wedding-car.jpg) |
| Icing | [before](frosting-before.jpg) | [after](frosting.jpg) |
| Figures | [before](newlyweds-before.jpg) | [after](newlyweds.jpg) |
| Loose top at 0.3 s | [before](loose-tier-before.jpg) | [after](loose-tier.jpg) |

## Dead Air · the premiere

The dialogue now selects its own live city shots. A muted mix plays the same gestures, lip shapes, lens moves and reveals. The two inserts last 11 and 12 beats. Previously their cameras wrapped every eight beats. The new camera uses the elapsed fraction of each line and resets interpolation on the cut. Both publish and encore cue the mix before choosing the first speaker. This prevents a stale clock from playing the final line ahead of Len.

| Cue | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| Barry upstairs at the Dutch Oven | [before](ringside-before.jpg) | [after](ringside.jpg) |
| Jules and Dev | [before](couple-before.jpg) | [waltz](couple.jpg) and [lift](lift-off.jpg) |
| Flo over Junction | [before](broadcast-before.jpg) | [after](broadcast.jpg) |
| Dot at the restaurant | [before](amplifier-before.jpg) | [speakers](amplifier.jpg) or [extractors](windfall.jpg) |
| The free release | [before](front-page-before.jpg) | [after](front-page.jpg) |

The rooftop uses the club rig and gloves. The second set reuses the four Blender meshes on the wedding car. On the aerial, only the displayed train, doors and airship move. The service timetable keeps its place. The shot restores those transforms on a cut, skip or exit. The published mix, listener score, ending thresholds, controls and payout are unchanged.

[finale_views.gd](finale_views.gd) runs the studio and catches the Prime Time edition, then stages the other two exchanges using an isolated save. [finale.gd](../../../tests/finale.gd) runs both contracts, tests all 92 quarter-beat camera samples, checks framing and transport restoration and exercises pause, skip, encore and the return to free roam.

## Critical Ass · restoring power

The first breaker can run Silent But Deli without starting the laundry or lighting every other counter. Furniture, register lettering, counter lights and exterior light on the masonry follow their own block. The third breaker sweeps through the same 23 m grid as the glass and lamps. Sunlight and reflections remain independent. The cooling stacks still stay off through the outage.

| Breaker | 3.8.38 | 3.8.39 |
| --- | --- | --- |
| Silent But Deli | [before](circuit-deli-before.jpg) | [after](circuit-deli.jpg) |
| Puff Street | [before](circuit-street-before.jpg) | [after](circuit-street.jpg) |
| Downtown waiting for power | [before](circuit-off-before.jpg) | [after](circuit-off.jpg) |
| Downtown lit | [before](circuit-on-before.jpg) | [after](circuit-on.jpg) |

Use [mains_views.gd](mains_views.gd) to capture the three cuts. [lighting.gd](../../../tests/lighting.gd), [walk_in.gd](../../../tests/walk_in.gd) and [critical_ass.gd](../../../tests/critical_ass.gd) cover the switch order, street previews, partial repair and restoration.

## Desktop regression checks

The settings test reads the imported crossing texture through Godot and compares the reduced pixels with the Performance card. That exercises the same source the desktop game can open in the pack. The coastal traffic test now releases its dummy audio mixer through the shared shutdown helper. A fixed quarter-second delay could leave an audio resource active when several test processes were running. Repeat with `./Test-GasCity.ps1 -Suite rush,coast_lanes` in PowerShell.
