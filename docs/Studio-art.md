# Gas City artwork

The city, performers, cars, drive-through gates, speakers and inflatable mascot are real-time 3D objects rendered in Godot. The game uses portrait atlases for dialogue and score cards.

## Current Metal edition

Use the [local comparison viewer](../dist/GasCity-HD8.3-Comparison.html) to compare the art passes. Keep the adjacent `GasCity-HD8.3-Views` folder beside it. Start on either player's daylight view and drag the divider across the face and arms. The opening plate is the title illustration. The other frames use the game engine, including the staged back-to-back view.

The [Blender surface studio](surfaces/README.md) covers the editable room sets, furniture, skin and fabric tiles, masonry, glazing and road materials. Enterable interiors have their own 3D furnishings. Street windows use the pair of rendered layers for each set, with view-dependent depth and separate moving objects.

## Startup and title

[The title camera driver](title-views.gd) captures the After Hours 3.8.42 street geometry, weather and vehicles through Metal. Run it with the game imported, a 1280 × 720 window, `--script res://docs/title-views.gd -- --skip-warmup` and an isolated Godot profile under `.build-tools/test-runs`. It renders internally at 3840 × 2160. Add `--proof` after `--` for a quick review. Copy the eight named plates from that profile to `assets/` and run [title-prints.gd](title-prints.gd) for Settings. The optional B cover stays separate. The cameras use the same headlight projection and road reflections as a night drive. [The title test](../tests/title_render.gd) downsamples the originals and checks the Settings previews against them.

The title cycles through eight 3840 × 2160 in-game views. East Bank is also the boot splash. **Pick Your Player** shows the current in-game models in [The Finger](../assets/portraits/choice_1.png) and [Heartbreaker](../assets/portraits/choice_2.png) portraits. Keep the [back-to-back illustration](../assets/who-dealt-it.png) as a modeling reference for likeness, hair and clothing. It is excluded from exports. Use current in-game captures for publication because the reference predates the restaurant renames.

1. [East Bank](../assets/east-bank.png) looks up at the illuminated brickwork and fire escapes over Air Biscuits.
2. [Midnight pursuit](../assets/midnight-pursuit.png) brings a blue coupe and a police cruiser onto Puff Street.
3. [Golden quay](../assets/golden-quay.png) catches the Crosstown train above the canal at sunset.
4. [Flatulent Records](../assets/flatulent-records.png) frames a red coupe in front of the record shop.
5. [Riverfront fair](../assets/riverfront-fair.png) looks out over the midway from just above the tents.
6. [Slider crossing](../assets/slider-crossing.png) follows a coupe through the rain by Slider Palace.
7. [West End](../assets/west-end.png) follows the westbound train past the Ferris wheel.
8. [Riverside at night](../assets/riverside-night.png) frames a red coupe on the suspension bridge.

An 80-second loop adds rain, headlamp glow, reflections, running lights around the wheel and a glow under the coupe’s tail lamps. The menu prefetches one image at a time and releases its pictures during gameplay. The logo, credits, headlines, controls and story progress are separate interface elements.

### Current opening artwork

The splash and title share the East Bank render. The character illustration is reserved for reference and the separate alternate cover.

### Earlier HD 8.2 edits

The built-in OpenAI ImageGen tool edited two local crops of the [opening illustration](../assets/who-dealt-it.png). Godot composited the new shirt front and dark blue irises into the 3840 × 2160 original. The background, heads, poses and other eight slides keep their existing framing. The same image supplies the boot splash and both player cards. The game uses the 3D groom and eye material described in the [portrait guide](portraits/README.md).

<details><summary>ImageGen edit prompts</summary>

**Heartbreaker’s shirt**

> Precise local edit of this 1024 x 1024 crop from the Gas City title screen. It will be placed directly back into its exact position in the original image. Change ONLY the front shape of this adult female character’s navy T-shirt to suit her new, noticeably fuller bust. Extend the rounded front silhouette of the shirt about 80 pixels to the right at its fullest point, with a natural sloping upper curve and soft folds back to the same waist. Keep the same crew neck, fully opaque dark fabric, sleeve, shoulder, body position, waist, arm positions, tattoo, chin, hair, city background and warm/cool cinematic rim light. Refit and subtly curve the existing lettering with the fabric. Preserve the same four lines verbatim “Breaking” / “Hearts.” / “Ripping” / “♥ Farts. ♥” in the original cream and pink type. Keep image borders and all other pixels identical. No zoom, no reframe, no extra text.

**The Finger’s eyes**

> Precise-object-edit of the original title artwork crop. Only adjust the adult male character’s two irises to be distinctly blue. Rich, realistic medium light cornflower blue eyes, subtle radial fibers, darker blue outer iris rings, dark pupils, the original pinprick catchlights and overhanging lid shadows. Blue should be clearly discernible even when reduced for the title screen, no glow. Keep the exact original pixel positions, sizes and contours of the eyes, lids, gaze, brows, wrinkles, hair, skin, mouth, head angle, lighting, night city backdrop and everything else exactly as in this input. Preserve his likeness. This is an inset that must match the source exactly so no crop, no changes outside irises, no zoom or reframe. Return the same landscape 4:3 framing.

