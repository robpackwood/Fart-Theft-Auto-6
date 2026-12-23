# Fart Theft Auto 6: Gas City
## Graphics improvement plan

**Seven phases completed in 3.8.23.** The [next Blender plan](Blender-Plan.md) starts with the Port Puff restaurant, then expands to vehicles, districts, interiors, mission scenes and cross-city travel.

**Goal** — Make a moving trip through Gas City hold up as well as a still from the title screen. Start with the distractions visible in motion, then spend detail where the camera and the player get close. Keep the game name, the cast, the jokes and the current Mac launch path.

**Target** — 60 fps on the M5 Max at 2560 × 1440, High + RT on Metal. Keep the existing automatic resolution option. The trailer is the last deliverable.

**Current status** — [Play 3.8.23](../dist/Gas%20City%20-%20Metal%20HD%208.2.app) or browse the [75-view gallery](graphics/index.html). The signed game passed its route, mission and visual checks. The gallery covers the cast, fleet, stations, mission props, dolphins and [three new roadside Slider Palaces](graphics/index.html#portPuffRoad). The [measurements and production notes](graphics/Progress.md) include the remaining frame-time dips. The [two-minute trailer](../dist/Gas%20City%20-%20The%20Final%20Cut.mp4) and [iPhone copy](../dist/Gas%20City%20-%20The%20Final%20Cut%20-%20iPhone.mp4) were rebuilt from that version and passed [playback checks on Mac](graphics/3.8.23-action.txt).

| Order | Playable checkpoint | How to judge it |
| --- | --- | --- |
| 1 | Fly over the city, follow a train and switch the plant off | Rooflines stay in place, rails stay steady, green plumes obey power state |
| 2 | Drive the same route in daylight, sunset and night rain | Record frame times and remove the biggest repeatable stalls |
| 3 | Swim with the dolphins and play the three can missions | Convincing motion, materials and contact at gameplay distance |
| 4 | Walk Gust Avenue, visit Silent But Deli and drive to the water | Buildings, vehicles and props share the same light and scale |
| 5 | Play both leads on foot, in cars and in close-ups | Faces match the title cast, clothes fit and movement feels grounded |
| 6 | Run the complete route on the packaged Mac build | Pass visual, performance and mission checks before filming |
| 7 | Rebuild **The Final Cut** | Fresh two-minute master and an iPhone copy from the approved build |

### 1 · Stop visible jumps first

The same moment in the flight, captured in the game. Watch the mint rooftop near the middle, the gold rooftop to its left and the row behind the station.

| 3.8.18 | 3.8.19 |
| --- | --- |
| [![View with missing rooftop rooms](graphics/overpass-old.png)](graphics/overpass-old.png) | [![View with the rooftop rooms in place](graphics/overpass-new.png)](graphics/overpass-new.png) |

| Normal power | Outage during Critical Ass |
| --- | --- |
| [![Both towers venting](graphics/running.png)](graphics/running.png) | [![Both towers clear](graphics/shutdown.png)](graphics/shutdown.png) |

- **Buildings.** Reproduce the opening flight in the current engine. Inspect the mint and yellow rooftops near 1.5 and 2.7 seconds in the existing edit. Keep the outlines of roof rooms, parapets, bays and balconies at distance. Reduce tiny trim, plants and fasteners first. Check the reverse flight and a fast bridge approach for the same failure.
- **Elevated railway.** Test a moving side view, an approach along the track and a crossing from underneath. Compare adjacent source frames with the master and phone encode. Check coincident surfaces, repeating sleeper patterns, highlights, grilles and window reflections separately. Filter details as they shrink below one pixel. Retain close detail at the station.
- **Nuclear plant.** Stop the green tower plumes immediately when the plant goes down. Keep them off during the swim, climb, checkpoint restore and retries. Bring them back when the grid returns or normal free roam resumes. Check that the player's own gas effects still work.

Review moving frames at normal speed, then step through suspected jumps. Keep matched camera positions and weather for comparisons. The [repeatable camera test](overnight/continuity.gd) covers the flight, track and two plant states. A stable still alone cannot pass this checkpoint.

### 2 · Recover headroom for rain and busy streets

**First 3.8.19 check** — The [packaged Mac app](graphics/3.8.19-render-report.txt) averaged 67.0 fps by day, 62.1 at sunset and 66.2 in night rain along Gust Avenue. The 1% lows were 53.9, 53.4 and 56.5 fps. This single check rendered at 2560 × 1440 with 3024 × 1701 output. The earlier paired runs used 2560 × 1440 output. Repeat at matched settings before drawing a performance conclusion.

[Last paired Mac measurements](overnight/RESULTS.md) for 3.8.18, with VSync on

| Scene | Mean fps | Mean 1% low fps |
| --- | ---: | ---: |
| Daylight | 63.7 | 40.0 |
| Sunset | 65.8 | 33.5 |
| Night rain | 44.0 | 27.0 |

At 44 fps, frames take roughly 22.7 ms. The 60 fps target leaves 16.7 ms, so rain needs about 6 ms back. The earlier runs varied widely. Establish a fresh baseline before attributing cost to any one effect.

1. Warm up the packaged game, then repeat the same drive and rail pass three times per weather preset. Keep resolution, traffic, VSync and camera speed fixed. Record median fps, 1% lows and the worst sustained stretch.
2. Profile CPU and GPU separately. Isolate wet reflections, windows, spray, shadow casters and traffic one at a time. Compare paired runs and restore each setting.
3. Start with the most expensive confirmed cause. Limit unseen work, reuse meshes and materials, and simplify distant detail. Preserve nearby headlights, wet lane markings and storefront reflections. Recheck old and new routes after each change.

### 3 · Give mission objects the same care as the leads

**First art pass** — Build one adult bottlenose dolphin and the hand-held fuel jug in Blender. Export them to the game and judge them in motion before making variants. Keep editable sources, credits, scale, pivots, collision and grip positions with each asset. Bake sculpt detail into normal and roughness maps and provide lower-detail meshes for distance.

| Mission | Art and animation | Gameplay checks |
| --- | --- | --- |
| Critical Ass | Shape the melon, beak, dorsal fin, flippers and flukes. Rig the spine and tail for vertical strokes, glides, banking and a timed breath. Vary the two swimmers and larger escort. Add wet highlights, a pale underside, subtle scars, a wake and spray where the body meets the waves. | Keep the encounter route, dialogue, player clearance and rescue cues. Check above and below water, pausing and retrying. |
| Best Supporting Gas | Replace the purple empty gas jug with a molded fuel can. Give it a hollow handle, recessed panels, cap threads, a spout, stamped GAS lettering and scuffed edges. | Preserve the color cue. Check counter placement, fingers around the handle and the drop mark from both sides. |
| Critical Ass | Give the nine floating chili cans rolled seams, pull tabs, wet paper labels, dents and a small waterline ripple. | Keep the boost readable in spray and the existing pickup radius. Check all nine. |
| Tanks for Nothing | Give the three oversized red bean cans curved metal lids, printed labels, rolled rims and wear. | Preserve their comic scale, markers, collection distance and mission progress. |

Next, choose props by time on screen. Start with the sandwich, wrappers and pickle jars at **Silent But Deli**, then the roaches and equipment in the extermination house. Follow with ducks, buoys, dock ladders and boat wakes. Check silhouettes at play distance before adding surface scratches.

### 4 · Make one block convincing, then expand

Use Gust Avenue and Puff Street as the reference block. Compare [daylight](../dist/Gas%20City%20-%20Street%20Details/index.html#avenuewalk) and [rain](../dist/Gas%20City%20-%20Street%20Details/index.html#avenuerainwalk) at walking height, from a car and from the train.

- Give windows depth with recessed frames, sills, interior shadows and varied room lighting. Break up repeated facades with restrained weathering, drainpipes and roof equipment. Match texture scale across adjacent buildings.
- Ground curbs, tires, feet and street furniture with contact shadows. Keep asphalt grain legible in daylight. In rain, vary puddles by drainage and roughness so the whole road does not behave like a mirror.
- Carry the strongest car upgrades across the fleet. Start with wheels, tire contact, glass, paint, lamps and interiors. Check wheel travel, steering, door hinges and passengers while driving.
- Repeat successful changes at the deli, bridges, waterfront and other districts. Share materials and instance repeated parts. Keep walking paths, traffic lanes, entrances and mission markers clear.

### 5 · Match the title cast during gameplay

Use the title image as the reference for face proportions, posture and clothing. Compare both leads in identical front, side and three-quarter views under neutral daylight, sunset and streetlights. Check dark blue eyes, brows, hairlines, Heartbreaker's gold aviators, skin tone across face and arms, and restrained smiles. Check shirt hems against denim while walking and sitting. Refine planted feet, relaxed shoulders, steering grips and climbing hand contact. Apply shared improvements to nearby NPCs within the frame budget.

### 6 · Approve the game build

- Repeat the flight, station pass, wet drive, dolphin swim, plant shutdown and restoration. Check the packaged app with a separate save profile. Compare against the baseline using the same route and settings.
- Run the city detail, rail, skyline, portrait, swim, stunt, pier, power and extermination checks. Review missed pickups, broken interactions, clipping and lighting in motion. Record any remaining performance shortfall alongside the results.
- Keep a signed fallback. Record the accepted version, settings and camera paths so every trailer shot uses the same build.

### 7 · Rebuild the trailer last

Leave the current trailer and iPhone copy intact until the game passes review. Then capture fresh city, bridge and train sweeps, weather changes, Silent But Deli, the extermination **inside the house**, the dolphin swim and the nuclear payoff. Keep the deep narrator, joke timing and captions. Finish on the **Fart Theft Auto 6: The Final Cut** logo alone. Leave the title screen and menus out of the edit.

Deliver a two-minute master and a 1080p30 H.264/AAC iPhone copy. Watch both at normal speed, step through the original problem shots, and check phone playback, caption timing and audio sync before replacing any deliverable.
