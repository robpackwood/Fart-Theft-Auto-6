# Fart Theft Auto 6: Gas City
## Blender production plan

[Heartbreaker and city materials · 3.8.25 results and matched views](Blender-Night.md)

[After Hours 3.8.33](graphics/3.8.33/README.md) covers the eight latest graphics changes. See the [seated characters](graphics/3.8.32/commuters.md), [street vendor handoffs](graphics/3.8.33/service.md) and [wet roads](graphics/3.8.32/returns.md) before planning changes to those systems.

The wider list below started with the 3.8.25 character and materials pass. The examples are earlier reference shots. A restaurant handoff through a car window is a separate task from the sidewalk service in build 56.

### Reference settings

Keep the game name, current cast, existing saves, controls and Mac launcher. Target 2560 × 1440 on Metal at High + RT. Leave automatic resolution available during play.

[First session](#first-work-session) · [Delivery order](#delivery) · [Performance checks](#performance-criteria-for-each-review)

### Next round

Use the new [Pizza Butt storefront](graphics/views/pizzaRoad0.jpg), [night approach](graphics/views/pizzaNight.jpg) and [counter](graphics/views/pizzaBooths.jpg) as fixed locations for the next character review. Keep the city and cars on the opening screen. The back-to-back artwork is a modeling reference in the source tree. Use current in-game shots for comparisons, with Slider Palace, Taco Hut and Pizza Butt signage.

| Pass | What to build in Blender | What to check in motion |
| --- | --- | --- |
| 1. Eyes and expressions | Compare [The Finger](graphics/views/fingerDayFront.jpg) and [Heartbreaker](graphics/views/heartsDayFront.jpg) against their new player cards. Fit the lids to the eyeballs and shape a blink, cheek lift and restrained smile. Keep his dark blue irises and her aviators. | At the counter, glance from the menu to the cashier, speak, then turn away. Watch for eye drift, oversized teeth, lens intersections and frozen cheeks. |
| 2. Hairlines and skin | Sculpt his swept part and temple transitions. Break up her dark hairline with finer strands. Bake scalp shadow and ear detail and balance face, neck and forearm color in the same light. | Match a front view, a three-quarter view and a side view under sun, warm indoor light and rain. Inspect the moving silhouette for flicker. |
| 3. Shirts and seated poses | Give the sleeve and hem real thickness. Add corrective shapes for reaching, stepping into a car and sitting behind the wheel. Match the jeans waistband to the legs. | Compare the [shirt hem](graphics/views/fingerDayHem.jpg) and [driver view](graphics/views/heartsDayCab.jpg) against the same action in both outfits. Check the belt line for gaps and the shoulder for pinching. |
| 4. Restaurant and road | Reuse the [two-tier roof](graphics/sources/Pizza%20Butt.blend) and build a pass-through, a hinged pizza carton and a tray. Carry the handoff into one sedan, then fit it to the other chains. | Drive up during rain, refill, park and order inside. Watch the hand, glass, roof seams and reflections during the change from driving to walking. |

Save the paired clips, frame times and editable models for each pass. Review the first two passes before extending the rig changes to pedestrians.

**Start with a playable block.** Pull up to the [Port Puff Slider Palace](graphics/index.html#portPuffRoad) in the rain, order at the curb, step through the door and head back out in a different car. This short route puts glass, pavement, people, food, car interiors and lighting within reach of the camera. Make it look right through a moving windshield and on foot. Use those same parts in the rest of the city.

| Current game | What to improve first |
| --- | --- |
| [![Port Puff branch](graphics/views/portPuffRoad.jpg)](graphics/index.html#portPuffRoad) | **A corner with its own identity.** The three roadside Slider Palaces share a design. Keep their blue signs and rooftop sliders, then distinguish the blocks through landscaping, wear, lighting and street furniture. |
| [![Street in the rain](graphics/views/avenuerainwalk.jpg)](graphics/index.html#avenuerainwalk) | **The road at eye level.** Tie pavement repairs, tire spray, reflections, footprints, curb joints, and storm drains to the same surface. |
| [![Cabin view](graphics/views/heartsDayCab.jpg)](graphics/index.html#heartsDayCab) | **A driver inside a working car.** Start with the wheel, hands, instruments, seat contact, glass and mirrors. Check the passenger and rear-seat views as well. |

The images above are reference captures from the current game. Use the [comparison gallery](graphics/index.html#storm) for new matched views. The completed seven-phase plan and its results stay in [Graphics-Plan.md](Graphics-Plan.md).

**Browse the work**

[First block](#block) · [Districts](#districts) · [Vehicles](#vehicles) · [People](#people) · [Missions](#missions) · [Interiors](#interiors) · [Trains and bridges](#trains) · [Waterfront](#waterfront) · [Player actions](#actions) · [Blender workflow](#workflow)

<a id="block"></a>

### 1 · Build the first block

| Order | Blender work | In-game acceptance |
| --- | --- | --- |
| 1.1 | **Restaurant frontage.** Start from [Diners.blend](graphics/sources/Diners.blend). Give the canopy a real underside, return panels, vents and shallow fasteners. Fit metal sign returns, a service hatch, tracked sliding windows and a counter sill. | Read the sign from a moving car. A customer can see the counter through glass, enter on foot and refill at the original curb. |
| 1.2 | **Shop depth.** Match the eight existing baked shop displays to real near-camera stock. Add trays, condiment pumps, grease filters, warming lamps, menu hardware, till drawers and a pass-through to the kitchen. | Approach from both directions. The same shelves sit behind the glass before and after the door opens. No duplicated counter or second reflection. |
| 1.3 | **Food and hands.** Sculpt a squashed bun, folded wrapper, paper fry carton, sauce packet, drink lid and carrier. Use baked pores, creases and a little grease sheen. Put grip and counter contact points on every pickup. | Review the trade, refill and delivery from both shoulders. Keep prints legible, fingers outside the cup, bag on the counter and the pickup ring clear. |
| 1.4 | **Street surface.** Model curb cuts, expansion joints, utility patches, channel drains, manhole lips, patched trenches and painted lane beads. Bake most relief. Scatter oil near parked cars, gum by queues and grit at gutter edges. | Cross in broad sun, then drive in rain. Contact shadows and spray follow the tires. The paint holds its width at speed. The road stays flat for collision. |
| 1.5 | **Street activity.** Add folding menu boards, delivery dollies, stackable crates, newspaper bundles, bike racks, accessible ramps and a sheltered queue. Author a few enter, wait, carry, handoff and leave motions. | Keep crossing sightlines, accessible entrances, pedestrian escape paths and player parking clear. Watch what happens when a car hits a bin. |
| 1.6 | **Lighting and weather.** Model actual bulb recesses, a lit canopy edge, under-counter illumination, dirty glass masks, gutter streams, downspout splashes and wet shoe marks. Drive them from existing time, rain and power state. | Compare day, sunset, rain, blackout and restoration. No light floating beneath an unpowered lamp or perpetual wetness under an awning. |

**First delivery** — One signed playable build, the original Blender collections and bake recipes, a curb-to-counter clip, a wet drive and a timing comparison. If this block gets slower, isolate glass, extra lights, crowd animation and shadows individually before multiplying it across town.

<a id="districts"></a>

### 2 · Give the districts different silhouettes

Start from the existing window reveals, roof edges, balconies, planters and solar racks. Use shared trim textures and swappable street-level pieces. Preserve the shape of the skyline at every distance.

| Place | New pieces and finish | Travel test |
| --- | --- | --- |
| [Port Puff](graphics/index.html#portPuffRoad) | Corrugated sheds, loading shutters, guarded pipes, bollards, pallet stacks, faded loading numbers, salt streaks, dock floodlights and tied-down awnings. | Drive from the port approach past the branch. Keep the service lane, curb pin and large slider visible. |
| [Windward Heights](graphics/index.html#windwardRoad) | Retaining walls, stepped paths, planted terraces, windbreak screens, painted railings, shaded bus stops and stone drainage channels. | Check the uphill skyline, downhill braking view, sidewalk grade and curb pickup. |
| [Belcher Bay](graphics/index.html#belcherRoad) | Sun-faded canvas, deck boards, public showers, bike stands, ice freezers, rope fencing, surf racks and low palms. | Sight the restaurant from the coastal road. Keep the beach crossing and return route open. |
| [Gust Avenue](graphics/index.html#cornerlot) | Vary brick bonds, recessed doors, fire escapes, painted signs, curved corner glass, rooftop water tanks, service entries and rooftop access cabins. | Ride the train above the roofs and walk below the same block. Bay spacing and roof outlines must agree. |
| Residential streets | Deep porch steps, mail slots, screens, driveway cuts, garden tools, garage mechanisms, downspouts, privacy hedges, children's bicycles, curtains and dim domestic interiors. | Revisit all 220 houses by batch check. Inspect twelve varied homes at dusk. Blocked doors and repeated yard layouts are defects. |
| Towers and offices | Lobby vestibules, lift indicators, stone cores, mullion shadows, blinds, mechanical floors, illuminated desks, service decks and maintenance cradles. | Compare the street, lift lobby, highest-floor window and reverse flight of the same tower. Keep all 542 tower routes usable. |
| Back alleys and utilities | Baled cardboard, meter banks, fire stairs, service doors, tagged junction boxes, chain links, dumpsters, steam grates, rooftop ducts and cable sags. | Look down the alley at night. Replace subpixel mesh wires with filtered materials before they shimmer. |
| Industrial river edge | Brick infill, crane tracks, freight sheds, dock offices, tanks, safety cages, industrial catwalks and working warning lamps. | Frame both shores under the bridge. Watch which pieces become silhouettes and which can become baked detail. |

Roll out the restaurant kit across the **18 Slider Palaces, 14 Taco Huts and three Pizza Butt locations**. Keep the purple-and-gold Hut identity. Preserve all 115 single-location businesses, 25 carts, 2,160 entrances and mission keys. Use deterministic, address-based variation so a saved street keeps its identity.

<a id="vehicles"></a>

### 3 · Rebuild the close views of every vehicle family

Use one ordinary sedan, a sports car and the wagon as prototypes. After the comparison, transfer the fittings across all 11 player vehicle types, then the matching civilian and patrol variants. Build on the current Blender fittings and damage states. Use the [existing fleet views](graphics/index.html#body02) and the same turn, bump, boarding and collision tests for each.

1. **Exterior shells.** Refine panel gaps, sill seams, seals, grille depth, inner wheel wells, bumpers, fuel flaps, roof seams and body-coloured mirror housings. Give door edges thickness where the hinges expose them.
2. **Glass and optics.** Separate the reflector, lens and bulb in the brake lights. Add defroster lines, a dark windshield edge, laminated edges, water paths, and wiper blades with a clean swept arc. Filter fine lines in motion.
3. **Cabins.** Sculpt seat bolsters, buckles, head restraints, stitching, column stalks, pedal pivots, vents, turn indicators and readable gauge needles. Use the actual speed, braking and gear state. Check both leads through the windows and at the wheel.
4. **Mechanical movement.** Use wheel centres, brake calipers, steering racks, suspension travel and chassis roll as rig anchors. Test full lock in both directions, hard braking, reverse, a curb crossing and an airborne landing.
5. **Damage and recovery.** Author progressive dent shapes, bendable panels, a hinged mirror, cracked lens, shed hubcap, hanging bumper, puncture sag and separated smoke sources. Use existing impact severity and repair state. Restore every mesh and sound on repair or reuse.
6. **First responders.** Fit cages, radios, seat equipment, push bars and light-bar optics to the three pursuit vehicles. Tint local reflections on nearby shop windows and wet roads. Check that the pulse reads clearly without washing out the screen.
7. **Working vehicles.** Build shared boxes, straps, harnesses, beacon housings and load pivots for delivery, service and event cars. Give the wedding cake its own inertia, frosting deformation and tier release tied to actual game events.
8. **Tank and ferry.** Replace angular tracks with animated belt sections, suspended rollers, bolts, exhaust and a braced brass bell. Model dock ramps, deck fittings and mooring hardware. Test the tank shadow and landing against the actual hull and suspension.

<a id="people"></a>

### 4 · Cast, crowds and physical comedy

| Area | Work to schedule | Proof at gameplay distance |
| --- | --- | --- |
| Faces | Fit tear lines, eyelid margins, wet lip edges, iris depth, eyelashes, variable brow hairs and softer hairline transitions. Match face, neck, ears and arms under the same light. | Match the existing title cast in front, profile and three-quarter views. Keep dark blue irises, the restrained smile and Heartbreaker's gold aviators. Verify the eyelids through the lenses. |
| Expressions and hair | Build blink, squint, laugh, speech and reaction shapes. Separate roots, mass and flyaways. Use a few weighted locks with damped secondary motion near the face. | Turn into wind, step out of a car, talk, sprint, stop. No detached strands, visible scalp gaps, face clipping or flashing fine hair. |
| Garments | Add collar depth, turned hems, sleeve seams, consistent denim waistbands, shoe soles and compressed folds at the seated hip. Use corrective shapes for shoulder raise, knee bend, steering and sitting. | Read the shirt graphics while moving. Check hem contact through a full stride, turn and seat entry. No floating cloth or exposed waist gap. |
| Movement | Author matched starts, stops, pivots, sidesteps, stagger, recoil, jump landings, handoffs, counter service, ladder grips and door pulls. Retarget motion onto the existing rigs and preserve gameplay timing. | Compare feet on ramps, hands on props and weight transfer in a slow replay and at normal speed. Keep the measured ladder contact test. |
| Pedestrians | Build modular workwear, uniforms, commuter bags, aprons, jackets, hats and glasses. Vary age, proportions, gait and posture with stable identifiers. | A returning shopkeeper remains recognizable. Compare a train platform, queue and fleeing crowd. Keep distant motions cheap and stagger the cycles. |
| Comedy reactions | Direct a beat of anticipation, then a glance, nose pinch, sidestep, dropped drink or delayed double take. Give the closest witnesses individual reactions. | Try the same gag on a diner, a commuter and an officer. Their reactions should read with sound off and never freeze the player. |

<a id="missions"></a>

### 5 · Put the detail where the joke happens

Start from the [17 editable models](graphics/sources/). For each scene, pick the object the player watches, give it a convincing physical response and let the audience see the result. Keep the existing trigger, score and reset logic in Godot. Test a failed attempt, a restart and a successful run.

| Scene | Blender assets and movement | What the player should notice |
| --- | --- | --- |
| Silent But Deli | Reuse [Hoagie](graphics/sources/Hoagie.blend) and [Gherkins](graphics/sources/Gherkins.blend). Add a curved sneeze guard, tiled returns, a slicer, a spring scale, waxed paper, pickle brine and a jar with loose coins. | The scale settles under the sandwich. The coins rattle as the jar leaves the counter. Watch from the customer's side of the glass. |
| Pest in Peace | Model skirting boards, appliance gaps, curled wallpaper, laundry, a loose vent grille and shadows under the [roach legs](graphics/sources/Roach.blend). Animate a lifting rug edge and disturbed dust. | The blast rolls through a furnished room. Bugs scatter in a readable wave. Keep the overhead view, hiding spots and route clear. |
| Breaking Wind & Entering | Build clock hands, weights, chain, pendulum, small doors and a sprung cuckoo. Fit the case to the player's grip and give the pendulum a travel limit. | The swinging weight gives away each abrupt stop. The bird emerges on the audio cue. Check door clearance while turning. |
| Till Death Do Us Fart | Model piped icing, dowels, a tiny couple, a silk bouquet, a wired microphone and compressed car suspension. Give each cake tier its own pivot. | Watch the layers lean before one slides off. On restart the topper, icing, car and suspension all return to their starting state. |
| Gas Dash | Give the seven golden seats real hinges, molded undersides and scuffed rims. Build padded barriers, starting hardware and a commentary booth. | The seat wobbles after a pass. Check the opening, timing strips and penalty feedback from the running camera. |
| Riverfront fair | Sculpt gondola benches, latches, a drive wheel, striped canvas, plush prizes and paper food trays. Prepare a few squash shapes and pooled food splats. | A thrown snack has a recognizable silhouette and a matching stain. Ride the wheel and look down on the same stalls. |
| Best Supporting Gas | Fit the [fuel jug](graphics/sources/Fuel.blend) to a breakaway storefront with practical light housings, a camera dolly, foam masonry, a clapperboard and hinged debris. | The gas, ignition and blast start at their actual contact points. Keep the stunt marks readable and cap the debris lifetime. |
| Critical Ass | Build cast turbine housings, cable trays, meters, a bolted porcelain base and a sprung seat. Link fans, warning lamps, needles and skyline lighting to power state. | During shutdown, inspect the stacks from shore, the plant and above. Green exhaust must stay off through reload and return only when the last circuit comes online. |
| Fart Club and the comedy club | Add a canvas mat with corner tension, padded posts, a working bell, a creased curtain, a marked stage and a mic stand with a weighted base. | Feet meet the floor. Ropes and the bell respond to existing impacts. Reactions remain visible from the back row. |

<a id="interiors"></a>

### 6 · Make occupied rooms feel different

Build one fully furnished example of each of the **24 room types** before distributing parts across the 10,511 upper floors. Start with the restaurant, apartment, office and garage. Give each a daytime and after-hours appearance. Load detailed contents only for visible rooms and the next transition.

- **At the threshold** — Align storefront glass, door frames, mats, handles and light direction with the room inside. Test from inside looking back toward the sidewalk. Keep doors clear in both directions.
- **At home** — Combine fitted kitchens, window blinds, cushion dents, mismatched chairs, laundry, half-finished breakfast and recognizable personal collections. Let one household keep the same belongings across visits.
- **On the job** — Build a reusable stainless worktop, extractor, pots, steamer, espresso head, coffee grinder, washing machine drum and folding table. Steam and spinning should follow the actual shift. Leave enough contrast to read the order.
- **Upstairs** — Match lift panels, handrails, door tracks, floor numbers, lobby lighting, carpet wear, office partitions and ceiling fixtures. Look out from the first, middle and highest served floors. Verify the street orientation.
- **In the garage** — Fit workshop lifts, drain pans, worn tool drawers, replacement bumpers and compressed air lines. Preview the same wheel, paint, sticker and damage state outside the garage.
- **In hand** — Fit a phone shell, key ring, takeaway bag, coffee cup, service bell and other recurring pickups to both rigs. Check left and right grips, seated use, stowing and interrupted animations. Preserve inventory and input behavior.

<a id="trains"></a>

### 7 · Follow a train from platform to skyline

1. **Stations.** Extend the [existing concourse work](overnight/concourse.py) with tactile paving, shelter joints, route boards, platform numbers, benches and lit stair treads. Use one visual landmark per station. Test boarding and exit at all ten stops in both directions.
2. **Windward and Crosstown.** Add instrument lights, blade holders, rain-clearing arcs and seals to the existing wiper rigs. Detail the bogies, couplers, brake hardware, bellows, grab straps and door pockets. Animate suspension and slight rider sway through turns. Compare one platform departure from inside, outside and directly overhead.
3. **Track.** Build a switch, drainage scupper, expansion plate, cable trough and service walkway. Bake repeated fasteners into filtered textures. Gradually reduce rail and sleeper contrast with distance. Use the [moving rail review](overnight/rail_review.gd) to catch glints that still photos hide.
4. **Bridges.** Across the 17 crossings add individual bearing seats, cables, deck seams, navigation lights, lower inspection platforms and streaks below drain outlets. Use shared parts for each span family. Verify the underside from water level and the outline from the passing train.
5. **Long views.** Carry the larger lift rooms, water tanks, cranes and rooftop signs into simplified distant meshes. Compare an approaching and receding flight with a slow reversal at each detail change. A roof vanishing for one frame fails the review.

<a id="waterfront"></a>

### 8 · Make the shore respond to weather and movement

| Place | Build in Blender | Run in Godot |
| --- | --- | --- |
| Fourteen landings | Sculpt checked boards, rubber fenders, cleats, rope coils, waterline stains, fish boxes and barnacle strips. Give the rope anchors and piles named attachment points. | Match hull pitch, line tension, fender contact and reflections. Walk the deck, pass in a boat and climb the [ladder](graphics/sources/Ladder.blend). |
| Open water | Extend [Bottlenose](graphics/sources/Bottlenose.blend) with a flexing tail base, flipper corrections, wet skin variation and mouth detail. Prepare wake and foam shapes for entries and exits. | Tie spray, bubbles, shadow and ripples to the actual water crossing. Review a side-by-side swim and a dolphin passing directly overhead. |
| Beach and dunes | Build eroded sand edges, shell fragments, tide wrack, salt grass, weathered stair rails, stacked loungers and flags. Make sheltered and exposed plant shapes. | Blend dry and wet sand at the tide line. Fade footsteps, limit drifting debris and keep the return path usable. |
| Parks and plaza | Refine mallard wing folds, webbed foot contacts and duckling down. Add root flares, raised tree grates, bark scars, small flowering shrubs, bent fronds and litter near benches. | Stagger walking and preening. Vary wind with shelter. Freeze foliage and wildlife cleanly in photo mode, then resume without a jump. |
| Storm and recovery | Author gutter outlets, awning edges, puddle masks, tire tread stamps, damp fabric and rain streaks on glass. | Rain hits the canopy, runs into the gutter and splashes by the curb. Puddles shrink after the rain. Check sheltered interiors, tunnels and the view through moving wipers. |

<a id="actions"></a>

### 9 · Connect scenery to what the player does

- **Open for business.** Dress one restaurant at breakfast, lunch and closing with the same models. Move trays, flip the specials board, change the queue and dim the kitchen after service. No cosmetic change may disable an available mission.
- **Follow one delivery.** Reuse the same bag, branding, receipt and wrinkles on the pass, in the courier's hand and in the car. Have a loose drink tilt under braking. Use a lid and a moving liquid surface near the camera.
- **Leave a trace.** Give puddles, food, broken glass, flattened cartons and bent signs short-lived local effects with a fixed pool per block. Use the real wheel or impact position. Repeated crashes, leaving the district and loading a save must clear temporary debris.
- **Make materials audible.** Pair steps, tires, impacts and doors with dry concrete, metal grids, soaked timber, tile and carpet. Reduce street sound through a closed car window. Let the deli bell and the clock be heard over the room tone without masking dialogue.
- **Keep comedy readable.** Build a handful of small environmental jokes, such as the “fresh air” vent pointing at a queue or a deli napkin dispenser rattling during an awkward silence. Test the sightline from the ordinary gameplay camera. Let one joke play at a time.

<a id="workflow"></a>

### 10 · Keep the work reusable and affordable

| Decision | Production rule | Measure before scaling up |
| --- | --- | --- |
| Model once | Extend the [diner](overnight/dinerkit.py), [window](overnight/casements.py) and [vehicle](overnight/coach.py) generators. Keep source, bake mesh, near mesh, distant mesh, simple collision and named attachment points together. Save dimensions, origin, rig and export settings. | Rebuild a doorway, wheel and animated prop from clean sources. Compare bounds, scale, pivots, normals and interaction positions. |
| Put detail where it shows | Model silhouettes, seams that cast useful shadows and moving pieces. Bake shallow stitching, fasteners and grooves into normals, ambient occlusion and roughness. Start with shared 1K maps for small props and 2K sets for large surfaces. Reserve 4K for an improvement visible in a matched gameplay crop. | Follow the [surface workflow](surfaces/README.md). Check mipmaps, linear data maps, texture memory, seams, reflected highlights and a dry-to-wet transition. |
| Limit repeated work | Instance shared street pieces by block and material. Split very large batches at occlusion boundaries. Use simple distant window displays, fewer moving bones, cheaper shadow casters and screened-out interior detail. | Compare draw calls, visible triangles, shadow triangles, loading time and peak memory against the same route. Count transparent layers in the rain. |
| Keep motion stable | Switch detail by projected size with separate approach and retreat thresholds. Preserve silhouettes and contact points. Fade fine lines before they become smaller than a pixel. Warm common materials before first use. | Drive, reverse and turn the camera rapidly at the transition. Review the transition frame by frame and the normal-speed result. |
| Keep changes reversible | Group switches by feature during development. Store each source, license, author, generation command and exported resource in an asset list. Include runtime exports in the build. Keep Blender files outside it. | Disable each new group to isolate a slowdown. Check for broken imports, missing licenses, unused files, duplicate textures and accidental inclusion of source models. |

<a id="delivery"></a>

### 11 · Delivery order and checkpoints

Each row is a proposed playable review. Finish and measure one row before extending the expensive parts to more locations.

| Order | Playable result | First comparison and risk to watch |
| --- | --- | --- |
| A · Highest priority | **Port Puff in daylight and rain** with one sedan, both leads, one cashier and a curb-to-counter exchange | Compare fixed street, windshield, doorway and handoff views. Check glass, lighting and first-entry stalls. |
| B · Everyday driving | **Three contrasting cars**, then the remaining eight types, patrol versions, damage and repair | Drive through the same rain at night, enter both sides, collide and repair. Check cabin cost, reflections and attachment drift. |
| C · Streets and interiors | **Three distinctive outer branches**, then all three chains, homes, offices and shop variants | Compare the three approaches side by side. Check repeated patterns, door transitions and indoor memory. |
| D · People and jokes | **Both leads and nearby crowds** in the deli, house, wedding, fair and remaining staged scenes | Inspect one close-up, one full-body view and one crowded replay per scene. Check contact, expression timing and mission resets. |
| E · Cross-city travel | **Train ride, bridge drive, boat landing and dolphin swim** through changing weather | Match street, rail, air and water views. Check distant detail, skyline stability and the plant before and after shutdown. |
| F · Release review | **Signed Mac build**, editable source catalog, matched gallery, short comparison clips and measurements | Check saves, controls, all routes, mission completion, cold launch and a long uninterrupted drive. Keep the prior signed build available for comparison. |

#### Performance criteria for each review

The [3.8.23 measurements](graphics/3.8.23-routes.txt) are a reference run. Day, sunset and rainy street averages were **85.83, 77.90 and 78.49 fps**. Speeds for the slowest 1% of frames were **41.81, 39.61 and 37.89 fps**. A good average can still conceal a hitch when a block loads.

1. On the same Mac, alternate three baseline and three candidate runs with identical settings, VSync, camera and background workload. Log whether the Windows VM is active. Use [route.sh](graphics/route.sh) and [timing.py](graphics/timing.py) for the six street and rail segments. Measure first visits separately from warm repeats.
2. **Proposed thresholds** — Aim for 60 fps sustained at 2560 × 1440 on High + RT. Keep the median slowest full second at or above 60 fps on the established routes. Investigate a drop over 5% in mean speed or 1% lows on any segment, or a new recurring stall over 50 ms. Repeat noisy comparisons. Reduce the expensive feature before rolling out further.
3. Run [pack.sh](graphics/pack.sh) for matched continuity, rail, dolphin and restaurant views. Add fixed shots for Port Puff, seat entry and the wedding. Compare the same weather, camera lens, route time and animation frame. Save a moving comparison for anything that shimmers, clips or disappears.
4. Run focused game checks after each change. Use `frontages`, `thresholds`, `roadside`, `lifts` and `restaurant_render` for buildings, `motor_render`, `boarding`, `impacts` and `wrecks` for the fleet, and `portrait_render`, `wardrobe`, `footwork` and `performers` for people. Include the affected mission checks and the complete release suite before signing.
5. Keep the current trailer during production. Before any future trailer capture, give advance notice so the Windows VM can be paused. Film only after the playable build passes review.

#### First work session

- [ ] Capture both leads at the Pizza Butt counter and in the sedan. Match the Port Puff street cameras and collect baseline timings.
- [ ] Test the blink, gaze and smile shapes, then compare the hairlines and skin across the three lighting setups.
- [ ] Build the canopy, service hatch, curb drain and counter as one reusable collection.
- [ ] Add the tray handoff and one wet sedan approach. Test both leads.
- [ ] Measure the cost of glass, lights and animated people separately. Keep the visible improvements that pass.
- [ ] Compare the block in motion and decide which pieces to carry to Windward Heights and Belcher Bay.
