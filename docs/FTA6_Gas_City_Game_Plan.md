# Fart Theft Auto 6: Gas City
## Game design and production plan
**Working version:** 1.0 · November 13, 2026  
**Platform:** Windows PC · Third-person 3D · Single-player · PlayStation controller and keyboard/mouse  
**Status:** Design proposal. Concept graphics are visual targets, not screenshots of an implemented game.

> One city. Every restaurant a Slider Palace. Absolutely no fresh air.

## 1. The game in one minute
Become Gas City's most notorious public nuisance by farting on as many different people as possible, chaining creative encounters, stealing ridiculous cars, and escaping an increasingly desperate police department. Refuel at Slider Palace, choose a gas flavor, and turn the city into a playground of wind tunnels, traffic jams, crowded plazas, and terrible decisions.

The reward is a combination of satisfying movement, readable cause and effect, varied reactions, and escalating slapstick. A funny noise starts the joke; an NPC dropping a briefcase, chasing their papers into a fan, and accidentally exposing an entire bus stop finishes it.

The title screen must display the exact credit **“Coded by ChatGPT: Asstra”**. Keep this permanent and legible beneath the logo in the actual game UI.

**Design pillars**
- Get to the next funny interaction in seconds.
- Reward new targets, clever positioning, and variety.
- Keep driving forgiving, responsive, and good enough to enjoy without a mission.
- Make pursuit tense but understandable; the player can fool the police.
- Let short, reusable systems produce surprising comedy.
- Keep the world cartoonish: exaggerated faces, rubbery tumbles, clothed characters, and theatrical disgust.

## 2. The core loop
1. **Refuel:** Drive or walk into a Slider Palace, grab a slider loadout.
2. **Find opportunity:** Spot crowds, a desirable car, a mission, or an environmental setup.
3. **Let rip:** Aim a blast, lay a cloud, or activate a gadget.
4. **Chain reactions:** Tag new people and combine methods to raise the combo.
5. **Make an exit:** Steal a car in a spectacular face-fart takeover.
6. **Push your luck:** Keep passengers aboard for Hot Boxing bonuses.
7. **Lose the scent:** Break sight, redirect your trail, change cars, or use a wash.
8. **Bank rewards:** Spend earned cash on new ways to play and start another run.

A normal free-roam run should take 3–8 minutes. Story missions target 5–10 minutes, with checkpoints before major set pieces. Free roam remains available after the finale.

### The first five minutes
- Spawn outside Slider Palace in a tracksuit with a cape made from a receipt.
- Learn movement, camera, tap fart, and a small charged blast.
- Tag a queue of impatient customers; the last one solemnly produces a numbered complaint ticket.
- Steal a compact car with a guaranteed, forgiving introductory takeover.
- A passenger announces, “I specifically requested a non-smoking vehicle.”
- Trigger Hot Boxing, evade a single patrol, and drive through a car wash.
- Unlock the first mission and a tiny dashboard fan that immediately breaks.

## 3. Gas, scoring, and progression
Keep three different concepts visually separate:
- **Gas Tank:** Available fuel for fart attacks and gadgets.
- **Smell-O-Meter:** How aggressively police are pursuing the player.
- **Cabin Funk:** Interior gas concentration while driving with passengers.

Initial tuning values below are starting hypotheses for playtesting.

### Fart controls and tradeoffs
| Move | Role | Initial cost / limitation |
|---|---|---|
| Quick Toot | Fast short cone; builds early combos | 6 of 100 gas; 0.4-second cooldown |
| Charged Blast | Wider knockback and multi-person scoring | 20 gas; up to 1 second to charge |
| Silent But Deadly | Small delayed cloud for stealth setups | 15 gas; 2-second warning before activation |
| Rear-Wheel Squeal | Driving cloud directed behind the car | 12 gas; weak if all windows are open |
| Emergency Trumpet | Weak fallback at an empty tank | Free, every 5 seconds; minimal points |

