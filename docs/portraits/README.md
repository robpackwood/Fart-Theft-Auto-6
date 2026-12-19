# Character portraits

The finished meshes and materials live in `assets/portraits/`. Godot opens the game directly with these files. These optional tools reproduce the adult head meshes, face atlases and accessories.

## Inputs

Create `.build-tools/portraits/` at the project root. Keep the raw inputs there so the editor skips them. The original files have a CC0 dedication from the authors listed in [the art credits](../../assets/ART-CREDITS.txt).

1. From [MPFB data](https://github.com/makehumancommunity/mpfb2/tree/0bf1118c5918b60c6f86c7ad7f05fa3cf1012613/src/mpfb/data), put `3dobjs/base.obj` directly in that folder. Copy the twelve combinations of `{african,asian,caucasian}-{male,female}-{young,old}.target.gz` from `targets/macrodetails/` alongside the OBJ.
2. Extract `eyes/`, `hair/`, `teeth/` and `skins/` from the [MakeHuman system assets](https://files2.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip) into the same directory. Use the high-poly eyes, brown eye texture, teeth_base, short02 through short04, long01, ponytail01, afro01, the six young adult skin sets and both middleage_caucasian sets.
3. Preserve the folder structure of [Mindfront brows](https://files2.makehumancommunity.org/asset_packs/eyebrows01/eyebrows01_cc0.zip), [lashes](https://files2.makehumancommunity.org/asset_packs/eyelashes01/eyelashes01_cc0.zip) and [skin relief](https://files.makehumancommunity.org/asset_packs/skins02/skins02_cc0.zip). Use the 01 brow and eyelash sets, mindfront_aksel_skin and mindfront_skin_male_african_middleage.
4. Extract the [face units](https://files2.makehumancommunity.org/functional/faceunits01.zip) so that `targets/faceunits/jawOpen.target` and its peers are present.

## Build

Run from the project root with Node.js and Godot 4.7.2 on your path.

```text
node docs/portraits/epidermis.cjs
node docs/portraits/fibers.cjs
node docs/portraits/cast.cjs
node docs/portraits/principal.cjs
node docs/portraits/dentition.cjs
node docs/portraits/ringlets.cjs
node docs/portraits/resident_hair.cjs
node docs/portraits/contours.cjs
node docs/portraits/contours.cjs --cast
godot --headless --path . --script res://docs/portraits/compile.gd -- performance haircuts detail
godot --headless --path . --script res://docs/portraits/principal.gd -- performance detail
godot --headless --path . --script res://docs/portraits/hands.gd
godot --headless --path . --script res://docs/portraits/hands.gd -- wheel
godot --headless --path . --script res://tests/portraits.gd
```

The first two commands bake skin and hair fields. The cast builder blends adult shapes, fits accessories, forms a transition at the collar and calculates normals across UV seams. It estimates occlusion from the surrounding surface. Curved midpoints refine the skin and follow the original vertices. Run the complete cast first so the intermediate data includes every character.

For surface detail alone, run the first two commands and then `godot --headless --path . --script res://docs/portraits/compile.gd -- fields`. This rebuilds the two shared 1024 × 1024 textures and their mipmaps. The hair generator draws at twice the output width and height before filtering. The skin field packs slope, tone and spots. The closest cameras sample a finer layer at 3.2 times the normal frequency in each direction. That layer fades as the footprint of a screen pixel increases. No individual player or pedestrian needs a private copy.

`principal.cjs` reshapes the male player and fits his side part. It uses `scalp.cjs` to find the surface of the head under each lock. The reference photographs are unnecessary for this step. `dentition.cjs` builds the mouth interior from the finished heads. Keep the resulting performance meshes when fitting hair so that the teeth, tongue and jaw retain their animation data.

`contours.cjs` uses the finished head in `performance/finger` and the long-haired version in `haircuts/singer`. It smooths the silhouette across texture seams and splits long skin edges along the surface curvature. The new vertices inherit the blink, smile and jaw channels. Rebuild this step before running `principal.gd -- performance detail`, which writes both heads and generates progressively simpler surfaces for distance rendering. Only the playable character and the occupied driver seat receive the closer camera detail setting.

The Finger uses a separate facial pigment map in `assets/portraits/finger_tone.res`. Keep this file when rebuilding meshes. The optional offline bake takes three local reference photos in their original framing. The first is the indoor portrait (1358 × 1448), followed by the café portrait (914 × 996) and daylight close-up (1078 × 1126).

```text
godot --headless --path . --script res://docs/portraits/likeness.gd -- "indoor.png" "cafe.png" "daylight.png"
```

The photographs stay outside the project. The bake estimates local skin contrast, excludes the glasses and masks the eyes, nose, lips and outer jaw so those areas respond to the animated mesh and lighting.

Both leads have a second sculpt after the expression rig runs. The Finger’s jaw, neck, brows and lip corners are fitted by `fit_finger` in `scripts/lead_sculpt.gdshaderinc`. Heartbreaker uses the singer rig. Her silhouette and lash adjustments run in `fit_heartbreaker` in `scripts/portrait.gdshader`. `scripts/lead_hair.gdshaderinc` fits both hairstyles and keeps the fine locks aligned with the scalp. Keep the pigment masks in the unposed coordinates so the nostrils, brows and lip line each follow a single surface during speech.

`resident_hair.cjs` uses the fitted scalp to construct close crops, combed locks, curls and tied hair. `whiskers.cjs` adds facial hair to individual residents. `long_hair.cjs` lofts the shoulder-length cut from a side part to layered tips and maps the strands along the direction of growth. Export presets omit all six legacy opacity maps. The high-detail groom shares the head shader and animation parameters. Its fine hairs disappear beyond about six metres.

The `--cast` pass smooths the other residents with a coarser edge threshold for crowd scenes. The compiler keeps the head islands in 768 × 2048 atlases, builds mipmaps, packs the geometry and generates simpler meshes for distance rendering. To skip rebuilding the large atlases, use `-- mesh performance haircuts detail` with `compile.gd`. Rebuild the dedicated player mesh separately with `principal.gd`. Hands use the bundled palm mesh and texture. The second bake closes the fingers around the steering wheel.

Each head uses one indexed surface. UV2.x selects a body part or material, while UV2.y varies individual hairs and carries distance to the hairline on selected cuts. CUSTOM0 carries blink movement and local visibility, CUSTOM1 controls the smile and cheeks, and CUSTOM2 moves the jaw, eyelids and brows. `portrait_pose.gdshaderinc` applies the spoken mouth shapes. The player, residents and seated officers use the same 40 Hz cue format.

## Clothing and radio portraits

`player_denim.gd` generates matched left and right seams. The upper edges follow the pelvis while the knees and hems follow the two legs. `city_boot.gd` builds the boot in two pieces around a shared 48-point ring. Both sides rotate with the ankle. The full-size boots and hats are generated on the character, so editing them does not require a mesh bake.

Regenerate the small player portraits after changing the dressed models. From the project root run this command with a graphical rendering device available.

```text
godot --path . --windowed --audio-driver Dummy --script res://docs/portraits/callers.gd
```

`callers.res` stores a two-by-two sheet. The Finger is on the top row and Heartbreaker is on the bottom. Each has a smiling and a straining expression. The stills show each player’s starting accessories. Len, Flo and the driver from older saves keep their original art.

## Title poses

`encore.gd` stages both players for the opening reference using the arm solver from `ovation.gd`. `duet_gas.gd` and its shader add the two independent plumes. The opening illustration and Godot captures are stored as textures so the menu does not load the city. See [Studio art](../Studio-art.md) for the illustration process. After changing the large title pictures, regenerate their smaller previews with `godot --headless --path . --script res://docs/title-prints.gd` and reimport the project.