**Dark blue refinement**

> Precise-object-edit on this crop of a video game's illustrated title screen. Make only the blue irises a distinctly darker blue. A natural deep ocean blue with midnight navy outer rings, dark blue radial detail, very subtle lighter denim blue at the bottom, nearly black pupils and retain the small white catchlights. Avoid pale eyes or glowing eyes. Preserve the exact same gaze and eyelids. Leave ALL other details, pose, positions of eyes, wrinkles, edges, framing and illumination unchanged, same landscape crop. This patch will be placed back into the full title illustration.

</details>

### HD 7 opening artwork

The built-in OpenAI ImageGen tool edited the original HD 6 illustration. The [result](../assets/who-dealt-it.png) is shared by the splash, first slide and two player cards. The rectangles in `scripts/city_settings.gd` are in 3840 × 2160 image coordinates. Run `godot --headless --path . --script res://docs/title-prints.gd` after replacing an image to refresh the settings thumbnails.

<details><summary>Final edit prompt</summary>

> Edit the supplied original game illustration, a full-bleed 16:9 landscape title background. Preserve its photorealistic cinematic rendering, the identities, age, proportions and likeness of these two specific adult characters, their hair, wardrobe, jewelry, colors, tattoo, warm hair rim lighting and the blue nighttime city with a rain-slick crosswalk, neon storefronts and palm silhouettes. Change the pose completely. Pose them standing BACK TO BACK with their upper backs actually touching, a confident relaxed duo, man on the left, woman on the right. His torso turns out toward the left; her torso turns out toward the right. Both glance naturally toward the camera over their own shoulders, bodies in three-quarter view so we see the front graphics of BOTH shirts. Both shoulders low and anatomically relaxed, both sets of arms hanging down naturally by their sides, hands resting low at jeans, no high five, no raised arms, no crossed arms. The man has a subtle soft symmetrical closed-mouth smile, natural calm eyes, no smirk, short side-parted dark brown hair and light stubble. The woman has long natural loose dark hair, aviator sunglasses and a relaxed subtle smile with just a hint of small natural teeth. Keep the original dark navy t-shirts with the same screenprints. His shirt reads exactly “Pull” / “my” / “finger” in white with gold my. Hers reads exactly “Breaking” / “Hearts.” / “Ripping” / “Farts.” in alternating white and hot pink with little heart motifs.
>
> CRITICAL layout: anchor the back-to-back pair in the RIGHT two thirds of the widescreen frame, centered around x=67%, his face at x=54% and hers at x=80%, faces at y=29%. Leave the entire LEFT third dark open city scenery for the game menu which will be added later. Top of hair around y=15%, shirts legible above y=70%, jeans at lower edge of picture. Frame down to upper thighs. Subtle small lime gas puffs behind them near waist level like the original. No floating text, no added logo, no user interface, no border, no extra people.

</details>

## HD 8 player reference

The built-in OpenAI ImageGen tool made [this neutral reference](portraits/players-front.png) from the supplied [back-to-back artwork](../assets/who-dealt-it.png). The [Blender fit](portraits/likeness.py) assigns a separate set of texture coordinates to the moving skin of each player. The shader tones down broad lighting in the source and masks the eyes, nostrils and mouth. The game renders the expressions, lashes, dental arches, hair and accessories in 3D.

<details><summary>Final reference prompt</summary>

> Use case: identity-preserve. Produce a photorealistic front view face reference sheet for the 3D character texture artists of this original game. The input image is the exact likeness and age reference for the two adult characters. A single landscape 3:2 sheet, two equal-width vertical panels touching with no dividers. Left half: front orthographic extreme close-up portrait of the man in the input. Right half: front orthographic extreme close-up portrait of the same woman from the input with sunglasses REMOVED, brown eyes, her hair tucked back away from her entire face. Both heads vertical, zero tilt or rotation, symmetrical photographic camera angle, gaze level straight into camera. Centre each nose in the middle of its panel; same eye height across both photos. Fill the entire sheet with faces from just beyond their hairlines to just below their chins. Entire forehead, ears, cheeks and chin in frame. Minimize extra background and neck. Keep the characters' exact distinct bone structure. The man has the same round warm middle-aged face, slightly heavy cheeks, delicate crow's feet and laugh lines, warm dark brown eyes with mildly hooded upper lids, subtle light day-old brown and grey stubble, short swept-back hair. The woman keeps the same warm lightly tanned complexion, bright expressive eyes, high cheekbones, soft smile lines, long dark brown hair. Relaxed closed lips with a gentle hint of a smile for both. No visible teeth, no glasses, no accessories. EXTREME fine lifelike skin definition, real soft imperfections, pores, individual stubble hairs, faint freckles and natural varied skin pigmentation. Cross-polarised albedo capture, neutral even soft diffuse white 5500K light from every angle, flat lighting, no cast shadows, no hard speculars, no rim, no studio gloss, no retouching, no cinematic colour grade. Plain neutral grey backgrounds. Two real-looking detailed headshots edge to edge. No text, no symbols, no other views.