A visible aim cone shows where the blast will go. The character pivots their clothed backside toward the target automatically, so the player never has to fight the camera to aim backward.

### Scoring that rewards play
- First exposure of a distinct NPC in a run: 100 points.
- Additional targets in one blast: +50 each.
- Environmental delivery, near-miss driving, and varied gadgets add style bonuses.
- Combo multiplier starts at 1x and caps at 5x; a qualifying action refreshes a 6-second timer.
- Repeated exposure of the same NPC within 30 seconds gives no new-target points.
- Lifetime unique-target progress uses persistent civilian identities; respawning the same crowd cannot farm it.
- Cash and reputation come from missions, challenges, and banked score. Spend cash, not lifetime records.
- Arrest loses the current unbanked combo and a small capped fee; earned unlocks and mission progress remain.

Progress through **Small Toot → Local Disturbance → Municipal Menace → Public Enema No. 1 → Legend of the Wind**. Unlock choices change tactics: longer drift trails, quiet gas, improved air control, more efficient refueling, and expanded cabin management. Avoid requiring hours of grinding for basic fun.

## 4. Every restaurant is a Slider Palace
Every food-serving location in the city—including food trucks, mall counters, fancy rooftop dining, and the airport concession—is a Slider Palace. Distinguish them through architecture and staff rather than inventing competing restaurants.

- **Flagship Castle:** Tutorial and mission hub.
- **Slider Palace Express:** Drive-through refills during chases; stop briefly and risk being boxed in.
- **Slider Palace Royale:** Velvet ropes, a chandelier, and a waiter presenting a slider under a silver dome.
- **Slider Palace Afloat:** A riverboat with a drive-through lane for a boat nobody owns.
- **Slider Palace Underground:** Subway kiosk beside a fan that makes every order everyone's problem.
- **Slider Palace Corporate:** Executive boardroom with a Slider Palace inside a larger Slider Palace.

### Fictional gameplay menu
| Order | Gameplay effect | Tradeoff |
|---|---|---|
| Classic Slider Stack | Restore 60 gas | Reliable default |
| Onion Overload | Wider clouds | Easier scent tracking |
| Cheesequake Combo | Stronger knockback | Higher gas cost |
| Decaf Disaster | Quiet delayed gas | Lower instant score |
| Crave Crate | Full tank and one temporary overcharge | Slow pickup; attracts attention |
| The Regrettable Special | Random clearly previewed modifier | Player chooses whether to accept |

Offer a free basic refill when broke to prevent a resource dead end. Standard service takes about two seconds. First-time joke animations are skippable; repeat visits use a short handoff. Keep refills frequent enough that traveling to food does not dominate play.

## 5. Grand Theft Farto: stealing cars is an event
Car takeovers are the signature spectacle.

1. Approach a slow or stopped car and hold Triangle.
2. The driver winds down the window and delivers a personality-specific complaint.
3. The player performs a theatrical pivot and a green face-level gust.
4. Add a brief comic impact frame, horn flourish, airborne sunglasses, and a reaction close-up.
5. The driver stumbles onto the pavement as the player slides behind the wheel.
6. Show **GRAND THEFT FARTO** and a short score breakdown; passengers remain if the car had them.

Default total duration: roughly 1.5–2 seconds after the first showcase. Enable a shortened presentation option. No mandatory precision QTE; an optional timing flourish grants style points without blocking the takeover.

Use position-based animation anchors and a safe sidewalk exit point. If the geometry cannot support the flourish, use a short fallback animation. The sequence must never trap the player or place an ejected driver inside another vehicle.

