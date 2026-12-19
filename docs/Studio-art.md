# Gas City artwork

The city, performers, cars, drive-through gates, speakers and inflatable mascot are real-time 3D objects rendered in Godot. The game uses portrait atlases for dialogue and score cards.

## Startup and title

Open City uses nine 3840 × 2160 title textures. The high five doubles as the boot splash. OpenAI ImageGen adapted a staged Godot shot and supplied likeness references into the opening illustration. Godot resampled the 1672 × 941 image to the title texture size with Lanczos filtering. **Pick Your Player** frames each character separately from that same illustration. The other eight backgrounds are Godot captures using the game’s characters, buildings, lighting and weather.

1. [Who dealt it?](../assets/who-dealt-it.png) brings both players together for a high five on a wet city street.
2. [Midnight pursuit](../assets/midnight-pursuit.png) brings a blue coupe and a police cruiser onto Puff Street.
3. [Golden quay](../assets/golden-quay.png) catches the Crosstown train above the canal at sunset.
4. [Flatulent Records](../assets/flatulent-records.png) visits the recording studio.
5. [Riverfront fair](../assets/riverfront-fair.png) looks out over the midway from just above the tents.
6. [Best Supporting Gas](../assets/supporting-gas.png) shows both players on the backlot as the movie set falls apart.
7. [West End](../assets/west-end.png) follows the westbound train past the Ferris wheel.
8. [Riverside at night](../assets/riverside-night.png) frames a red coupe on the suspension bridge.
9. [East bank](../assets/east-bank.png) looks up at the illuminated brickwork and fire escapes over Air Biscuits.

A 90-second loop adds rain, headlamp glow, reflections, running lights around the wheel and embers drifting up from the film set. The menu prefetches one image at a time and releases its pictures during gameplay. The logo, credits, headlines, controls and story progress are separate interface elements.

## Player cards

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
