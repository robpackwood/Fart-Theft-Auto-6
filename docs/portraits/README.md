# Character portraits

The finished meshes and materials live in `assets/portraits/`. Godot opens the game directly with these files. These optional tools reproduce the adult head meshes, face atlases and accessories.

For After Hours 3.5.4, follow the [Blender detail pass](../detail/README.md) after generating the cover and style inputs. It supersedes the final player export described below and adds two fitted hems. The latest editable heads and guides are in [Leads.blend](../../dist/Gas%20City%20-%20Blender%20Details/Source/Leads.blend).

## Inputs

Create `.build-tools/portraits/` at the project root. Keep the raw inputs there so the editor skips them. The original files have a CC0 dedication from the authors listed in [the art credits](../../assets/ART-CREDITS.txt).

1. From [MPFB data](https://github.com/makehumancommunity/mpfb2/tree/0bf1118c5918b60c6f86c7ad7f05fa3cf1012613/src/mpfb/data), put `3dobjs/base.obj` directly in that folder. Copy the twelve combinations of `{african,asian,caucasian}-{male,female}-{young,old}.target.gz` from `targets/macrodetails/` alongside the OBJ.
2. Extract `eyes/`, `hair/`, `teeth/` and `skins/` from the [MakeHuman system assets](https://files2.makehumancommunity.org/asset_packs/makehuman_system_assets/makehuman_system_assets_cc0.zip) into the same directory. Use the high-poly eyes, brown eye texture, teeth_base, short02 through short04, long01, ponytail01, afro01, the six young adult skin sets and both middleage_caucasian sets.
3. Preserve the folder structure of [Mindfront brows](https://files2.makehumancommunity.org/asset_packs/eyebrows01/eyebrows01_cc0.zip), [lashes](https://files2.makehumancommunity.org/asset_packs/eyelashes01/eyelashes01_cc0.zip) and [skin relief](https://files.makehumancommunity.org/asset_packs/skins02/skins02_cc0.zip). Use the 01 brow and eyelash sets, mindfront_aksel_skin and mindfront_skin_male_african_middleage.
4. Extract the [face units](https://files2.makehumancommunity.org/functional/faceunits01.zip) so that `targets/faceunits/jawOpen.target` and its peers are present.
5. Extract `human_base_meshes_bundle.blend` from the official [Blender Studio and community Human Base Meshes v1.4.1 archive](https://download.blender.org/demo/asset-bundles/human-base-meshes/human-base-meshes-bundle-v1.4.1.zip) into `.build-tools/portraits/`. The archive SHA-256 is `811f43accbb31a88266d932f8f5563b2d13586fca0ba2693aad1f5fe582b3515`. The README text in the blend file identifies the assets as CC0. The source models are anatomical sculpts. Gas City supplies the materials and rigging.

## Build

Run from the project root with Node.js and Godot 4.7.2 on your path. The final sculpt uses Blender’s Python module, NumPy and SciPy. In an isolated Python 3.11 environment install them with `python -m pip install bpy==4.5.18 numpy==1.26.4 scipy==1.15.3`. Use native arm64 Python on Apple silicon. Playing and exporting the game use the baked meshes directly.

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
python docs/portraits/sculpt.py
godot --headless --path . --script res://docs/portraits/compile.gd -- sculpt
python docs/portraits/layers.py
godot --headless --path . --script res://docs/portraits/compile.gd -- style
python docs/portraits/sweep.py
godot --headless --path . --script res://docs/portraits/compile.gd -- sweep
python docs/portraits/sweep.py --cover
python docs/portraits/likeness.py
godot --headless --path . --script res://docs/portraits/compile.gd -- likeness
godot --headless --path . --script res://tests/portraits.gd
```

The first two commands bake skin and hair fields. The cast builder blends adult shapes, fits accessories, forms a transition at the collar and calculates normals across UV seams. It estimates occlusion from the surrounding surface. Curved midpoints refine the skin and follow the original vertices. Run the complete cast first so the intermediate data includes every character.

`sculpt.py` reads the 13 heads in `.build-tools/portraits/detail/` and writes new meshes under `sculpt/`. The first pass fits the animation cage and its expression offsets. `studio.py` evaluates the Blender male and female body sculpts at multires level 3. It crops the heads, aligns the brow, nose, lips and chin of each performer, and transfers the source shape to the cage. The fit uses a 2 mm grid so the lining of the mouth follows the outer cheek. The eyes, lip seal and hairline stay on their anchors. The bake rejects inverted triangles, moves beard roots with the new surface and regenerates smooth normals for the neutral and animated faces. Run `compile.gd -- sculpt` before the player hair passes.

Blender traces 48 outward rays and 12 inward rays per welded skin vertex. The resulting occlusion and transmission values occupy the fourth component of custom channels 1 and 2 on skin vertices. The sculpt compiler rebuilds every head with those values.

### Current Metal face and skin fit

Open [Heartbreaker](../../dist/Gas%20City%20-%20Heartbreaker.blend) for the earlier head and groom. The fit in `likeness.py` moves the cheeks, jaw, chin, nose and lids in the neutral mesh and carries the displacement through expressions. The live fit in `portrait.gdshader` then adjusts the lips and nostrils during speech and smiling. Check an open vowel, blink and profile as well as the resting face after any change. Rebuild `callers.res` from the revised actors with `docs/portraits/callers.gd` on a live renderer.

The player face, arms, fingers and seated model reference the same base complexion for each lead. The face shader keeps local variation from the portrait projection and suppresses broad baked illumination. The [Cycles skin tile](../surfaces/README.md) also supplies pigmentation and relief for pedestrians. Test changes using `tests/principals.gd` in an isolated headless profile and `tests/portrait_render.gd` with Metal.

### HD 8.2 side part and eyes

The Finger’s forelock uses the same three rebuild commands as HD 8, starting at `sweep.py --cover`. In `cover_wave()` the cubic guides curl away from the scalp, cross the brow and taper into the temples. Both the persistent mesh and the finer strands follow these guides. The additional locks have an independent random seed to preserve Heartbreaker’s groom.

The male player’s dark blue iris pigment is set in `scripts/portrait.gd`. The ring, radial fibres and light reflected through the iris are in `scripts/portrait_eyes.gdshaderinc`. The driver shares this material. Rebuild the caller atlas after changing the hair or eye colour.

### HD 8 player likeness

After the base sculpt and waves, use the three commands starting at `sweep.py --cover` to rebuild the players. The older `--style` and `--sweep` Godot builds above are intermediate versions. Finish with `-- likeness` to restore the fitted coordinates. The HD 8 build uses Blender 4.5 LTS, NumPy and SciPy. It writes an editable head and groom study with expression keys to `.build-tools/portraits/likeness/players.blend`. The in-game shaders, head motion and body rigs run separately.

The neutral [reference sheet](players-front.png) is 1536 × 1024. The fitting script uses paired landmarks and thin-plate splines to register both faces. When changing the reference, remeasure the landmarks in `registration()` and the matching aperture masks in `portrait_pigment()`. Texture coordinates are stored as high and low bytes in the mesh colour channel. The vertex shader reconstructs the coordinates before interpolation. The original primary UVs, expression channels and hair data remain available.

Run `tests/principals.gd` and `tests/performers.gd` in isolated test profiles to check switching drivers, the fitted skin, seat belts and each sleeve spring. Rebuild the radio portraits after the final shaders and meshes are installed.

### HD 6 player hair and expressions

After a sculpt rebuild, run the four commands from `layers.py` through `compile.gd -- sweep` above. The first pair fits Heartbreaker’s waves and saves her base head. The second pair fits The Finger’s swept side part to his scalp and adds the fine strands at both players’ temples. It saves `finger.res`, `finger_groom.res` and `singer_groom.res`. Repeat the sweep after changing the layers because the style pass replaces her detailed hair mesh.

The game applies the cheek and jaw adjustments in `lead_sculpt.gdshaderinc` and coordinates the eyelids and smile with speech in `portrait_pose.gdshaderinc`. With a graphical device, run `godot --windowed --path . --audio-driver Dummy --script res://tests/portrait_render.gd` to check blinking and speech. Refresh the radio portraits using the command below when either player changes.

Channel 3 stores changes in the skin normals for a blink, smile and open jaw, followed by signed curvature. Each vector uses three signed eight-bit values biased by 128 and packed into a single exact integer. The GPU decodes them on the vertices and applies the same weights as the facial movement. A zero change encodes as `0x808080`. Leave this channel empty on the separate groom mesh. Rebuild the groom with `principal.cjs` and `principal.gd` when changing the short cut in `sidepart.cjs`.

For surface detail alone, run the first two commands and then `godot --headless --path . --script res://docs/portraits/compile.gd -- fields`. This rebuilds the two shared 1024 × 1024 textures and their mipmaps. The hair generator draws at twice the output width and height before filtering. The skin field packs slope, tone and spots. The closest cameras sample a finer layer at 3.2 times the normal frequency in each direction. That layer fades as the footprint of a screen pixel increases. No individual player or pedestrian needs a private copy.

`principal.cjs` reshapes the male player and fits his side part. It uses `scalp.cjs` to find the surface of the head under each lock. The reference photographs are unnecessary for this step. `dentition.cjs` builds the mouth interior from the finished heads. Keep the resulting performance meshes when fitting hair so that the teeth, tongue and jaw retain their animation data.

`contours.cjs` uses the finished head in `performance/finger` and the long-haired version in `haircuts/singer`. It smooths the silhouette across texture seams and splits long skin edges along the surface curvature. The new vertices inherit the blink, smile and jaw channels. Rebuild this step before running `principal.gd -- performance detail`, which writes both heads and generates progressively simpler surfaces for distance rendering. Only the playable character and the occupied driver seat receive the closer camera detail setting.

The Finger uses a separate facial pigment map in `assets/portraits/finger_tone.res`. Keep this file when rebuilding meshes. The optional offline bake takes three local reference photos in their original framing. The first is the indoor portrait (1358 × 1448), followed by the café portrait (914 × 996) and daylight close-up (1078 × 1126).

```text
godot --headless --path . --script res://docs/portraits/likeness.gd -- "indoor.png" "cafe.png" "daylight.png"
```

The photographs stay outside the project. The bake estimates local skin contrast, excludes the glasses and masks the eyes, nose, lips and outer jaw so those areas respond to the animated mesh and lighting.

Both playable leads sample their own half of `assets/portraits/duo.png` in bind space. Keep mipmaps enabled for that texture. The shader separates fine pigment from broad lighting and masks the eyes, nostrils and lip seam so they stay attached to moving geometry. The Finger also uses his individual pigment map. Pedestrians retain their own skin atlases and deterministic proportions.

Both leads have a second sculpt after the expression rig runs. The Finger’s jaw, neck, brows and lip corners are fitted by `fit_finger` in `scripts/lead_sculpt.gdshaderinc`. Heartbreaker uses the singer rig. Her silhouette and lash adjustments run in `fit_heartbreaker` in `scripts/portrait.gdshader`. `scripts/lead_hair.gdshaderinc` fits both hairstyles and keeps the fine locks aligned with the scalp. Keep the pigment masks in the unposed coordinates so the nostrils, brows and lip line each follow a single surface during speech.

`resident_hair.cjs` uses the fitted scalp to construct close crops, combed locks, curls and tied hair. `whiskers.cjs` adds facial hair to individual residents. `long_hair.cjs` lofts the shoulder-length cut from a side part to layered tips and maps the strands along the direction of growth. All hairstyles use the shared `fibers.res` texture. The high-detail groom shares the head shader and animation parameters. Its fine hairs disappear beyond about six metres.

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

The HD 7 title uses the back-to-back illustration. The original `encore.gd` stages the previous high five using the arm solver from `ovation.gd`. `duet_gas.gd` and its shader add the two independent plumes. The opening illustration and Godot captures are stored as textures so the menu does not load the city. See [Studio art](../Studio-art.md) for the illustration process. After changing the large title pictures, regenerate their smaller previews with `godot --headless --path . --script res://docs/title-prints.gd` and reimport the project.