Variants:
- **Executive sedan:** Driver asks if the player has an appointment.
- **Clown compact:** Four clowns spill out; one remains as a passenger and honks in protest.
- **Stretch limousine:** The cloud rolls down the cabin like a royal procession.
- **Electric car:** Display reads “Unrecognized emissions detected.”
- **Convertible:** Weak Hot Boxing, excellent drive-by coverage.
- **Police car:** Radio identifies the incident as “unauthorized rear discharge.”
- **Ice-cream-shaped novelty van:** Sells Slider Palace, obviously.

## 6. Hot Boxing: risk, reward, and passenger comedy
Here, **Hot Boxing** means accumulating cartoon fart gas inside an occupied vehicle.

Cabin Funk rises when the player spends gas in the car; windows and ventilation reduce it. Drive at a meaningful speed with at least one passenger to earn the bonus. Parked farming gives no Hot Boxing score.

**Starting score rule:** 10 points per second × passenger count, capped at four scored passengers × a 1–3x Cabin Funk multiplier. Continuous payout per passenger caps after 30 seconds until that passenger leaves; missions can use their own objective timers.

Three concentration bands:
- **Awkward:** Nervous glances and polite requests.
- **Regrettable:** Passengers wave maps, loosen ties, and fight over the vents.
- **Human Rights Violation of the Nose:** Maximum bonus, huge police signature, imminent passenger escape.

Passengers have visible tolerance bars and distinct responses. A complainer reaches for the window; a rideshare critic dictates a review; a magician pulls an increasingly long handkerchief from a sleeve. They can open windows and flee when the vehicle safely stops. Windows cannot be permanently locked for effortless infinite scoring.

The player chooses between maximum score and visibility, gas conservation, passenger retention, and police heat. Keep windscreen opacity low: cartoon interior particles must never hide the road.

Award **Dutch Oven Drift** for a sustained drift during high Cabin Funk. Award **Carpool Poo-lane** for transporting three passengers through a pursuit. A bus becomes a later mission spectacle, not an unlimited score exploit.

## 7. Smell-O-Meter and police pursuit
Use six nose-shaped indicators, a label, and a readable pursuit state. Color alone must not carry the information.

| Level | Name | Police response |
|---|---|---|
| 0 | Fresh-ish | Ordinary patrols |
| 1 | Who Dealt It? | Nearby officers investigate reports |
| 2 | Person of Disinterest | Patrol car pursuit |
| 3 | Public Enema | Interceptors and simple roadblocks |
| 4 | Code Brown | S.W.A.T.: Special Wipes and Toiletries |
| 5 | Homeland Insecurity | Helicopter with a giant sniffing funnel and fan trucks |
| 6 | National Assmergency | Set-piece escalation with the municipal deodorizer |

Police receive witnessed incidents, last-known positions, and decaying scent markers. A cloud without a witness causes investigation, not perfect knowledge of the player's identity.

**Pursuit states:** investigate → confirmed chase → search last-known area → cooldown. Fresh sightings return to chase. Breaking sight alone starts a search; the player must also avoid laying an obvious trail. Show a search-area indicator and a scent-trail hint.

Ways to escape:
- Turn through alleys and break line of sight.
- Switch vehicles outside police view.
- Use a car wash to clear vehicle scent.
- Send a decoy cloud down another street.
- Cross a wind tunnel that redirects the trail.
- Hide in the industrial district, where background odor reduces tracking confidence.

Police spawn outside the camera view and respect travel time. Cap active pursuit units; never place a roadblock directly on the player. Gas can briefly disrupt officers, but each officer gains short-term resistance to repeated stuns.

### Arrest: BUSTED becomes BROWNED
Arrest occurs after the player is contained and an officer completes a clearly displayed capture timer. A short fart can interrupt an early attempt, giving a final escape chance. A wreck prompts an on-foot escape before capture.

On arrest: freeze frame, squeak, the player's horrified face, and enormous **BROWNED** lettering. The character has pooped their pants; communicate it through the reaction, sound, and an optional stylized trouser stain. Cut to a police desk where an officer hands over replacement pants with kitchen tongs.

