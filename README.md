# Fart Theft Auto 6 · Gas City

## Run from source on Windows or Mac

1. Clone the game with `git clone https://github.com/robpackwood/Fart-Theft-Auto-6.git`. The first download includes several gigabytes of art and audio.
2. Install the standard **Godot 4.7.2** editor. On Windows, extract the editor and run the 64-bit executable. On macOS, move **Godot.app** to Applications and open it.
3. In the Project Manager, choose **Import**, select [project.godot](project.godot), then open the project. Let the first asset import finish.
4. Click **Run Project** or press **F5**. On a Mac with media keys, press **fn+F5**. Choose **Play Story** to begin.

The game runs with the included models and textures. Blender is optional for editing them. Links under `dist/` refer to locally built apps, videos and archives outside the Git repository. See [Edit and export](#edit-and-export) for the launch scripts.

[**Heartbreaker and the city in 3.8.25**](docs/Blender-Night.md) · [Graphics production log](docs/graphics/Progress.md) · [Blender backlog](docs/Blender-Plan.md)

[Completed graphics plan](docs/Graphics-Plan.md) · City and rail stability, rain performance, dolphins, mission props, cast and the trailer

## Play Gas City · After Hours 3.8.42 Beta

**Build 65** gives The Finger a subtler smile. Drive BEAN-01 through a wet intersection to see the new lamps, paint, reflections and road markings. Watch the crane hooks swing above downtown and the office lights come on floor by floor at dusk.

[![BEAN-01 braking near Slider Palace](docs/graphics/3.8.42/compare/slider-crossing.jpg)](docs/graphics/3.8.42/README.md)

[Compare 14 pairs of game captures](docs/graphics/index.html#65-slider-crossing) in a local browser or [see the smile, evening windows and camera tests](docs/graphics/3.8.42/README.md). All eight title views, the Settings previews and both player portraits were recorded again for the beta.

Choose **Watch Trailer** to play the two-minute film offline with optional English captions. The film uses [build 64](docs/graphics/3.8.41/README.md), including the chocolate-striped wedding cake and revised dialogue.

The graphics update brings moving building shadows, furnished storefronts, new character animation and more detailed vehicles to both desktop builds. Drive the blue coupe past the shops after dark, ride the elevated train or swim with the dolphins in **Critical Ass**. [Drag between 21 pairs of game captures](docs/graphics/index.html#62-arcade) in a local browser or [see how the Blender assets were made](docs/graphics/3.8.39/README.md). The mission pages include ending spoilers.

[Check beta frame times and desktop test results](docs/graphics/3.8.42/desktop.md) before choosing a graphics preset. Local builds include a [Mac ZIP](dist/GasCity-OpenCity-Mac.zip), a [Windows ZIP](dist/GasCity-OpenCity-Windows.zip) and [SHA-256 checksums](dist/GasCity-3.8.42-Beta-SHA256.txt) in `dist`. The ZIPs are separate from the Git checkout.

[![The downtown lights returning in Critical Ass](docs/graphics/3.8.39/circuit-on.jpg)](docs/graphics/3.8.39/README.md)

The game includes 38 fart effects and a prank blaster sound. Try **F** on foot, hold **Shift** to sprint, or preview the new takes in [Toot Booth](#toot-booth). Open **M → Gear** for [upgrades](#permanent-gear) and check AirMail for [gas bonuses on nine jobs](#fuel-up-for-a-job). The streets light up at **7 PM** and daylight returns at **6 AM**. Choose any of 28 jobs, switch at a checkpoint or walk away and explore. Complete every job to open **Dead Air**. Your performance and your record deal lead to [six possible endings](#how-the-ending-works).

| [Pick any job](#using-the-phone) | [See what remains](#how-the-ending-works) |
| --- | --- |
| [![AirMail and a race available from the start](docs/campaign/phone.jpg)](docs/campaign/phone.jpg) | [![Dead Air waits for 28 different jobs](docs/campaign/locked.jpg)](docs/campaign/locked.jpg) |

**A day in Gas City** lasts 12 minutes of street play. A new game starts at 2 PM. Each real second advances the clock two minutes. Golden hour starts at 6 PM, giving you half a minute to get to a viewpoint before dark. Sunlight tracks the clock. Look for building shadows to cross the road between 8 AM and 5 PM, with shorter shadows around noon. The moon continues across the sky from 7 PM to 6 AM. A staged mission can hold its own lighting, then return to the exact street time. The sun and moon icons show the time of day even in a storm.

- Press **N** to skip to 9 PM or back to 8 AM. **K** jumps to golden hour or back to 2 PM. You can also sleep at home. The clock keeps moving after a skip.
- Pause, the phone and Photo Mode hold time. Races and staged missions can use their own lighting. Street time resumes when you leave.
- Time saves with side progress, hourly during street play and when you return to the title or close the game normally. Older saves without a time start at 2 PM.

| Golden hour | Nightfall |
| --- | --- |
| ![Golden hour on the street](docs/campaign/golden.jpg) | ![Street lights and headlights at 7 PM](docs/campaign/night.jpg) |

**Crash the Gas City 6 weather report.** Select **Wind Advisory** in Jobs, walk right to the yellow X and wait for the forecaster to say “wind advisory.” Press **F / RB / R1** when the yellow cue appears. If you miss, the studio cuts back for another take. **Space / Enter / A** skips the studio intro or the reaction after the gust. The timed line always plays.

[![Wind Advisory live from North Pier](docs/graphics/3.8.39/news-live.jpg)](docs/afterhours/README.md#wind-advisory)

The [driving camera](docs/graphics/3.8.33/chase.md) moves closer at speed and looks into turns. Try a night drive in rain to see [working wipers](docs/graphics/3.8.32/wipers.md), [spray](docs/graphics/3.8.32/sidespray.md), [individual light reflections](docs/graphics/3.8.32/returns.md) and [lit license plates](docs/graphics/3.8.33/registration.md). On foot, follow a [crossing signal](docs/graphics/3.8.33/crossings.md) to a [sidewalk kitchen](docs/graphics/3.8.33/kitchens.md).

**Your blue BEAN-01 starts empty.** Face it near the start and press **E** or **Triangle** to get in, even beside a shop entrance. Turn back toward the shop to go inside. You can drive away without a theft report. During **Dutch Oven**, pick up your passenger at the marked curb by the fountain.

Patrols now slow for bends, brake behind a stopped driver and lose speed after a collision. [See the eight graphics changes](docs/graphics/3.8.33/README.md) · [Compare 37 in-game scenes](docs/graphics/3.8.33/gallery.md)

| [![Blue BEAN-01 by Slider Palace](docs/graphics/3.8.31/front.jpg)](docs/graphics/3.8.31/README.md) | [![Stop lights in the rain](docs/graphics/3.8.31/night.jpg)](docs/graphics/3.8.31/README.md) |
| --- | --- |
| [Compare the old and new cars](docs/graphics/3.8.31/README.md) | [Open the Blender model](docs/graphics/sources/Bean01.blend) |

**Drive Len’s tank at North Pier.** Select **Tanks for Nothing** in Jobs. The two tracks turn independently, and the suspension settles after a jump. Watch the pressure gauge, the exhaust caps and the tread marks as you accelerate. Floodlights line the lane to the breakaway invoice mill.

| North Pier | Downtown at night |
| --- | --- |
| [![TOOT 01 at North Pier](docs/graphics/3.8.30/pier-hero-30.jpg)](docs/graphics/3.8.30/README.md#north-pier) | [![Offices behind the glass](docs/graphics/3.8.30/night-raked-30.jpg)](docs/graphics/3.8.30/README.md#office-windows-after-dark) |

After sunset, look for the 97.3 FM mast and the four glass sails on Silver Crest. Warm and cool light now spills across whole suites. The office windows, roof lights and power station respond to outages.

Open [the local gallery](docs/graphics/index.html#pier-hero) in a browser to drag between 3.8.29 and 3.8.30. [See the matched views and editable Blender sources](docs/graphics/3.8.30/README.md).

**New to Gas City?** Pick [Toot-orial](docs/graphics/Progress.md#toot-orial) just below **Play Story** or **Continue**. Deliver two pizzas on an untimed practice run. Follow the prompts to jump, pick up orders, get in the car, check your phone, set the GPS and park. Your story, cash and records stay untouched.

Press **Esc** on a keyboard, **Menu** on Xbox or **Options** on PlayStation and choose **All Controls**. Step through five topics with **Next Topic** or switch tabs with the arrows or shoulder buttons. Choose **Start Over** to retry, or **Title Screen** to leave practice.

The [driving GPS](docs/graphics/Progress.md#driving-gps) keeps the car pointing up. Streets, routes, stops and wind direction turn with the car. The arrows follow the hood even when reversing or looking around. North stays at the top of the full map and the on-foot minimap.

Heartbreaker’s smile now spreads across her cheeks as her lips part at the center. Her character selection portrait shows the updated expression. Both leads have new lighting for speech and expressions. Look for new window interiors, wet roads and moving plumes around the city. [Compare three versions of her smile](docs/graphics/Progress.md#heartbreakers-smile) or open the [3.8.25 local gallery](dist/Gas%20City%20-%20Blender%203.8.25/index.html).

[![Heartbreaker in the 3.8.27 game](docs/graphics/3.8.27/laugh.jpg)](docs/graphics/Progress.md#heartbreakers-smile)

**Pizza Butt is open.** Find the red brick restaurants in South Breeze, Palm Springs and Port Puff. Choose **M / D-pad Up → Stores → Pizza Butt** or use the shop directory to find the nearest one. Stop at the curb and press **Q / Square** for a $12 refill. Inside, walk up to the counter and press **E / Triangle** to order a $5 slice, a $12 Deep Dish Charge or the $18 Big Rear Deal with a packet of bean paste.

[![Pizza Butt next to the elevated tracks in South Breeze](docs/graphics/views/pizzaRoad0.jpg)](docs/graphics/views/pizzaNight.jpg)

**Looking for a mission refill?** Open the map with **M / D-pad Up**, choose **Nearest Slider Palace** and pull up to the curb. Press **Q / Square** to refill. Port Puff, Windward Heights and Belcher Bay each have [one new location](docs/graphics/index.html#portPuffRoad).

Visit **Silent But Deli**, follow the ducklings across the plaza, or chase the crowned roach through the extermination house. The channel now has new buoys, boat wakes and a rebuilt climbing ladder. [Browse the in-game gallery](docs/graphics/index.html).

Swim alongside the new rigged bottlenose dolphins in **Critical Ass**. Look for the purple molded fuel jug in **Best Supporting Gas**, the floating chili tins and the oversized red cans on the pier. [Review the measurements and editable models](docs/graphics/Progress.md).

Roof rooms and balconies now keep their outlines in long views. The train and track materials soften fine patterns as they shrink in the distance. During Critical Ass, the green plumes stop as soon as the plant shuts down and return when the last circuit comes online.

Choose **Watch Trailer** above **Quit** to play *The Final Cut*. The menu music pauses and resumes automatically. Your story stays where you left it.

[![Watch Trailer selected in the 3.8.42 beta](docs/graphics/3.8.42/watch-trailer.jpg)](docs/overnight/film/README.md)

The game includes the [720p movie](assets/final-cut.ogv) and [English captions](assets/final-cut.srt). The [production notes](docs/overnight/film/README.md) cover the 20 new gameplay recordings and how to rebuild both 1080p editions.

| Action | Keyboard | Controller | Mouse |
| --- | --- | --- | --- |
| Pause or resume | Space or Enter | A / Cross | Click the movie |
| Toggle captions | C | Y / Triangle | Click Captions |
| Return to title | Esc | B / Circle | Click Back or right-click |

[**Watch the two-minute action cut · The Final Cut**](dist/Gas%20City%20-%20The%20Final%20Cut.mp4) · [iPhone copy](dist/Gas%20City%20-%20The%20Final%20Cut%20-%20iPhone.mp4) · [English captions](dist/Gas%20City%20-%20The%20Final%20Cut.srt)

Heartbreaker keeps her gold aviators on foot, in vehicles and in every photo pose. The Mac build adds eight Blender shop interiors, five styles of upper windows, balcony gardens, rounded curb edges, cast grates and covers, and finer road texture in dry and wet weather. The six downtown towers have new windows and rooflines. From above you can see rain collect on the roofing felt, fans turn and factory skylights light up after dark. Across 1,831 buildings on the outer island, new window frames and parapets pick up the light, with more subdued brick, stucco and glass. Look for 1,606 rooftop units with three working fans each in the [skyline comparisons](dist/Gas%20City%20-%20Street%20Details/index.html#site12cap).

Look up from the park to see [new coconut palms](dist/Gas%20City%20-%20Street%20Details/index.html#palmfronds). Fronds flex in the wind and hold still in photo mode. At all 25 [signalized intersections](dist/Gas%20City%20-%20Street%20Details/index.html#visor), watch the LEDs and the new sidewalk indicators beside the posts.

Walk under the [new streetlights](dist/Gas%20City%20-%20Street%20Details/index.html#nightpost), visit the [riverside trees](dist/Gas%20City%20-%20Street%20Details/index.html#shade) and find the [Appeal Poppies](dist/Gas%20City%20-%20Street%20Details/index.html#petals2). The new trees, hedges and flowers respond to rain and hold still when you pause for a photo.

Follow [97.3 The Draft](dist/Gas%20City%20-%20Street%20Details/index.html#airad) over the elevated railway. Watch the bubbles turn in the [SPIN sign](dist/Gas%20City%20-%20Street%20Details/index.html#signdrum), then head to Slider Palace after dark for a look at the [giant slider](dist/Gas%20City%20-%20Street%20Details/index.html#dinerlight).

Find the [walnut benches](dist/Gas%20City%20-%20Street%20Details/index.html#seat) and [stone tree planters](dist/Gas%20City%20-%20Street%20Details/index.html#streetbed) at Gust Avenue and Puff Street. Press **G** beside a red [Evening Draft box](dist/Gas%20City%20-%20Street%20Details/index.html#paperprint) to read the paper. Knock over a [street sign](dist/Gas%20City%20-%20Street%20Details/index.html#downsign) and the pole can land with one end on the curb.

Follow the entrance arrows around a [shop window](dist/Gas%20City%20-%20Street%20Details/index.html#retailcase) or watch a [condenser fan](dist/Gas%20City%20-%20Street%20Details/index.html#airblade) spin behind the grille. All 29 downtown restaurants have new entrances, [glazed tile](dist/Gas%20City%20-%20Street%20Details/index.html#slidercorner) and neon trim. Try [Taco Hut after dark](dist/Gas%20City%20-%20Street%20Details/index.html#gatewet).

Look up under the [elevated railway](dist/Gas%20City%20-%20Street%20Details/index.html#trestle) to see riveted columns, cross-bracing and amber markers. Both lines have [new rails and timber sleepers](dist/Gas%20City%20-%20Street%20Details/index.html#sleeper). Take the [Buns Square lift](dist/Gas%20City%20-%20Street%20Details/index.html#stationa) to the platform and ride to [Junction at night](dist/Gas%20City%20-%20Street%20Details/index.html#lasttrain). All ten platforms have new roofs, signs, tactile strips and seating.

The [13 roadside ads](dist/Gas%20City%20-%20Street%20Details/index.html#roadad01) now feature products lit in Blender. On foot, stop at [Gust in Time](dist/Gas%20City%20-%20Street%20Details/index.html#strip14) for the window clocks or [Toot Suite](dist/Gas%20City%20-%20Street%20Details/index.html#shelf63) for vintage audio gear. Look for [strapped wooden crates](dist/Gas%20City%20-%20Street%20Details/index.html#stencilledcase) outside the warehouses.

[Visit 6 Breezy Pines](dist/Gas%20City%20-%20Street%20Details/index.html#cottageverge) to see the new porch woodwork, painted shutters, curtains and wall lights. The other houses have brass [mailbox numbers](dist/Gas%20City%20-%20Street%20Details/index.html#townhouseletter) that match their addresses. Downtown, look up at the [roof windows](dist/Gas%20City%20-%20Street%20Details/index.html#rooflights) for slate, chimney pots and lit attic rooms.

[Open a shop door](dist/Gas%20City%20-%20Street%20Details/index.html#swings47) and watch the brass pull and glazed panels swing into the room. The inside has a push bar. Houses and apartments have their own woodwork, letter slots and levers. On the street, look through the curtains and blinds to see which buildings are homes and which are offices.

[Ride the Metro](dist/Gas%20City%20-%20Street%20Details/index.html#windwardhead) on Windward or Crosstown. Both trains have new Blender cabs, rounded window frames, contoured seats, overhead lights and articulated connections between cars. The platform doors lift out before sliding. Watch the wipers on the leading cab in the rain and the cooling fans from above.

[Cross the river](dist/Gas%20City%20-%20Street%20Details/index.html#suspendapproach) on one of 17 bridges. The red suspension towers, ivory arches and blue girder spans use Blender steelwork, carved stone piers and bronze fittings. At night the guide lights follow the street lighting circuit. The two coastal roads now have paved walks over the water.

[Walk the riverfront](dist/Gas%20City%20-%20Street%20Details/index.html#tenderhull) for a look at the 14 timber landings and moored boats. Each hull rises and rolls with the water. The ropes flex while their ends stay tied to the dock. Look for the brass lamps and arched railings in [night rain](dist/Gas%20City%20-%20Street%20Details/index.html#quaypostrainstreet).

[Inspect the Vortex V12](dist/Gas%20City%20-%20Street%20Details/index.html#stormnose02) under the streetlights. The front light now curves around the bumper in a graphite housing. Both door poses carry the same optics. Pedestrians also carry their hands a little higher on the forward stroke when sprinting.

[Compare the streets and cars](dist/Gas%20City%20-%20Street%20Details/index.html) in matched daylight, dusk and rain views. All 11 vehicle types use Blender fittings, including the wagon and both beaters. The gallery includes the editable Blender scenes. [See the Mac performance results](docs/overnight/RESULTS.md) or [rebuild the models and displays](docs/overnight/README.md).

**Play Story** or **Continue**, then open **Tab → Jobs**. All three jobs below are available right away. Choose **Start now** to jump in, or **Switch job → Start now** during another assignment. You can also pick them up at Silent But Deli.

- [**Pest in Peace**](dist/Gas%20City%20-%20Pest%20in%20Peace.mp4) pays $650 and unlocks the **I BRAKE FOR ROACHES** bumper sticker. Visit the host at **2875 Breezy Pines** or select the job on your phone. Clear 63 roaches from the laundry, kitchen and lounge in any order. Get them inside the green circle and press **F / RB** to fart. Gas refills automatically. Wait for a full meter for a wider blast. Walls and counters stop the gas. Hold **Space / A** for a floor plan. Follow the queen to three hiding spots and drive her out the front door. Cleared rooms and queen hits are saved.
- **Breaking Wind & Entering** pays $815. Recover the deli’s tip jar, clean out a couple’s house and get the cuckoo clock out before it gives you away. Hold **Space** for the floor plan. Let one rip with **F** inside a blue circle or leave it somewhere you want the owners to search.
- **Critical Ass** pays $1,200. Swim from North Pier, duck under the ferry, climb the yellow ladder and power Gas City Nuclear. Use **F** to boost, **Space** to dive and **E** to climb. On the emergency seat, tap **F** when the needle hits green.
- **The morning after** · Try **F** inside Silent But Deli after the heist or power station job. Take a car and tune to **97.3 The Draft** to hear about your night. In a live call, answer with **H**, **F** or complete silence.
- **Players on Mac** · [Compare faces, aviators and clothing](dist/Gas%20City%20-%20Expressions/index.html), [watch the expressions](dist/Gas%20City%20-%20Expressions/Expressions.mp4) or [check both walks](dist/Gas%20City%20-%20Expressions/Walk.mp4). The gallery includes the fitted heads, body rigs and cotton in Blender.
- **The cast on Mac** · [Compare both leads and five pedestrians with 3.6](dist/Gas%20City%20-%20Cast/index.html), [watch the motion study](dist/Gas%20City%20-%20Cast/Stride.mp4) or [open the Blender heads](dist/Gas%20City%20-%20Cast/Leads.blend). The [production notes](docs/cast/README.md) cover the scan, motion, clothing and frame times.
- **Street Light on Mac** · [Compare 51 views with 3.5.4](dist/Gas%20City%20-%20Street%20Light/index.html), [watch both leads walk](dist/Gas%20City%20-%20Street%20Light/Stride.mp4) or [open the production notes](docs/cinema/README.md). On a 4K display, **High + Auto** targets a 1440p scene and keeps the interface at display resolution. Use **High + Fixed** to render at the full display size.
- **Photo Mode** · On foot with room on both sides, press **P** then **B** to pose both players. **Q / E** changes the pose and **Return** saves a clean shot. See the [controls and secrets](docs/afterhours/README.md), [50-second radio short](dist/Gas%20City%20-%20After%20Hours/On%20the%20Air.mp4), [playthroughs and comparison gallery](dist/Gas%20City%20-%20After%20Hours/index.html) and [27 editable Blender materials](docs/surfaces/README.md).

### The story

Every listener gets the same $39.99 bill for one fart. Follow the money through Gas City and decide who gets the rights to the single on 97.3 The Draft.

- **After Hours on Mac** · [Play the Mac app](dist/Gas%20City%20-%20Metal%20HD%208.2.app) from this project’s `dist` folder. The filename stays the same for existing shortcuts. Look for **After Hours 3.8.42 Beta** on the title screen. **F1** or **⌘⇧N** captures a screenshot and **Shift+F1** opens Controls. See [Developer notes](#developer-notes).
- **Mac source launcher** · [Gas City - F1 Notes.command](Gas%20City%20-%20F1%20Notes.command) runs the working copy with the local Godot executable.
- **Character tools** · [Edit the Blender rigs](dist/Gas%20City%20-%20HD5%20Motion.blend) · [Rebuild the faces and hair](docs/portraits/README.md) · [Motion sources and credits](docs/motion/README.md)
- **Windows x64 · After Hours 3.8.42 Beta** · Extract [GasCity-OpenCity-Windows.zip](dist/GasCity-OpenCity-Windows.zip). Keep `GasCity-OpenCity.pck` beside `GasCity-OpenCity.exe` and run the executable. The Windows build uses Godot’s Compatibility renderer. Some lighting and material effects require Forward+.
- **Watch** · [Double Trouble, a 22-second city short](dist/GasCity-Double-Trouble-1080p.mp4) · [Heartbreaker’s aviators and boots](dist/GasCity-Heartbreaker-1080p.mp4) · [Overheard, three conversations](dist/GasCity-Overheard-1080p.mp4) · [Battle of the Buns, full first mission](dist/GasCity-OpenCity-Battle-of-the-Buns.mp4) · [Pedestrian animation study](dist/GasCity-Pedestrians-1080p.mp4)
- **Preview** · [Playable models](dist/GasCity-OpenCity-Players.png) · [Heartbreaker](dist/GasCity-OpenCity-Hearts.png) · [Gallery with radio sample](dist/GasCity-OpenCity-Preview.html) · [Offline gallery and five videos](dist/GasCity-OpenCity-Videos.zip) · [3.3 car to skyscraper walkthrough](dist/GasCity-OpenCity-Walkthrough.mp4)
- **Project** · Edit the current game in this working folder. The [Open City archive](dist/GasCity-OpenCity-Source.zip) predates After Hours. See [credits and sources](assets/ART-CREDITS.txt).
- **Guide** · See [Open City quick start](docs/Afterdark.md) for every lead, counter prices, the tank mission and an Xbox / PlayStation button chart.

The game opens fullscreen. Highlight **Toot-orial**, **Play Story** or **Continue** and press **Enter / A / Cross**. Open **Settings** to adjust the display or check your controls. Use **Pause → Soundtrack** for music and voice levels. One save ties together 29 jobs, including the eight Afterdark challenges and four After Hours stories.

### New in 3.4

- **Meet the locals.** The character picker shows both in-game models. The Finger has a new face, hairline and side part. The character you select keeps their appearance in a vehicle, including their shirt and glasses. Pedestrians have new hair, hands, clothes, idle gestures and running strides.
- **Watch a report unfold.** When a witness spots trouble, look for a phone. Air Police dispatches cars from the nearest available station by road. The 14 stations have working garage doors. Officers can lose sight of you en route, search the reported area and head back toward a station when the search ends.
- **Listen around town.** On the street, at a counter or in a chase, listen for locals and officers responding to the action. There are 482 distinct lines in the new library and 2,692 recorded takes across the synthetic cast. The game plays those takes locally. Voices and music have separate controls.
- **Look north.** The two cooling towers of Gas City Nuclear vent green gas offshore beyond North Pier when the plant is running. For a closer look, find the ferry to the turbine hall. City road markings, signs and storefront displays now draw sooner as you approach.

In **Battle of the Buns**, follow Heartbreaker from the title screen through her first win. This continuous recording uses automated controls and the in-game audio mix. Nine chapters let you jump to the gates, the duet or the final performance. **Double Trouble** is a staged short made in Godot with the game models, dialogue and radio music. **Overheard** puts six of the residents in close-up. The two shorts include English caption tracks. The clips use fixed recording rates. See [play checks](docs/OpenCityChecks.md) for live frame times.

### Starting a story

Pick **The Finger** or **Heartbreaker** when you start a story. Your choice carries through saves, driving, interiors and wardrobe changes. Continue keeps an older story’s original character. You can cancel at the character screen before replacing a career.

- **Ride a skyscraper elevator.** Enter a tower on foot in free roam. Press **V / D-pad Up** to see the floors. Select one with the arrows or left stick, then press **Enter / Cross**. Try **End** to jump to the top of the list. At a window use **E / Triangle** to take in the view. Return to **G** for the street.
- **Follow the weather.** Try **Shift + R** or **D-pad Up** in Photo Mode. Stop at **Auto** to let the island choose what happens next. Look for reflections on wet roads after the rain ends.
- **Watch the doors.** Stop beside a car and press **E / Triangle**. On foot, walk toward an entrance. The player now steps through it, and the camera follows the return to the sidewalk.

### Exploring Open City

Walk into any building lot in free roam, including homes and skyscrapers. Open **M / D-pad Up** and select **Stores** to pin a business or **City** for landmarks. Try Flatulent Records, The Wind Breaker or a free ferry from North Pier to the power plant. The ferry gates take you directly into the halls.

There are 115 single-location businesses plus 14 Taco Huts, 18 Slider Palaces and three Pizza Butts. Look for the rooftop slider in Port Puff, Windward Heights and Belcher Bay. Select **Nearest Slider Palace** on the map for directions to the curb. Try Whiff & Chips for battered cod, Blame the Dog for pet supplies, or Passed Tense for a grammar lesson. The 25 food carts also have distinct menus. The other doors lead to homes, offices and civic spaces. Some interiors share furnishings.

The island has 2,160 entrances across 88 downtown buildings, 2,054 outlying lots and 18 landmark doors. Elevators serve 1,887 buildings, including all 542 towers. The 10,511 upper floors use 24 room types. Floor plans, furnishings, artwork and finishes vary by address. The game creates rooms as needed and reuses a limited pool of interior objects.

See [the test route](docs/OpenCityChecks.md). Run **Test-GasCity.ps1 -Suite open_city,directory,roadside,lifts,boarding,thresholds,weather,rush** for coverage of street access, room layouts, elevators, car and building transitions, weather and player selection.

### Your first night on the island

1. Use **Tab / Back** to choose a job. Start with the fair, ride the train, infiltrate the skyscraper or take Barry for a ride in a police cruiser. **Switch job** lets you put your current job on hold at its last checkpoint.
2. Open **M / D-pad Up**. Use **Q and E / L1 and R1** to switch between Jobs, Stores and City. Set GPS with **Enter / Cross**, clear it with **Delete / Triangle**, or open the full directory with **F / Square**. Click a street to preview the route. Double-click or press **Enter / Cross** to set your destination.
3. In City, choose **Home** for the house at 6 Breezy Pines. Try the record collection, change clothes or sleep through the day. Look for food carts in Stores. A $4 snack replenishes 60 gas with **Q / Square**.
4. Ride the elevated rail from the nearest station. Use **E / Triangle** to take the lift, then again to board. Change trains at Junction with **T / Cross**. Outside a job, press **E / Triangle** in transit to get off at the next stop. **G / Circle** returns to street level.
5. Step into the Riverfront fair between jobs. A fart can start a food fight. For a quieter view, find the Ferris wheel, board with **E / Triangle** and tap **C / R3** to change cameras.

### Using the phone

Press **Tab / Back** or choose **Phone** from Pause. Use **Q and E / L1 and R1** for Jobs, Races and Inbox. Scroll with up and down. Press **Enter / Cross** to select a job, move left or right to pick an action and press again to confirm. Buttons accept mouse clicks too.

- Select **Put on hold** on the active job to free roam. Choose **Start now** or **Resume** to jump in, or **Set GPS** to make your own way there. At the marker press **Enter / R3**. Completed jobs offer **Replay**.
- Play the 28 jobs in any order. **The Last Blast** is a race. It counts as one job, just like **Classic Run** with its ten stages. Race **Pier Pressure** at any time. The three clues from **Fart Club**, **Gas Dash** and **Island Drive** give you extra boost at the start.
- Check the count above the job title or select **Dead Air → View unfinished job**. Each job counts once. The studio calls after the last distinct job. Choose **Dead Air** to mix the single and decide who gets the rights. After the credits you can explore or replay any job.
- Older careers keep completed jobs, records and any saved studio take. If jobs are missing, the studio waits for you to finish them before you can resume or replay the finale.
- Open **Inbox** to hear messages. The finale puts your own mix here. Use **M / Triangle** on the phone to browse music. Press **1 / Square** there to use a bean paste packet for up to 40 gas (65 with the Cold Brew Press).

### Fuel up for a job

AirMail shows your current gas next to your cash. Look for **Fill to 65%** on a job card. You can still take the job with an empty tank. Your gas carries over with at least 25 to get you moving. Eat a meal or use a packet with **1 / Square** in AirMail to top up. A regular packet takes you from 25 to 65, and extra gas gives you room to sprint or boost.

| [Gas sprint on the street](docs/campaign/gas-sprint.jpg) | [Preparing for Wind Advisory](docs/campaign/gas-phone.jpg) |
| --- | --- |
| ![Jet burst during a sprint](docs/campaign/gas-sprint.jpg) | ![AirMail shows the gas level and the benefit of fueling up](docs/campaign/gas-phone.jpg) |

The effect changes gradually between 25 and 65 gas.

- **Wind Advisory** gives you 1.15 to 2 seconds to hit the cue. The yellow bar shows the time left.
- **Breaking Wind & Entering** builds pressure up to 24% faster when low. Watch the next fart countdown as you sprint.
- **Pest in Peace** spends 3 gas per blast. The pressure meter fills up to 25% slower when low, but even an empty tank can recharge. In these three jobs you can also press **1 / Square** without opening AirMail.
- **Lunch Rush** speeds up the aiming meter by up to 30%. Below 40 gas, hit the gold zone or use the Gyro Tray. You can retry a short throw at the curb.
- **The three street races** pay back up to 6 gas at straight gates and 14 at corners. Running low cuts that refill by up to 35%. The wet grid still caps starting gas at 66 unless you earned its extra launch.

### How the ending works

**Dead Air** has six endings. Your performance sets the outcome of the broadcast. Your choice of who gets the single decides whose story you see in the *Gas City Gazette*. The studio shows your score before you sign. **Encore** plays the broadcast again. Release another take to change the result.

- **40 points for your career.** The phone shows a clean target on 19 jobs. Finish a race, shift, heist, train ride, fair fight, getaway or movie stunt without a recorded loss. Earn gold on each of the three lunch deliveries, beat Barry without taking a hit, land all seven Gas Dash seats and earn at least silver on Island Drive. Each job contributes its best result once. A replay can turn a missed target into a clean finish. Putting a job on hold preserves its losses.
- **60 points for the studio.** Each hit earns credit. Perfect timing earns extra. Across 48 notes, the hit count is worth 42 points and perfect hits another 18. Easy Beat uses the same scoring.
- **Three performance levels.** After Midnight is below 65, Prime Time starts at 65, and City Legend starts at 88. The game rounds once after adding both parts. Both record deals are available at every level.
- **Older saves.** Only jobs with recorded results count toward the career average. Until you have one, the studio score scales to 100. Your published result stays in Jobs under Dead Air until you release another take. Your single, decals and free refill at the Dutch Oven still work.

### Stores and food

From free roam, open **M / D-pad Up → Stores**. Walk through the front door as it swings open. Use **E / Triangle** at the counter. Select an order with the stick or arrow keys, then pay with **Enter / Cross**.

- **Pizza Butt**, **Slider Palace**, **Taco Hut** and **The Dutch Oven** sell meals and packets. A full refill costs $12. Work a short takeout shift at the counter if you have no cash. For curb service, stop a car near Pizza Butt, Slider Palace or Taco Hut and use **Q / Square**.
- **De-Toot My Suit** and **Stink & Spin** sell hats, shirts and shades. **Pane in the Butt** sells gags. **Toot Class Air** registers racers. Visit **Fartisan Coffee**, **Stink & Spin**, **Silent But Deli** and **Rear Estate** for indoor jobs.

### Permanent gear

Open **M / D-pad Up → Gear** to compare upgrades, see your cash and set GPS to the nearest specialist. Walk to the counter, press **E / Triangle**, then tap **Up** from the first row to jump to the gear. Buy with **Enter / Cross**. Both leads share the purchase and it works automatically, even if you change clothes.

![Setting GPS to the Turbo Treads counter on the Gear tab](docs/campaign/gear.jpg)

| Store | Upgrade | Price | What changes |
| --- | --- | ---: | --- |
| Fartisan Coffee | Cold Brew Press | $525 | Bean paste restores up to 65 gas, including at the fridge. |
| De-Toot My Suit | Turbo Treads | $675 | Each sprint burst costs 3 gas. |
| Silent But Deli | Gyro Tray | $750 | Lunch Rush’s aim meter moves 25% slower and weak throws reach the door. |
| Pane in the Butt | Subwoofer Shorts | $900 | Farts reach 25% farther against pedestrians on foot and pests in the house. |
| Stink & Spin | Carbon Lining | $950 | Pressure builds 30% slower during the burglary. |
| Toot Class Air | Slipstream Valve | $1,350 | Each nitrous tap lasts a quarter second longer for the same gas. |
| Rear Estate | Offshore Stash | $1,450 | You keep 75% of your cash after an arrest, rounded down. |

### The Dutch Oven · Lunch Rush

Start **Pass the Gas** or any of the three deliveries from the phone or the counter at The Dutch Oven. The restaurant slogan is “Hot meals · Served under the covers.”

1. **Fondue or Die → Cut the Cheese.** Tap **F / R1** to fart under the pot. Each blast adds 38 points of heat. Aim for at least 50 at delivery. Over 100 and the lid blows off.
2. **Hush Puppies → Silent But Deli.** The baby carrots are asleep. Get below 19 mph **before** the last 46 yards. No horn or boost until the handoff. If you make a racket, wait for quiet.
3. **The Comforter → The Windy Inn.** Honk with **H / L3** to call in a noise complaint on yourself. Lose the patrols, then launch the chili.

Stop the Fart Cart in the gold circle. Aim for the gold on the moving meter and press **G / L1** to deliver. A clean run and a bullseye earn a star. Earn all three for **Fart à la Carte**. Try it on a car in **Garage → Stickers**.

#### Pass the Gas · Kitchen Shift

Pick **Pass the Gas** and start with **Space / Cross**. Get 24 pots through breakfast, lunch and dinner. Listen for bubbling, then watch for **VENT!**

| Pot | Keyboard | PlayStation | Xbox |
|---|---|---|---|
| Pinto, left | A | L1 | LB |
| Lima, middle | S | Cross | A |
| Chili, right | D | R1 | RB |

You can also click the pot. Vent in the green to keep your streak or wait for the gold band to earn 50 more points. An early tap breaks your streak. Three blown lids cost you the shift. The first win pays $300. Your first shift with no spills or early taps pays another $200. Your best score lives in `lunch-rush.cfg` alongside your delivery records. **Space / Options** pauses, **Esc / Circle** returns to the order pad.

### Fight school and police chases

- **Learn upstairs.** Select **Fart Club** from your phone. Press **Enter / Cross** for the bell. Land two hits with **X / R2**, then **F / R1** for a finisher. Against Anita Breeze, guard with **Z / L2**, release after contact and swing to counter. Beat the Wind Bag for the Wind Champ sticker.
- **Street fights.** With empty hands, face someone nearby and tap **X / R2**. If a wallet drops, **E / Triangle** takes the money. Nearby civilians can report you.
- **Your blue BEAN-01.** Get in with **E / Triangle**. Entering your car never adds heat or earns theft points, even if you repaint it. The wedding getaway starts when you drive away.
- **Start a chase.** Try taking a slow or stopped traffic car with **E / Triangle**. Already in a car in free roam? Hold **H / L3** to call in a complaint on yourself.
- **Steal a cruiser.** The City map shows four Air Police bays. Use **E / Triangle** beside a car and **H / L3** for its siren. At close range on foot, **F / R1** can leave one officer gasping while you make a break for it.
- **Survive a major crash.** Watch for slow motion, smoke and flames. If the car catches fire, use **E / Triangle** before the countdown runs out. A failed escape can send you back to a checkpoint.
- **Patrol driving.** Cruisers slow down for corners and leave braking room behind you. Wet streets reduce their turning grip and extend their stopping distance.
- **Escape.** The rating goes up to five burritos. Hold **T / R3** to look back. Break sight around corners and drive outside the search radius. Stay clear as the burritos drop off. If arrested, you lose your cash unless you own the Offshore Stash.

Use the PlayStation columns below for DualSense or DualShock. On Xbox, Cross is A, Circle is B, Square is X, Triangle is Y, R1/L1 are RB/LB and R2/L2 are RT/LT. R3 and L3 mean pressing the sticks in.

### Gas Tax

Pick **Gas Tax** on the phone. PU Pay has mailed everyone on the island a bill for the same fart. Find the recording that proves it. This six-part story has its own checkpoint in `gas-tax.cfg`.

1. Stand beside the meter and press **F** or **R1**. Keep the receipt. It's evidence.
2. Get in Len's gold pickup with **E** or **Triangle**. Accelerate and hold **F** or **R1** through the three tolls.
3. Park at Riverside and get out. Challenge The Belch with **X** or **R2**. Prefer a fart duel? Press **F** or **R1**, then wait for green before each response.
4. Take the tape and lose the patrols. Keep moving while they have eyes on you. Break sight around corners and put some streets between you and the last place they saw you.
5. Drive through the relay circles in order and honk with **H** or **L3**. Park the pickup outside **Port Puff FM**.
6. Leave the truck, find the red button and fart jump with **Space** or **Cross**.

The six first-time payouts total **$2,300**. Replaying a checkpoint preserves the money you've earned. Side jobs, driving routes and city tokens also pay cash. Cash and parts live in `garage.cfg` and carry across jobs.

### Driving, upgrades and trouble

- **Gas works as nitrous.** Accelerate and tap **F** or **R1** for a burst. Hold for more thrust at the cost of gas. The brake or handbrake cuts the boost. At rest you can still fart into the cabin. Coasting with the button released builds a small reserve outside the wedding and tour.
- **Garage** opens with **U** or from Pause. Drag or use the right stick to rotate the preview. Fart Injection improves boost and efficiency. Turbo Beans improves acceleration and top speed. Grip Strip helps with turns and braking. Buns of Steel helps move heavier cars and reduces crash damage. Each kit has three levels.
- **Try the new fleet.** The Whiff GT crossover, Wind Breaker 4×4 with a spare, three-row Cirrus XL, Lil Rip hatch and Haul Ass pickup appear downtown and around the island. The taller vehicles carry more weight into a shove. Wind Breaker and Haul Ass have better traction on loose ground.
- **Boxed in?** Stay on the gas or reverse at low speed to shove a line of vehicles. If there is a wall or pedestrian in the way, stop, lose any heat and use **Toot & Tow** in Pause during free driving.
- **In deep water**, the car loses speed, tips and sinks. Your character returns to dry land or the active story checkpoint. The ocean has rolling swells, smaller wind waves, shoreline foam and reflections. Listen for the change in sound as the car goes under.
- **On foot in Free Roam**, walk up to a local. Swing with **X** or **R2**, guard with **Z** or **L2** and time your counter. Connect twice and use **F** or **R1** for a special. Street fights and serious crashes can draw up to three patrols. Watch the pursuit display for the search and arrest countdowns.

### More ways to play

The title cycles through eight 4K city and car views, starting at East Bank. The artwork fills the display, including 16:10 and ultrawide screens. Gameplay and settings use a 16:9 frame. Pick **Continue** to resume your story. **New Game** asks for confirmation, moves existing campaign checkpoints, garage upgrades, cash, city progress, Lunch Rush stars and Island Drive records into a dated `backup-…` folder in the game's user data directory, then starts Battle of the Buns from the first mic. Music, graphics and photos stay in place. Cancel is the first choice.

Open **Settings → Controls** at the title or during a pause. Use the arrow keys, shoulder buttons or tabs to switch among **On Foot**, **Driving**, **Phone & GPS**, **Around Town** and **Camera**. Each page shows keyboard, Xbox and PlayStation bindings. During regular play **F1** opens the controls and pauses the action. Use the same button to return.

**Try the new cars.** Open the map in Free Roam, pin Riverside Parking and borrow a car. The yellow Vortex V12 and red Jet Stream R are short two-door coupes with fixed rear quarter windows. Look for the high wing on the Vortex or the twin stripes on the Jet Stream. The silver Breeze GT downtown shares the short Jet Stream body and keeps its original handling. The Rust Bucket and The Last Legs have four doors and a much slower start. All four are also around downtown and in the island traffic pool. Nominal top speeds without a boost are 159, 139, 35 and 40 mph respectively. Watch for the new paint finishes and listen to the engines as the revs climb.

**Take a winding route.** Pin Tailwind Drive, Gale Pass, Brass Bend or Crosswind Way on the map. Each links two streets in a different quarter of the island. Follow the paired amber lines. Look for the reflectors in the bends and tire wear across the junctions. Walk up to the shoulder to see individual stones and pitting. The thicker waist on the player's jacket has a matching belt and pockets. Fabric yarns fade at distance to avoid shimmer.

### Windows, brickwork and rain

For a rainy night, drive east to **Riverside Park** in Free Roam. From clear daylight press **N** for night, then **R** for rain. Stop alongside a puddle and press **P** for Photo Mode. Orbit close to the road to see window reflections break up in the ripples. On Apple silicon, High combines screen-space reflections with a simplified model of the surrounding buildings. **F6 during play** toggles the latter. Look for **+ RT** when enabled.

Across the river, 16 palettes pair masonry, metal and glass. Blocks use two brick finishes, stone tile, precast concrete and stucco. Each has a matching normal map. Brick and stone use measured height, roughness and occlusion to pick out joints under angled light. Windows have recessed frames and differently tinted, subtly bowed panes. Large structural details fade between 290 and 733 yards. Close to buildings you can see the rooms, mineral variation, runoff and grime.

### A drive along the river

Put your current job on hold and open destinations with **M** or **D-pad Up**.

1. Pin **Suspension Bridge** and drive east out of downtown. The river cuts across the island through 17 road crossings, including two on the coastal highway. Try **K** at sunset or **N** and **R** together for a rainy night. Follow the quays to find timber landings and moored boats.
2. Choose **Riverside Parking** to follow the new turning lanes into the park district. Either entrance leads to a row of spaces on each side. Five cars are available to borrow. Walk west into **Riverside Park** for the bandstand, flower beds, fountain and river walk. The park waypoint takes you to the west gate.
3. Select **Port Puff Summit** for the highest of five hills. The road climbs 40 yards. Try coasting back downhill. The suspension, camera, tire marks and even the player's footsteps follow the grade.

Use headphones to hear traffic pass, the two thumps as the axles cross a bridge joint, changing tire noise, birds near the park and the current under the bridge. Sedans and wagons mix separate idle, engine and intake sounds as you accelerate. The [motor and street sound generator](docs/motor-studio.cjs) produces 36 original clips for this build.

### Test drive

In free roam, take a car. Try clipping a beach umbrella. It tumbles away while the car keeps moving. Bins, signs, newspaper racks and benches also come loose, with heavier objects taking a harder hit. Buildings stay solid. Listen for the difference between fabric, metal and wood. The game places each impact sound at the contact point and varies it with speed.

A glancing scrape can strip paint. A hard hit can buckle a hood, drop a bumper, crack glass or break a lamp. Watch for flying lens chips, a missing headlight beam at night and steam from a damaged radiator. Choose **M → City → Repair bay** for directions to **Dent and Denial** and press **G** at the bay to repair your car.

Cars react to how fast they close on each other in the direction of the hit. A hard side impact can start a barrel roll. An end-on hit can pitch the other car over its hood. Wagons take more force to overturn. Rolling cars bounce, skid and settle upright. Their collision footprint stays on the road during a roll.

Pedestrians watch for cars approaching their path, including reversing cars. They can flinch, scream and scramble for a clear escape route. The driver brakes automatically at walking speed. Faster hits can stagger, knock down or tumble pedestrians, leaving blood on clothing and the road. Rain washes it away faster. Press **F7** to toggle blood for the session. Pedestrians recover when clear, taking longer after harder hits. Hitting them earns no points. Waiting taxi passengers remain protected.

### A closer look

In Metal HD 2 the light moves across the skin when a character smiles, blinks or speaks. Look for the changing shadows at the corners of the mouth and under the lower lids. The leads have newly shaped jawlines, adjusted smiles and a closer fit around the eyes. The Finger also has a new swept hairline.

On Metal, close brickwork shows shadow inside the joints and a raised edge around window frames. Small stones and pits in the asphalt continue through worn road markings. Street signs, shop names and speech captions use distance fields to keep their edges clear. Menu and HUD text render independently of 3D resolution.

Move the **mouse** or use the **right stick** to look around. Walking follows the camera. Steering stays independent of it. **Middle-click** or tap **R3** to center the view behind you. The chase camera also swings back if you keep driving after you stop looking around.

The game hides the pointer during free look, including inside buildings, on the metro and on the Ferris wheel. Press **Esc** on the street to pause and get the pointer back. The phone, map, menus and screenshot notes also release it. Hold the **right mouse button** to aim an equipped gag.

The city uses 4K color and normal maps for two types of asphalt, two brick finishes, concrete tile, gravel concrete and sand. Their 2K height and packed ambient occlusion, roughness and metalness maps add surface detail. The other Poly Haven surface textures use 2K maps. Clothing mixes linen, wool herringbone, ribbed corduroy, denim and leather. Asphalt patches, sand, masonry and shop windows vary by location. Each vehicle has its own finish and road grime. Try **K** for sunset and **R** for rain to see the changing light from the 4K HDR skies.

The 13 adult head meshes include the original lead, The Finger, Heartbreaker and ten locals. Blender calculates where light reaches the skin and where it passes through thinner areas such as the ears. Metal combines this information with separate skin color, relief and shine maps. Look for eyelids following the eyes during blinks, shifting brows and cheeks, the jaw opening when someone startles, and the change in sheen during rain. The player’s swept haircut follows the scalp and tapers into short hairs at the temples and neck. Nearby characters also have individual brow hairs, lashes and layered locks. Loose hair and ponytails respond to the wind, turning and walking through a damped spring. Hair inside a vehicle is sheltered. The [portrait build notes](docs/portraits/README.md) explain how the assets were prepared.

Press **P** for Photo Mode. On foot, use **C / Triangle** for a close portrait. Cycle five expressions with **Q / E** or **D-pad Left / Right**. A close, narrow camera places distant scenery slightly out of focus. The skyline mixes setbacks, service towers and roof terraces. Look through shop and office windows to see rooms that change with your viewing angle. Distant window scenes use simulated depth. Ride the elevator for a walkable room and a view from that floor. Look for playable interiors on the map. Palms, street trees, flowering shrubs and dune grass use new leaf textures. At street level, look for tire paths, road patches, ironwork and scuffs along curbs.

The amber diamond fades in as you approach a side activity. Its keyboard or controller prompt appears when you get close enough to interact. The prompts clear when you open Photo Mode.

## Island Drive

Select **Island Drive** on the phone. Start at East Point Light and keep the ocean on your right. Tap **H / L3** to ask coastal traffic for room. Hold **F / R1** on the straights. You get three refills, one at each intermediate split. Cars signal before merging back.

Beat **5:00** for bronze, **4:00** for silver or **3:10** for gold. After the first finish, each split compares you to the same point on your best complete lap. Look for **I Lapped My Own Fart** in Garage → Stickers. Use the results screen for another attempt.

In Free Roam, try a short honk near a passing boat. Watch the funnel and listen for the answer. Give the crew 18 seconds between requests. The boats follow offshore routes and are scenery.

The island covers about 0.69 square miles. The 5,195-yard coastal road links the lighthouse, beach, yacht anchorage and offshore wind farm. **M** opens the island chart and destination list. Click a street, choose a coastal stop or select **Gas City centre** to head back to the original neighbourhood. Clear a waypoint to see the lap route again. On the phone choose **Put on hold** to explore between jobs.

The outskirts include 220 houses across Breezy Pines, Palm Court, Windbreak Park and Turtle Cove. The city has 381 commercial courtyards with loading docks, galleries and brick arcades. Upper floors feature awnings, fire escapes, ledges, window units and balconies. Most buildings are scenery. The map lists the player’s home and the businesses you can visit.

A pool of 36 outer-district walkers and 46 vehicles serves the active area. Seven vehicles circulate locally, sixteen travel through the district and 23 occupy parking spaces. The city retains nearby walkers and cars around corners. Distant actors can be reused as you travel.

### Mac graphics and performance

Press **I** anywhere or **F3** during play to see the renderer, driver, GPU and frame time while you play. Look for **Forward+ / METAL** on Apple silicon. A Compatibility readout means the game is using the lighter renderer. Use **Q** on the title screen to switch between the two Forward+ presets. Your selection is saved separately from your game.

| Setting | High | Balanced |
|---|---|---|
| 3D ceiling | Native resolution, 4× MSAA and FXAA | 78% per axis with FSR upscaling and FXAA |
| Anisotropic filtering | 16× | 4× |
| Sun shadows | 8192² atlas, four cascades to 157 yd | 2048² atlas, two cascades to 50 yd |
| Ambient occlusion | High at full resolution, with screen-space indirect light | Low at half resolution |
| Atmosphere | Volumetric fog | Distance haze |
| Rain | Screen-space and world-space reflections | Reflections in the road material |

For the most detail on buildings and roads, open **Settings → Performance**, set **Graphics** to **High** and **3D Quality** to **Fixed**. High keeps more of the texture visible when looking along a road or past a row of shops. At native resolution it also selects slightly finer mip levels. Check for **3D 100%** on the live overlay.

The same menu lets you change the frame limit (Display, 60, 90, 120 or 30), toggle the live overlay, or **Find Slowest** in your local frame history. Match the same part of the drive and the same weather across sessions.

On Forward+, **Auto** reduces 3D resolution in steps after sustained misses. If High reaches 60% resolution and the game is still severely behind, it temporarily lightens the lighting workload. It takes at least 20 steady seconds to step the resolution up, with a longer wait to restore full lighting. The target is 60 FPS unless the cap or display rate is lower. **Fixed** keeps the preset resolution and lighting. The statistics overlay shows p95, the frame time that 95% of samples came in under.

The game renders several views behind the loading screen once per launch to warm up shaders. The city stays loaded. Moving traffic and pedestrians use fixed pools. The game looks ahead along your direction of travel, including in reverse, to stage vehicles outside the camera view. Spray, tracks, debris, impact sparks and gas have fixed limits. The minimap reuses a larger cached street map while you drive.

**Save Snapshot** in Settings → Performance saves the displayed history to a dated `performance-….csv` file in the game’s data folder. Choose **Show in Folder** to locate it. In the current drive, the chart holds 300 samples, roughly the last ten minutes. Use left and right to move by one sample, or **Page Up / Page Down** and **L1 / R1** to move by about 30 seconds. A marker shows the five-minute point when it falls inside the graph. The offline guide can open these files.

For longer sessions, the game keeps up to 120 local samples in `user://performance-history.csv` at roughly ten-second intervals, more often for slow frames. On Mac, look in `~/Library/Application Support/Godot/app_userdata/Gas City/`. The file includes frame time, render scale, object and memory counts, weather and draw load. No uploads. Copy the file before starting another run if you want to compare sessions.

**F6 during play** toggles world-space ray tracing for the current session. High starts with it enabled. Balanced starts with it disabled. Compatibility also supports the shader rays and defaults to on. The UI marks active tracing with **+ RT**. The shader traverses an island grid, tests rays against simplified building volumes and shades the facades it hits, including buildings outside the camera view. Cars, glass, wet roads, the river and the ocean use these reflections. The outdoor ground also tests sun visibility. Nearby Forward+ shadows come from the geometry of the scene.

Ray traversal runs in ordinary GPU shaders. The game does not use Metal hardware ray queries or full-scene path tracing. Reflected architecture is simplified. Moving vehicles and people are absent from the world-space proxy grid. Water also uses a separate approximation of the player’s car. In rain the Forward+ High preset can also reflect visible geometry through screen-space reflections. See [Godot RenderingDevice feature support](https://docs.godotengine.org/en/stable/classes/class_renderingdevice.html#enum-renderingdevice-features).

The interface stays at display resolution. On the title screen, **B** switches to the [white bikini artwork](docs/cast/title-art.md) and holds it. Press **B** again to restart the slideshow. The change only applies to the title screen.

**Shift+B** on the title screen runs a short trip down Gust Avenue in daylight, at sunset and in night rain. It leaves your campaign untouched. **O** reveals the saved report. **Enter** returns to the menu. Use **Esc** to cancel. Compare the presets at the same window size and watch the 95th percentile frame time as well as average FPS.

### Play Tour · Battle of the Buns

Len and Flo are offering a record deal to the best fart in Gas City. You brought two instruments. One came with the car.

A fresh tour opens with a short camera move. Start walking to skip it. Resuming a checkpoint takes you straight to the saved stage.

1. Walk toward the microphone with W and press F inside the ring.
2. Turn back to the blue car with the boombox. Press E to get in.
3. Drive straight up the boulevard. Press F just before each of the three neon gates. Miss one? Reverse with S and fart in the gate. Each gate counts once.
4. Brake with Space and come to a stop in the ring by the final stage.
5. Listen to each of the two phrases and play it back with H for horn and F for fart. Mistakes replay the tune with a visual hint.
6. Get out with E. Walk to the mic. Fart three times to inflate Barry the Bean. Use Space to fart jump when he’s full.

After the results screen, hop in a car and tune in to 97.3 FM with J to hear your debut single. **Resume** on the phone picks up from the last stage. **Esc → Retry Stage** resets that stage. Completion clears only the tour checkpoint.

### Gas Dash

Start the 109-yard race with W or push the left stick forward. Steer with A and D or the left stick. Press Space or Cross on the turquoise launch strips to fart jump through seven golden toilet seats. Missing a seat adds two seconds. Retry on the results screen or from the pause menu.

### Exploring between jobs

- **Free Roam** begins when you finish or hold a job. Try a fart jump at a bus stop, follow up with a honk, or visit the pink comedy club marker. Pedestrians react differently to a repeat performance.
- **Classic Run** keeps the original ten missions and side quests available.
- Select **Till Death Do Us Fart** on the phone. Jules wants to escape her televised wedding. The mic is live and you just ate a gallon of bean dip.

### Side story tips

Walk up the pink aisle with W and fart in the gold ring with F. Head back to the decorated blue car with S and press E to get in. Steer with A and D. Use Space to brake hard or hold Space while steering to turn sharply. H clears a blocked lane. F gives a moving getaway car a short boost.

Follow the gold arrow and minimap. Copy Dev’s horn and fart patterns. Fog up the three cameras on foot in any order. Keep the cake balanced for a bonus, or stop and fart to inflate a lost layer. Catch the three bunches of flowers by standing in the rings when they land. The night race starts once the car moves. Cross a gate during a fart boost for two extra seconds. At the garage, lose the patrol and park before choosing an ending.

**Esc → Retry Stage** restores your last checkpoint. **Title Screen** leaves the run. **Continue** picks up at the start of the last stage you reached. **Restart** asks before replacing that checkpoint. Finishing the story unlocks a sticker and returns you to Free Roam.

Use the mouse wheel to adjust camera distance and V to toggle the wide view. The pause menu remembers your music preference.

## Controls

| Action | Keyboard | PlayStation controller |
|---|---|---|
| Move on foot / steer in a car | WASD / A and D | Left stick |
| Look around on foot or in a car | Move mouse | Right stick |
| Center the camera | Middle click | Tap R3 |
| Look behind the car | Hold T | Hold R3 |
| Gas sprint | Hold Shift while moving | Hold L3 while moving |
| Fart jump on foot (16% gas) / handbrake in a car | Space | Cross |
| Horn / hold in Free Roam to start a chase | H | L3 |
| Toggle car radio | J | Cycle to Off |
| Previous / next station | [ / ] | D-pad Left / Right |
| Adjust gameplay camera distance | Mouse wheel | — |
| Toggle sunset | K | — |
| Accelerate / brake or reverse | W / S | R2 / L2 |
| Enter or exit car | E | Triangle |
| Fart / Hot Box / hold for nitrous | F | R1 |
| Swing / guard on foot | X / Z | R2 / L2 |
| Garage | U | Options → Garage |
| Curb refill at Pizza Butt, Taco Hut or Slider Palace | Q | Square |
| Toggle car windows | C | Circle |
| Phone | Tab | Back button as mapped by Godot |
| Controls | Shift+F1 with developer notes enabled, otherwise F1 | Pause → Settings |
| Screenshot and development note | F1 or ⌘⇧N on the project Mac | |
| Visit a store | Walk in, E at register | Walk in, Triangle at register |
| Food cart or fair snack | Q | Square |
| Metro lift, board or request stop | E | Triangle |
| Ferris wheel camera | C | R3 |
| Switch gag on foot | J | D-pad Left / Right |
| Use gag / focus | X / Z | R2 / L2 |
| Paste / music in the phone | 1 / M | Square / Triangle |
| Read a notice, inspect a landmark, or talk on foot | G | L1 |
| Open Destinations | M | D-pad Up |
| Open or close Photo Mode | P | D-pad Down |
| Portrait on foot / change expression | C / Q and E | Triangle / D-pad Left and Right |
| Photo guides | H | R3 |
| Photo rain / lighting | R / K and N | L1 / R1 |
| Pose both players on foot | B | L3 |
| Change pose | Q / E | D-pad Left / Right |
| Toggle clouds in a paired portrait | F | Share |
| Take photo | Return / F12 | Cross |
| Pan / orbit in Photo Mode | WASD / arrow keys | Left / right stick |
| Zoom / cycle lenses in Photo Mode | Page Up or Down / L | L2 or R2 / Square |
| Toggle close chase / wide city camera | V | — |
| Toggle rain | R | — |
| Toggle day / night | N | — |
| Pause | Esc | Options |
| Switch fullscreen / windowed | Esc → Settings → Display | Options → Settings → Display |
| Toggle blood effects | F7 | — |
| Cycle bumper stickers | B | — |
| Choose an unlocked bumper sticker | Shift+B | — |

## Classic Run

Fart near three different people, then get in your blue car near the start. Stop in the [Dutch Oven pickup ring](docs/graphics/3.8.32/pickup.md) beside the fountain, passenger door facing the curb. Wait for the passenger to board, then fart. Drive while the cabin meter is above 12% for three seconds, and use the streets to break the patrol's line of sight. Vent before the cabin reaches 100% if you need to keep your passenger. To start **Crave Crate Express**, pull up to the curb at Slider Palace and press **Q** (Xbox **X** or PlayStation **Square**) from the car. This starts the timer even with a full tank and full pockets. No purchase is needed. Follow the on-screen arrow to each stop and drive through the marker. Completing it unlocks the Freight District Run, a pedestrian challenge around the downtown marker, and a five-stop crosstown route. Then survey the three gardens on foot, refill for the timed Night Shift, and lose the patrol before parking inside the garage marker. Timed routes can be retried by refilling after the timer expires.

## Explore Gas City

For activities such as Air Inspection and Photo Tour, open the map with **M** and the full directory with **F**.

In Free Roam, open the map with **M / D-pad Up**. Open the directory with **F / Square**, select a delivery replay and refill at a Slider Palace to start the timer.

Three public gardens break up the grid. Find five city tokens for bonus points, and use the minimap to locate Slider Palaces, mission checkpoints, and the patrol. Press N while playing to switch the lighting and use headlights at night. The streets have circulating traffic, and traffic sounds change with vehicle speed and distance.

Select **Last Breeze Overlook** in the M menu for a view from the southwest corner. Press G at the viewing-permit board or at the brass viewer. The viewer opens a telephoto view that you can capture with F12.

In free roam, choose **Air inspection** in the map and refill by car at Slider Palace to start the repeatable Department of Air inspection. Visit each marked stop and toot on foot to file a sample.

At night, selected streetlights illuminate the road. Gas plumes drift and dissipate. Passing traffic pulls plumes along and disperses them faster, while buildings shelter plumes from vehicle airflow. Local headlines appear as you advance through the campaign.

Visit the open-air Museum of Bad Science one block east of the spawn area. The gold ring on the minimap marks the entrance. Press G on foot at the tour sign, then at each of the three exhibits. Your first completed tour earns 900 points.

After the tour, select Museum Loan Forms in the M menu. The waypoint follows your progress as you collect three forms around town and return to the museum for 850 points. Collected forms carry over between sessions.

At Suspicious Freight, read each manifest and flag the contradiction. Complete the follow-up audit and stamp your certificate at the desk to unlock the Silence Audit. Return to the roadside marker, read three sound reports, and flag the falsely declared shipment for 1,000 points.

The amber square on the minimap marks the Exhausted Auto slalom in the freight district. Stop at the start marker and press G from inside a car. Clear four gates before the 36-second limit. Dry and wet records are saved separately. Setting or beating a record earns 1,100 points. Set the weather before starting a run.

Look for amber dots at the three public gardens. Press G on foot beside each noticeboard to collect the council minutes. Filing all three earns 1,450 points in total.

The pink ring on the minimap marks Silent But Deadly. Walk up to the microphone and press G for each setup. Wait for the punch line or tap G again to hear it sooner. You can replay the opening set from the entrance bill. Finishing the opening set earns 750 points. Afterward, press G at the entrance bill to choose any follow-up set. Finish the current set at the mic before switching.

Press R for rain. Wet asphalt darkens and develops rippling puddles. Braking and steering are less responsive on wet roads. Press R again to return to dry conditions.

The blue ring marks the Air Miles pickup. Stop in a car and press G, then stop and press G again at the drop-off. Six fares rotate, including passengers headed to the Museum of Bad Science and driving school. Choose **Air Miles Dispatch** in the M menu to request a specific passenger or check your best fare on each route. Crashes and toots cost passenger patience. The more time remains, the higher your fare. Completing all six routes earns a one-time 700-point bonus.

Find the lime ring on the minimap for Late Again Courier. Press G on foot at each bus shelter to deliver the timetable. You have 38 seconds after pickup, and faster runs score more.

Set a dry or wet courier time to unlock Return to Sender. Select it in the M menu and press G at Last Stop to pick up a formal complaint. You have 34 seconds to get it countersigned at Breeze Exchange and file it at Bean Street.

The pale teal ring marks the Municipal Breeze sculpture. Press G on foot at the three viewing points to read the city's commentary and earn a one-time 650-point bonus.

Press M to open the destination list. Pick a landmark to place a pink waypoint on the minimap. The list pauses gameplay and can be closed with M or Esc.

City Tokens, Local Reviews, and Council Minutes show how many you have found. Select an unfinished collection to pin the nearest remaining item.

Walk up to a storefront marked **Notice [G]** and press G to read the shop's full window notice. Choose **Window Shopper** in the M menu to pin the nearest unread business. Reading all 14 earns a 500-point completion bonus and unlocks the **I Read the Fine Print** bumper sticker. The scrapbook in the M menu lets you reread a collected notice or pin its shop.

On foot, press G in front of a red Evening Draft newspaper rack to read its story. Collect 12 and 16 issues to unlock bumper stickers, then collect all 20 for a 1,200-point final issue bonus. Select The Evening Draft in the M menu to track the nearest unread edition. Your collection carries over between sessions.

Each car retains up to three areas of damage for the current game. Choose Dent and Denial in the M menu, stop your car at the bay, and press G for a repair. Press L in a sedan at the bay to cycle its paint style. The chosen style is saved for that car.

Repair a repainted sedan at Dent and Denial to pass a cosmetic inspection worth 450 points. If you repair the sedan first, press G again after repainting it during the same session.

Small orange dots mark drive-throughs. Stop in the marked lane and press G to refill and get a receipt. The first order at each location earns 125 points. Choose Drive-Through Receipts in the M menu to pin the nearest unvisited stop. Collect all eight to unlock the Slider Miles Gold bumper sticker.

Press **J** from inside a car to turn the radio on or off. Tune to **97.3 The Draft** with **[** and **]** for call-ins, parody ads and announcements.

Finding a shop notice adds that business's commercial to the Window Shopper segment on 97.3 The Draft.

Press H in a car to honk. Nearby people and drivers in front of you can reply.

Collected tokens, first-time side activity rewards, and completed rides are remembered between launches. Classic Run and Free Roam start each session with a fresh score. Tour and Side Story store the stage, score and fart count separately in `battle-of-the-buns.cfg` and `till-death-do-us-fart.cfg`. Race records live in `gas-dash.cfg`.

Press P for photo mode. Use the arrow keys to orbit and change height, Page Up or Page Down to zoom, and F12 to capture. Press P or Esc to return. Photos are stored under the game’s user data directory in the photos folder.

Select Photo Tour in the M menu to find each landmark, then center it in photo mode and press F12. The first three shots earn 1,200 points. For the ninth shot, Rain Reserve Skyline, enter photo mode at the waypoint to start with a raised camera and wide lens. Frame the rooftop tank for 600 points.

## Music, handling and graphics

### Toot Booth

Visit **Settings → Toot Booth** for 40 fart sounds across four banks. Pick a pad with **1–0** or the D-pad and Cross. Switch banks with **Q / E** or **L1 / R1**. Use **Build** (R / Square) and **Play** (P / Triangle) to put together a loop. **Use on foot** sets your regular fart. Jumps, boosts and duels have their own sounds.

Saved favorites and loops keep their pad assignments. Sprinting cycles through five quieter short bursts, separate from the regular shuffle. The musical pads **Low C** and **The March** and the studio song samples keep their original tuning.

Run `node docs/build-booth.cjs` to create the [offline Toot Booth](dist/GasCity-Toot-Booth.html) from the same sound bank. The game reads the edited PCM from `assets/raspberries.wav` using the frame offsets in `scripts/raspberry_bank.gd`. The old synthesis tool writes only to `.build-tools/legacy-raspberries`.

### Take a sound check

Cycle stations with the bracket keys or D-pad left and right. **97.3 The Draft** carries local news, ads, story updates and your debut single. **91.6 Low End** plays funk, **102.7 Passing Lane** plays Zane Little and **94.4 Night Wind** plays synth and electronic tracks. Try **90.3 The Sniff** for noir, **98.9 Gas House** for EDM and **107.7 The Pit** for heavy rock. **J** toggles reception. A pending debut takes priority on 97.3.

Every ordinary car pickup starts the radio. Your first ride opens with **97.3 The Draft**. Two shuffled music stations follow before the next talk ride. Use **[ / ]** or **D-pad Left / Right** to change stations. Press **J** to toggle the radio for this ride. A track you choose on your phone takes priority on the next drive. Getting out advances the walking music, including after a short trip. Races, police searches and story performances keep their special cues.

**The Butt Dial**, **Rear End Radio**, **Gas City Sports**, **Ask Doctor Wind**, **Buy Local** and **The Night Shift** rotate through 36 sketches and spots. Four call-ins have three endings each. Eight extra reports follow local events, the weather and your jobs. Use **Settings → Audio → FM Captions** for dialogue and sound cues. [Watch a call-in](dist/Gas%20City%20-%20After%20Hours/The%20Draft%2097.3.mp4).

The record collection spans 242 tracks and over 12½ hours of music, with 20 music stations alongside The Draft. The phone's music browser lists tracks and artists. Recorded announcer cues play at the start of races and in Fart Club. The story cast uses offline Kokoro voices. The voice and music levels are independent. Switch FM off and listen as the score changes for walking, driving, night, racing and pursuit. Music settings are available from Pause. See [the music and art credits](assets/ART-CREDITS.txt) for each artist, recording and source.

Walk off the asphalt onto a sidewalk and cross the grass in a garden. Press **R** and try the pavement again. Every footfall follows distance travelled, including the left and right foot animation. Five surfaces each have six scuffs and two landing sounds. Press **Space** to hear the difference between a stride and a landing.

### Try the handling

Hold **Shift / L3** while moving on foot to sprint. Each fart buys 0.85 seconds of extra speed and costs 5 gas (3 with Turbo Treads). The HUD reads **JET** during a burst. You can still use **F** or jump. Sprinting breaks the Quiet Park test. Gas Dash keeps its own race pace.

When the tank runs low you can still jog. Release sprint and after two seconds you’ll start recovering up to 16 gas, enough for a jump. Use a paste packet for a quicker refill.

Sprint with **Shift**, let go of the keys and watch your stopping distance. A fart jump carries your momentum into the air. Try stopping or steering on a rainy street. Cars lose grip earlier in the wet. On a dry corner, tap **Space** as you steer and release it to recover from a slide. Watch for suspension travel, rubber marks, tire spray, and Len’s cup leaving the roof on the first boost.

The driving model uses planar collision checks with steering, grip, weight transfer and spring motion. A collision can push, spin or overturn a parked car. A story checkpoint restart puts the mission car back in position. Detached props use gravity, friction and bounce. Gas clouds rise and drift as passing cars pull them along.

### Take a closer look

Check the woven jackets and the polished paint beside the stage. On the next block look for glass storefronts with rooms behind them, weathering around the curb, worn road markings and moving leaves. Reflected windows and highlights shift as you circle the car.

Try **K** at sunset, **N** at night, and **R** for rain. In free roam, press **V** to change the follow camera. Use the mouse wheel to zoom. Press **P** for a clear shot without the dashboard.

The Compatibility renderer combines projected building shadows with short screen-space contact rays and articulated character shadows. Cars and pedestrians use lighter meshes or simpler shadows at distance. The wet-road pass uses visible scenery, so a reflection can fade when its source moves out of view. Window size and GPU affect rendering speed.

## Edit and export

Open **project.godot** in standard Godot **4.7.2** and press F5. In this workspace **Start-GasCity.ps1** opens the local copy of the standard editor. On another machine, install standard Godot and pass the editor path with **-GodotExe**. The active game uses GDScript and needs no .NET SDK.

### Developer notes

Run the Metal app from this project’s `dist` folder or use the source launcher. Once the title menu appears, press **F1** (or **fn+F1** if your Mac controls brightness) or **⌘⇧N** to pause and attach the current frame. **Shift+F1** opens Controls in the street. Outside the project, distributed apps use **F1** for Controls.

Type the change you want. Press **Return** to save locally, or press **⌘Return** or select **Save & Copy Prompt** to also copy a request for Codex. Paste it into this project’s chat and send it to request processing. The button copies a short instruction. The screenshot and note remain on disk. **Esc** discards the draft.

Each report creates a matching timestamped PNG and JSON in `.devnotes/`. The JSON records the scene, player coordinates, UTC time and up to 12 recent errors. Both files stay local and Git ignores them. **The original note text goes into the fix commit message**, so avoid secrets. Send queues the note locally. Chat receives no automatic notification.

When ready, open this folder in Claude Code and run **`/process-notes`**, or ask Codex to **process new notes**. Both use the [same instructions](.claude/commands/process-notes.md) and need Git, Node.js and an agent that can view images. The agent inspects each frame, fixes and tests the issue, then makes one commit per note. The JSON records the summary and commit hash. To undo a fix, use `git revert <commit>`. The note stays processed.

If processing stops mid-fix, resume it in the same session. A later run can recover a completed commit from its note ID. Use `node tools/devnotes.cjs retry <id>` only for an abandoned claim with no pending edits. If the helper itself was killed while holding `.devnotes/.lock`, verify it has stopped before removing that empty directory.

Run `.\Test-GasCity.ps1 -CheckDevNotes` to test the overlay in a window with disposable saves and notes. Run `node --test tools/devnotes.test.cjs` for queue and commit tests in temporary Git repositories.

### Project files

- **scripts/episodes.gd** defines the job list, finale requirement and rewards. **story_director.gd**, **story_log.gd**, **story_phone.gd** and **station_mail.gd** manage the campaign and its inbox. The save uses `dead-air.cfg` and a previous copy.
- **scripts/street_race.gd** runs the three races. **scripts/septic_tank.gd** and **pier_parts.gd** build North Pier and the offshore power station. **counter_service.gd** and **wardrobe.gd** connect shops with the player.
- **scripts/dutch_oven.gd**, **shop_directory.gd**, **lunch_rush.gd** and **takeout.gd** handle the restaurant, shop locations and deliveries. See [the window display notes](docs/shops/README.md).
- **scripts/kitchen_shift.gd**, **pressure_cooker.gd** and **galley.gd** handle the service clock, pots and stove. Rebuild the bell and kitchen sounds with `node docs/kitchen-sounds.cjs`.
- **scripts/fart_club.gd** uses **wind_boxing.gd** for the rooftop tournament. **street_guide.gd** handles Free Roam prompts and the long horn press.
- **scripts/coast_clock.gd**, **coast_lanes.gd**, **harbor_traffic.gd** and **harbor_echo.gd** run coastal laps, highway traffic, shipping and horn replies.
- **scripts/frame_pacing.gd** and **frame_history.gd** handle automatic quality and session history.
- **scripts/gas_city.gd** handles controls, actors, scoring, pursuit, and Classic Run.
- **scripts/on_air.gd**, **air_stage.gd** and **air_audio.gd** run Battle of the Buns. **gas_dash.gd** runs the arcade race.
- **scripts/wedding.gd** and **wedding_ui.gd** handle shared story progression, music challenges and the side story. **street_banter.gd** manages pedestrian replies.
- **scripts/cartoon_hero.gd**, **citizen_rig.gd**, **character_mesh.gd** and **portrait.gd** assemble the characters and their faces.
- **scripts/seaside.gd**, **boulevard.gd**, **street_shadows.gd** and **street_lens.gdshader** add architecture, lighting and post-processing.
- **scripts/soundtrack.gd** and **scripts/record_crate.gd** mix full songs from the 16-track CC0 library. Credits for each recording are in **assets/ART-CREDITS.txt**. Regenerate shoes with `node docs/music-shoes.cjs`, surf and sinking audio with `node docs/coast-mix.cjs` and the sea spectrum with `node docs/ocean-spectrum.cjs`.
- **scripts/rollovers.gd**, **bodywork.gd**, **lamp_chips.gd** and **radiator_steam.gd** handle vehicle tumbles and visible damage.
- **scripts/street_objects.gd** moves street furniture. **scripts/collision_audio.gd** selects and positions crash sounds.
- **scripts/street_panic.gd**, **pedestrian_impacts.gd** and **impact_spatter.gd** handle evasive movement, screams, injuries and blood.
- **scripts/runner.gd**, **driving_dynamics.gd**, **vehicle_suspension.gd**, **street_motion.gd** and **loose_props.gd** handle movement and collisions.
- See [the logo and festival artwork](docs/Premiere-art.md), [the cover and cast](docs/Studio-art.md) and [side story illustrations](docs/Wedding-art.md) for the artwork and prompts.
- **scripts/roadshow.gd** directs the opening camera. **scripts/city_settings.gd** handles controls, preferences and save backups. **scripts/mode_icon.gd** draws the menu pictograms.
- **scripts/actor_art.gd** builds and animates the character models and generates the vehicle body meshes.
- **scripts/city.gd** generates the neighborhood and handles street collisions.
- **scripts/asphalt.gdshader** and **scripts/masonry.gdshader** combine photographic materials with procedural detail.

To verify build 65 in `dist`, use `python3 docs/graphics/3.8.33/verify_release.py --version 3.8.42 --both-zips` with the Mac app, extracted Windows folder and both ZIPs present. The [package check](docs/graphics/3.8.33/verify_release.py) compares both games, checks that the campaign scripts shipped and verifies the files in each archive.

Run **Test-GasCity.ps1** in PowerShell for isolated test runs on Windows or macOS. Use `-GodotExe` to supply the full path to the Godot executable. On Mac this is the binary inside `Godot.app/Contents/MacOS`, and on Windows use the console executable. Add `-Suite story_log,phone,races` to run a selection. For a driving and roadside check, use `-Suite chase_camera,traffic_flow,quick_bites,curb_pickup`. The Afterdark tests cover GPS, train schedules and boarding, four indoor shifts, the fair, the movie stunt, the cruiser mission, the seven title shots, pedestrian continuity and burning wrecks. The `city_clock` suite checks dusk and dawn, the HUD, headlights, time shortcuts, saving and staged events. The `forecast` suite checks live cues, early and missed attempts, checkpoint recovery, both control schemes, rewards and replays. The `open_jobs` suite starts and suspends all 28 jobs in reverse order with zero completions. `story_log` checks the finale with each possible job missing and migrates an older studio save. The `editions` and `finale` suites verify the three score ranges, both deals, replay behavior and the saved release. The other suites exercise delivery chains, evidence photos, the studio, record playback, wallet transactions, clothes, vehicle takeovers, police reports, the five-burrito rating and the North Pier mission. **tests/venues.gd** enters and exits the kitchen and fight ring 60 times, then checks 60 delivery cancellations in the same city. New checks cover the full coastal drive, three restaurant deliveries in traffic, shifts in the kitchen at six update rates, all the fight lessons, controller prompts, a complete round trip through the photo controls, step placement, the sound pads, shop directions and long-session performance history. They cover the Gas Tax story and both duel options, boxing, pursuits, wallet saves and purchases, the new fleet, water recovery, traffic recycling, towing, pushes and nitrous. **tests/rush.gd** verifies the Settings and New Game flows with disposable saves, road clearance, the new fleet and FM decks. **tests/portraits.gd** checks all 12 heads, expression data, hair and texture bindings. **tests/street_objects.gd** checks controller cameras, driving and movable street furniture. **tests/panic.gd** checks approaching and reversing cars, escape routes and pedestrian reactions. Other runs cover the campaigns, races, music and movement, rollovers and repairs, pedestrian impacts, island routes, benchmark reports and lighting settings on both renderers. The script uses the local editor or a console executable supplied via **-GodotExe**. Test saves and logs stay in a new folder under **.build-tools/test-runs**.

To check long sessions in a separate Windows profile, use `.\Test-GasCity.ps1 -DriveLaps 4`. This replaces the regular suites with four two-minute loops in night rain with a requested 800×450 window, capped at 60 FPS. Append `-FullscreenDrive` to use the display resolution. The log includes the actual window size and 3D scale. The driver follows a scripted coastal route and crosses downtown, triggering gas effects along the way. The test records frame times, memory, pool counts and resource counts every 12 seconds in `endurance.csv`. Check the printed path. Compare the same stretches across laps. A fast coastal straight and a busy intersection have very different workloads.

To check how the display behaves without the game, use `.\Test-GasCity.ps1 -CheckPresentation`. Repeat with `-FullscreenDrive` for a fullscreen comparison. Each run times 48 frames in an empty scene, with one rotating cube and with 4× antialiasing on that cube. VSync is off for this short test. A pass means the test completed. Look at the reported frame intervals to assess performance.

For a repeatable simulation, run `.\Test-GasCity.ps1 -SimulateLaps 8`. It advances 57,600 steps at a fixed delta without rendering. Use this to check recycling, object counts and update cost. Only the graphical test measures rendered FPS.

Run `.\Test-GasCity.ps1 -CheckGraphics gl_compatibility` and `.\Test-GasCity.ps1 -CheckGraphics forward_plus` separately on a machine that supports each renderer. The 42 graphics tests cover the opening, streets, windows, cars, faces, the restaurant and displays, patrols and boat wakes. They include the material override limit, building reflections, headlights, tire spray, wiper contacts, cabin controls and other moving parts. These checks need a graphical session. The current suite list lives in [Test-GasCity.ps1](Test-GasCity.ps1).

The wall relief texture array ships with the project. To rebuild it after changing the material scans, use `godot --path . --windowed --rendering-method gl_compatibility --script res://docs/pack-terrain.gd -- walls`. Omit `-- walls` to rebuild the terrain array.

The native Apple silicon editor uses Forward+ with Metal when you press F5. Windows and Intel Macs keep Compatibility. To launch the game from this workspace with the local Mac editor, run `.build-tools/native/Godot.app/Contents/MacOS/Godot --path .`. To open the editor, append `--editor`.

To build the Mac apps, install the matching Godot export templates. Export **macOS Metal** for Apple silicon Forward+ or **macOS** for Compatibility. Choose an app bundle for local play or a ZIP for packaging. The Metal preset supplies a custom `gas_metal` feature. The x86_64 override takes priority so Intel uses Compatibility.

The renderer-specific shaders use Godot’s CURRENT_RENDERER macro. The Forward+ settings live in **scripts/forward_lighting.gd** and **scripts/gas_city.gd**. To run **scripts/render_report.gd** automatically, launch the game executable with `-- --benchmark --captures` from a graphical session. On macOS the executable is inside the app under **Contents/MacOS**. The benchmark writes **render-report.txt** and captures the day, sunset and rain passes in the game’s user data directory, then exits. Adding `--quick` runs a short functional check.

With PowerShell and a local console executable you can use **Build-GasCity.ps1 -Target "macOS Metal"** or **Build-GasCity.ps1 -Target macOS** and pass a matching template archive with **-MacTemplate**. The preset uses Godot’s built-in ad hoc signing for local testing.

With the matching Windows x64 Godot export templates installed, export the **Windows Desktop** preset or run **Build-GasCity.ps1** with the path to your Godot console executable. The script can also use a template file passed with **-WindowsTemplate**. Use **-OutputPath** to export under a different name if the previous executable is still open. The Windows preset writes a separate .pck alongside the executable. Keep both in the same folder. Godot's license and third-party notices are included in **GODOT-NOTICES.txt** and embedded in the export.

The game combines rigged characters, a detailed sedan, and procedural buildings with photo-based surface textures. See [the art and sound credits](assets/ART-CREDITS.txt) for sources. Driving uses arcade controls. Controller mappings can vary by device and driver.