</details>

## Player cards

For the story picker, [cards.gd](overnight/cards.gd) renders both leads in the live photo pose against the same rainy intersection. Run `--script res://docs/overnight/cards.gd -- --skip-warmup` with the isolated profile used for the title views. The beta uses `card2-1.png` and `card2-2.png` at 1140 × 1362 for the two 380 × 454 slots. This updates The Finger’s expression while keeping both players at the same scale.

The player cards for radio calls and sprint results are rendered from the playable characters. The matching outfits, expressions and colour backgrounds come from the [caller portrait bake](portraits/README.md#clothing-and-radio-portraits). Older careers that use the original driver retain that character’s original comic panels.

## Len, Flo and the driver

[assets/dash-cast.png](../assets/dash-cast.png) uses [the original cast sheet](../assets/wedding-cast.png) as a reference.

### Final prompt

> Use case: illustration-story. Asset type: new perfectly SQUARE game portrait sprite sheet of FOUR expressive comic avatars in a 2x2 grid. Use the reference as the COLOR, STYLE and layout guide only. Four equal SQUARE panels edge to edge, strict 2 columns x 2 rows grid divided exactly at 50% width and height. No gutters, no outlines between panels, no margin or border, absolutely no letters, numbers, words or speech bubbles anywhere. Tight chest-up portrait in each, expressive faces fill each frame. Same stunning retro pop comic book illustration, thick variable deep eggplant ink outlines, halftone gradients, super clear graphic silhouettes, sharp warm rim light and crisp shadows. Punchy brightly colored single color halftone background per panel. 
> TOP LEFT on vivid cyan, a new original male middle-aged live SPORTS COMMENTATOR with rich deep brown skin, shaved head, large neatly groomed black moustache, green blazer and yellow tie, WEARING A BROADCAST HEADSET and holding a little chrome mic. Enormously excited, eyes wide open, mouth calling the action, big gleaming teeth. TOP RIGHT on warm bright pink, an original octogenarian female sports commentator and retired sprinter with light warm tan skin, lively mischievous expression, white hair in a sporty high ponytail and turquoise sun visor, a vintage teal tracksuit and a black broadcast headset, left eyebrow raised and chuckling wryly toward her colleague. No sunglasses on her. BOTTOM LEFT on marigold yellow, the adult male hero from bottom left in reference, now wearing those hot pink sport sunglasses on his eyes, same purple tracksuit, same swept back dark hair and thick stubble, celebrating a glorious win. Big bright grin, raising an ecstatic fist, gold sports medal around his neck. BOTTOM RIGHT on lime, exact same adult male hero dressed identically but now pushing out a colossal fart, straining with puffed cheeks like a chipmunk, red face, sweat flying, sunglasses askew. Excellent clear distinctive expressions and attitude, same person at two moments. All panels illustrated without text.

## Alternate expressions for the side story

[assets/second-takes.png](../assets/second-takes.png) uses [the original cast sheet](../assets/wedding-cast.png) as a reference.

### Final prompt

> Use case: illustration-story. Reuse this precise 2x2 SQUARE 4-person character sheet of our four comic arcade game adults. Make one matching second sheet which shows each of those SAME PEOPLE in a new expression and pose for use mid-conversation. Preserve the character designs and identities, the EXACT 50% vertical and horizontal split positions and the overall color backgrounds, full bleed edge to edge square close-ups. FOUR EQUAL SQUARE panels together in one square image. No gutters, no text, no lettering, no symbols. Same print-quality comic book art, fabulous inky original illustration, strong dark plum brush linework, silkscreen color, punchy bright and expressive dots, studio quality faces. 
> TOP LEFT cyan: the same woman wearing her white bridal veil and high black updo and gold hoops, now eyes wide with disbelief and furiously pinching her nostrils closed with her own fingers to keep out a horrible smell. TOP RIGHT pink: the same silver beehive older woman in cat-eye red glasses with leopard print and pearls, same golden telephone at her ear, she is now doubled up and weeping with hysterical laughter with tears coming out of her eyes. BOTTOM LEFT yellow: same stubbled middle-aged man wearing purple tracksuit and pink shades ON TOP of his head with gold chain, looking sheepishly off to the side feigning innocence, lips puckered like he's whistling and a few little sweat drops. BOTTOM RIGHT blue: same skinny man with curly hair and orange round glasses, brown skin, tuxedo, now smiling with his eyes closed and hands pressed together in delight, overcome with relieved emotion, joyful tears. Clear dramatic expressions at small icon size. Match placement of the reference.