Resume quickly outside the station. Skip repeated arrest cinematics. Failure should be funny without becoming the optimal strategy or an exhausting penalty.

## 8. Weapons of Ass Destruction
All gadgets are imaginary cartoon devices. They share the gas economy so the player must choose how to spend a refill.

| Gadget | Playable purpose | Comic payoff |
|---|---|---|
| Toot Suit | Basic directed blast | Jacket tails flap like a flag |
| Whoopee Cushion Mine | Delayed crowd trap | Looks absurdly obvious; NPC still sits |
| Fartillery | Lobbed gas balloon | Squeaky descending whistle |
| Air Biscuit Launcher | Slow bouncing gas ring | Ricochets around a queue |
| Dutch Oven Dome | Brief localized cloud arena | A giant quilt-shaped effect |
| Rear Admiral | Backward propulsion dash | Salute animation and tiny nautical horn |
| Sphincter Cell | Stealth decoy emitter | Police interrogate a trash can |
| Windbreaker | Redirect an existing cloud | Umbrella turns inside out |
| Flatulance | Vehicle upgrade that disperses gas | Siren alternates “wee-woo” and a tuba |
| Brown Note | Charged area burst | Orchestra briefly goes out of tune |
| Ass-to-Air Missile | Cartoon homing puff for a drone | Drone folds itself into a paper airplane |
| The Big Stink | Late-game mission-only super attack | Weather forecast becomes “indoors” |

Prototype only Toot Suit, Whoopee Cushion Mine, and Windbreaker. Add the others after the core interactions are reliable.

## 9. Gas City and its cast
Build a dense, compact city rather than empty driving distance. The full vision has five connected districts, each offering different crowd patterns, routes, and environmental comedy.

| District | Identity | Mechanical purpose |
|---|---|---|
| Slider Strip | Neon Slider Palaces, car lots, giant paper crowns | Tutorial, crowds, easy pursuit loops |
| Bottoms Up Heights | Hills, mansions, velvet-rope Slider Palace | Jumps, narrow drives, high-value missions |
| Industrial Discharge | Pipes, fans, laundromat, loading yards | Wind puzzles, disguise scent, truck missions |
| Civic Scenter | City hall, plaza, police HQ, public transit | Dense reactions and major chases |
| The Rear Pier | Boardwalk, riverboat Slider Palace, Ferris wheel | Stunts, open wind, finale skyline |

Core characters:
- **Frankie “The Forecast” Flatus:** Customizable protagonist; everyone blames the weather.
- **Mayor Bea N. Counter:** Promises clean air while selling ceremonial nose plugs.
- **Chief Hugh Midity:** Treats every incident like an international crisis.
- **Dr. Windell Breaker:** Gadget inventor whose lab ventilation points directly at city hall.
- **Connie Sewer:** Underground mechanic and getaway route expert.
- **Patty Melt:** Slider Palace manager and mission dispatcher; immaculate customer service in impossible conditions.

The story: the mayor is installing a citywide deodorizer that will turn public air into a subscription service. Frankie discovers the scheme while pursuing an entirely selfish ambition: becoming the city's most legendary farter. Missions gather allies and parts for a spectacularly unnecessary counterattack.

## 10. Mission campaign
Each mission introduces a mechanic, then combines it with an existing skill. Gold medals reward optional style objectives; bronze completion is sufficient for progress.

| # | Mission | Objective and twist | Main mechanic |
|---|---|---|---|
| 1 | A Breath of Fresh Error | Tag five different people outside Slider Palace, then escape one patrol | Fart aim, unique targets, pursuit |
| 2 | Grand Theft Farto | Take a show-off's car during a livestream; keep the critic passenger until the escape | Takeovers and Hot Boxing |
| 3 | Silent But Deadly Serious | Plant delayed clouds along a ribbon-cutting route without direct detection | Stealth and timing |
| 4 | The Fast and the Flatulent | Win a checkpoint race; choose between propulsion and crowd-scoring gas | Driving and fuel decisions |
| 5 | The Italian Slob | Steal a Crave Crate delivery through narrow alleys; every “Italian” venue is Slider Palace | Route choice and fragile cargo |
| 6 | Call of Doody | Hijack a portable-toilet convoy while S.W.A.T. deploys giant toilet-roll barricades | Convoy chase and cover |
| 7 | Mission: Impassable | Ventilate a crowded elevator through timed floor openings | Contained timing puzzle |
| 8 | Ocean's Number Two | Coordinate wind fans to interrupt a rooftop gala and extract in a limo | Environmental combinations |
| 9 | The Fart of the Deal | Target corrupt delegates during a city hall photo; officials keep swapping places | Target identification |
| 10 | Gone With the Wind | Guide clouds along the pier while storm gusts reverse direction | Visible wind changes |
| 11 | Hot Box Office | Transport arguing movie critics in a limo while preserving enough cabin tolerance | Passenger management |
| 12 | A Crate Escape | Recover the golden Crave Crate and survive a five-nose chase across three districts | All major systems |
| 13 | Ass Effect | Disable deodorizer relay stations in any order; each changes the finale route | Open mission choices |
| 14 | The Big Stink | Redirect the mayor's deodorizer into a harmless enormous citywide fart cloud | Multi-stage finale |

**Call of Doody** is the chosen spelling. Its mission-complete line is **“Doody calls. You answered.”**

### Call of Doody set piece
A flatbed of portable toilets winds through Civic Scenter. First distract the escorts with a decoy; then take the truck. Every sharp turn produces a synchronized chorus of slamming toilet doors. S.W.A.T. builds a roadblock from enormous tissue rolls. Choose an alley escape or crash through the soft rolls for a confetti finish. Deliver the convoy to a Slider Palace “executive restroom expansion.” End on an employee stamping **MISSION ACCOMPLISHED: MOSTLY FLUSHED**.

### Finale
The mayor pilots a giant air-freshener machine shaped like a pine tree. First dodge visible suction lanes; then redirect fan vents; finally drive a fully charged delivery van up a ramp into the machine's intake zone. It releases a huge cartoon cloud shaped like the protagonist's face. The city immediately sells commemorative nose plugs. Free roam unlocks a golden toilet-shaped novelty car.

## 11. Extra ridiculousness with gameplay value
- **Crop Duster:** Tag three sidewalk groups without leaving a vehicle.
- **Elevator Etiquette:** Everyone stares at the floor indicator while the music accelerates.
- **Blame Chain:** NPCs accuse one another; a nearby mime argues entirely through gestures.
- **Smellfie Spots:** Photo challenges judged on expression, composition, and cloud shape.
- **Fart Parkour:** Rear Admiral dash between rooftops; refill via rooftop Slider Palace catering.
- **Competitive Air Guitar:** Charge a blast to the beat at a street performance.
- **Gaslight District:** Decoys make officers investigate the wrong street performer.
- **Wind Court:** A courthouse challenge where every witness says, “He who denied it…”
- **Bagpipe Band:** Hide a toot within the music to avoid detection.
- **Public Transport:** Route a cloud through a departing bus without boarding.
- **The Royal Flush:** Knock five loose props into a fountain in one blast.
- **Weather Advisory:** Radio reports actual neighborhood wind and pursuit level in absurd language.
- **Return to Sender:** A pedestrian with a leaf blower becomes a moving hazard.
- **Pigeon Union:** Pigeons respond with a sternly worded formation in the sky.
- **Slider Palace Loyalty:** Stamp a card across locations to unlock the paper-crown outfit.
- **The Emissionary:** Optional pacifist-in-name-only challenge using exclusively indirect clouds.
- **Achievement: Clean Getaway:** Escape six noses with zero gas remaining.
- **Achievement: Trust Issues:** Survive three close calls with overcharge.
- **Achievement: Asstra-nomical:** Reach the top of the leaderboard in a local score challenge.
- **Achievement: Mass-Market Release:** Chain 25 distinct NPC exposures in one run.
- **Credits gag:** “No actual atmosphere was improved during development.”
- **Loading tip:** “If you can read this, the windows are still closed.”

Rotate dialogue and reactions, with cooldowns for rare jokes. Reserve the biggest gags for milestones so they stay funny.

## 12. PlayStation controller layout
Target DualSense and DualShock 4 on Windows. USB is the first validation path; Bluetooth is a separate test requirement. All menus must work without touching a mouse. Use action-based bindings, remapping, and selectable PlayStation glyphs even if a compatibility layer reports a generic device.

| Input | On foot | Driving |
|---|---|---|
| Left stick | Move | Steer |
| Right stick | Camera | Camera |
| Cross | Jump | Handbrake |
| Circle | Dodge / cancel | Vent windows / cancel |
| Square | Interact / food pickup | Context interaction / drive-through pickup |
| Triangle, hold | Enter / steal vehicle | Exit when safe; hold confirms at speed |
| R2 | Tap toot / hold charged blast | Accelerate |
| L2 | Aim fart cone | Brake / reverse |
| R1 | Use equipped gadget | Tap cabin fart / hold larger cabin burst |
| L1, hold | Gadget wheel with slowed time | Gadget wheel with slowed time |
| D-pad left/right | Cycle quick slots | Cycle quick slots |
| D-pad up | Mission hint | Mission hint |
| D-pad down | Taunt | Horn |
| L3 | Sprint toggle | Rear Admiral boost if installed |
| R3 | Recenter camera | Look behind |
| Touchpad click | Map | Map |
| Options | Pause | Pause |

Use Circle outside menus for a quick window-vent cycle; show the current ventilation state beside Cabin Funk. Add an alternate binding for players who prefer handbrake on Circle.

Provide adjustable dead zones, camera sensitivity, invert options, toggle sprint, reduced camera shake, subtitle size, gas opacity, and rumble strength. Pause on controller disconnect during solo play; resume only after confirmation. Suppress game input when the application loses focus.

Basic rumble is the baseline. Adaptive triggers, controller-speaker jokes, and advanced haptics are optional experiments after hardware validation; they are not required for completion.

## 13. Graphics and sound direction
**Style:** Colorful stylized 3D with chunky silhouettes, expressive faces, comic impact frames, soft shadows, glossy toy cars, and exaggerated architecture. Warm sunset lighting, cyan Slider Palace accents, purple shadows, and lime-green gas make the city readable.

**Palette:** Asphalt navy #17233B; gas lime #B7F53A; neon cyan #44D9F2; sunset coral #FF785F; warm paper #FFF1D5. Brown is a small punchline accent, not the entire game.

### Graphic deliverables and pipeline
- Create a concept sheet showing title art, a gameplay target, character/vehicle style, and gadget silhouettes.
- Build actual 3D assets separately: concept images are not rigged characters, collision meshes, or game-ready models.
- Use a modular city kit: road straights/corners, sidewalks, shop shells, Slider Palace facades, props, ramps, and repeatable interiors.
- Start with one rigged protagonist, six civilian appearance variants, two police variants, three cars, one restaurant exterior/interior, and three gadgets.
- Author model meshes, UVs, rigs, and animations in Blender; export tested assets through glTF.
- Use shared material palettes and atlases to keep the look coherent.
- Create billboard particles and simple shaders for gas. Decouple gameplay cloud volumes from visual particles.
- Make readable flat UI icons for gas, noses, windows, passengers, and each gadget.
- Review silhouettes at gameplay camera distance before adding detail.

### Animation priorities
Walk, run, jump, aim-pivot, quick toot, charged toot, stumble, disgust, nose pinch, window struggle, car entry/exit, steering, takeover, arrest, and victory. Facial poses and upper-body overlays provide variety without building dozens of full animation sets.

### Title screen
A slowly rotating view of Gas City at sunset. A car rolls past with green fog inside; a passenger wipes a clear circle in the window. A Slider Palace sign flickers. The title reads **FART THEFT AUTO 6: GAS CITY** in an original chunky display treatment.

Place **Coded by ChatGPT: Asstra** beneath the title. Menu: Continue, New Game, Free Roam, Settings, Credits, Quit. Starting a new game makes the menu clouds disperse with a tiny apologetic squeak.

### HUD
Upper left: mission objective. Upper right: six-nose Smell-O-Meter and pursuit label. Lower left: minimap and search area. Lower center: Gas Tank and equipped gadget. Lower right in a vehicle: passengers, tolerance, and Cabin Funk. Center messages are brief and never obscure turns or incoming hazards.

### Sound
Build original layers from tuba, balloon squeaks, mouth sounds, and synthesizers. Vary pitch and length by move without making audio painfully loud. Use a trumpet flourish for a perfect takeover and muffled cabin audio during Hot Boxing. Caption meaningful cues. Police radio: “Suspect is armed and extremely fragrant.” Radio station: **WIND 101.9—All Gas, No Brakes**. Audio sliders separate music, effects, dialogue, and fart sounds.

## 14. Technical approach
**Proposed engine:** Godot 4.x, using a stable release with SDL 3 controller support, pinned when implementation begins. Use GDScript for fast iteration and Windows x86_64 exports. This is a proposed stack, not a claim that the game has been built or tested.

Godot's official controller documentation says desktop controller support uses SDL 3 from version 4.5 onward and provides action mapping, analog input, and basic vibration. Its export documentation supports Windows builds. Actual controller models, connection modes, and driver combinations still need physical testing.

### Runtime systems
| System | Responsibility |
|---|---|
| Player controller | Movement, camera, targeting, interaction, animation |
| Gas system | Costs, refill, cloud lifetimes, modifiers |
| Civilian simulation | Navigation, identity, reactions, tolerance |
| Vehicle controller | Arcade movement, seats, windows, takeovers |
| Pursuit director | Witness reports, scent clues, active unit budget, search |
| Mission director | Objectives, checkpoints, rewards, restart cleanup |
| Scoring service | Unique targets, combos, anti-farming caps, banking |
| World manager | District activation, traffic, crowd budgets |
| Save service | Versioned unlocks, mission progress, settings |
| Presentation | HUD, captions, sounds, particles, comic cameras |

Use explicit events such as TargetExposed, VehicleTaken, PassengerExited, PursuitEscaped, and MissionCompleted. Keep rewards centralized so one event cannot pay out twice.

Cloud simulation uses simple timed overlap volumes and lightweight wind vectors, not fluid simulation. Traffic follows road splines and intersection rules; nearby police layer pursuit behavior on the same network. Use controllable arcade driving and a right-car button for stuck vehicles.

Save mission checkpoints and durable unlocks atomically with a backup. Never save only half of a mission reward. Store settings separately from progression. Provide debug overlays for scent clues, witnesses, navigation, and score eligibility.

### Initial performance targets
Aim for 1080p at 60 fps on a reference Windows gaming PC selected during implementation. These are design targets, not measured results. Start with 30 active pedestrians, 12 traffic vehicles, four pursuing units, and capped nearby gas effects in the prototype. Profile before raising budgets. Distant civilians use reduced update rates; distant districts become scenery. Test the worst cloud-and-chase case, not only empty streets.

## 15. Production plan with completion gates
Do not build all five districts before the first chase is fun. Complete one small, polished loop first.

| Stage | Deliverable | Exit condition |
|---|---|---|
| A: Foundations | Windows project, action map, camera, walk/run, one car | A complete session can begin and end using a controller |
| B: Fun laboratory | Small block, 12 NPCs, three fart moves, scores, Slider Palace | New players understand aiming, refueling, and combos without explanation |
| C: Crime loop | Takeovers, passengers, Hot Boxing, three pursuit levels, arrest | Steal → score → escape or arrest → resume works reliably |
| D: Vertical slice | Slider Strip, three missions, three gadgets, saves, first art pass | 20–30 minutes of replayable play with no progression blockers |
| E: Expansion | Five districts, campaign, more vehicles and gadgets | Every mission has a distinct playable hook and checkpoint recovery |
| F: Release polish | Audio, optimization, accessibility, credits, clean export | Hardware matrix and full campaign smoke tests pass |

The vertical slice includes **A Breath of Fresh Error**, **Grand Theft Farto**, and a compact **Call of Doody**. Use a three-nose local version of S.W.A.T. for the latter before the complete six-tier pursuit system is built.

Plan dates only after Stage B establishes the actual pace of asset production and iteration. A polished city game requires sustained work; generated code and concept art do not replace integration, animation, balancing, and playtesting.

### Explicitly later
Online multiplayer, a huge map, fully destructible buildings, realistic fluid dynamics, enterable interiors everywhere, licensed radio music, and advanced controller haptics. These are not dependencies for a fun first release.

## 16. Verification and fun criteria
### Functional checks
- Complete a mission using only DualSense; repeat with DualShock 4.
- Test USB and Bluetooth independently; test reconnect and focus loss.
- Verify glyph override when input middleware reports a generic controller.
- Validate gas never goes negative and free refills prevent soft locks.
- Verify an NPC/cloud pair scores once and repeated cabin scoring respects its cap.
- Test takeovers on slopes, near walls, in traffic, and with occupied seats.
- Check mission restarts remove temporary vehicles, NPCs, clouds, and pursuit units.
- Confirm police search last-known positions and do not silently track through walls.
- Load a checkpoint after arrest, mission failure, and an interrupted save.
- Play a clean Windows export on a machine without the editor.

### Playtest questions and success targets
- Can a new player make their first deliberate multi-target blast within two minutes?
- Do they understand why police found them and how to escape?
- Do they laugh at a reaction chain they caused, not only at written jokes?
- Does Hot Boxing create a meaningful “stay or bail out” decision?
- Do they voluntarily replay a mission to improve a score or try another route?
- Can they tell Gas Tank, Cabin Funk, and Smell-O-Meter apart at a glance?
- Is any required food trip, cutscene, or arrest recovery wasting time?

Tune from observed behavior. If testers stop laughing, shorten repeated animations and increase interactions before adding more dialogue.

## 17. Immediate implementation backlog
1. Create the Godot project, pin the engine, and establish Windows exports.
2. Add action bindings, controller-only menus, and the exact title credit.
3. Graybox a six-block loop with Slider Palace and two escape alleys.
4. Implement the protagonist, camera, fart cone, and reactive civilians.
5. Add unique-target scoring and the gas/refill economy.
6. Add one drivable car, seat ownership, and safe takeover anchors.
7. Add one passenger personality, Cabin Funk, windows, and payout limits.
8. Implement witness-driven one-car pursuit, search, escape, and BROWNED.
9. Add three mission definitions and checkpoints.
10. Replace grayboxes with the first cohesive art kit, then playtest and profile.

**First playable promise:** Walk into Slider Palace, refuel, fart on a crowd, perform a spectacular car theft, Hot Box a complaining passenger, get chased, and either escape triumphantly or poop your pants during arrest.

## Technical references
- Godot, Controllers, gamepads, and joysticks: https://docs.godotengine.org/en/stable/tutorials/inputs/controllers_gamepads_joysticks.html
- Godot, Exporting for Windows: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_windows.html

Technical references checked November 13, 2026. All mechanics, quantities, performance targets, and production stages above are proposed design decisions.


