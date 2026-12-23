# Gas City • Blender work for 3.8.25

The first priority is Heartbreaker as she appears in the game. Keep her gold aviators in every outfit, The Finger’s dark blue eyes, and the city and cars on the opening screen. Compare against the shipped 3.8.24 at the same camera angle and pose. The back-to-back art guides the likeness. Use the current restaurants in captures.

## Shipped in 3.8.25

Heartbreaker has a new cheek, chin and jaw contour, narrower nostrils and a smoother transition between her lips and cheeks. The sculpt carries the original facial animation. Both leads now blend separate Cycles light maps for rest, smiling and speech. The teeth shade individually. Her gold frames have a contact shadow from the game mesh, a darker upper lens and a warmer lower lens. Her hairline uses 755 fine root guides, and five sections now come forward over her shoulder. The selection cards come from the game.

On the local build machine, open the [full-resolution gallery](../dist/Gas%20City%20-%20Blender%203.8.25/index.html). Choose the previous version with **B**, or drag the slider to compare the same camera positions. Under **Windows** the comparison switches the electricity off and on. [Blender sources](../dist/Gas%20City%20-%20Blender%203.8.25/) include one scene with both heads and their hair, 93 material and lighting files, and 22 room scenes. All 116 reopened in Blender 4.5.18 LTS. Use the included SHA256.txt to verify the originals.

## Matched views

These are real Godot captures at 2560 × 1440, reduced to 1280 × 720 for this page. Each row uses the same pose and lens. Traffic and pedestrians can move between runs.

| 3.8.24 | 3.8.25 |
| --- | --- |
| ![Smile before](graphics/3.8.25/before-laugh.jpg) | ![Smile after](graphics/3.8.25/laugh.jpg) |
| ![At rest before](graphics/3.8.25/before-front-game.jpg) | ![At rest after](graphics/3.8.25/front-game.jpg) |
| ![Three-quarter view before](graphics/3.8.25/before-turn-game.jpg) | ![Three-quarter view after](graphics/3.8.25/turn-game.jpg) |
| ![Profile before](graphics/3.8.25/before-profile-game.jpg) | ![Profile after](graphics/3.8.25/profile-game.jpg) |

## Other visible changes

* **Streets and cars** use finer tarmac, faded road paint, concrete edges, tire moulds, lamp optics, lacquer, dust, seat perforations and rain beads. The track bed, rails, bridge cables and carriage glass have their own materials.
* **Buildings** use stucco, brick, mineral stains, window trim, cooling fins, planters and solar cells. The 12 new shop scenes and 10 upper-floor sets add 44 layers to the original 32. They include Pizza Butt, Slider Palace and Taco Hut. Foreground objects sit in front of the backgrounds and the power state controls interior lighting.
* **People and props** use new skin, hair, jersey, denim, leather, printed ink, stitches, watch and shoe details. The same pass covers food, fuel cans, dolphins, the fountain, race banners, boxing gloves and the extermination house.
* **Motion** uses three 36-frame sheets for gas, radiator steam and smoke. Each frame integrates 16 density samples. Wind, lifetime and motion come from gameplay. The rain impact sheet also has 36 stages. Fine patterns soften with distance through mipmaps and projected pixel size.

The 93 new maps and 44 window layers are packed into the game. The count treats each animation sheet as one map. Cycles ran offline. The material extensions target Forward+ and are skipped by the Compatibility renderer.

[Read the Metal timings and test results](graphics/Progress.md#frame-timing-on-apple-m5-max), including the isolated pause in the first drive and the cost of rain.

## Nine-hour budget

| Time available | Work | What earns a place in the build |
| --- | --- | --- |
| 0–3 h | Sculpt Heartbreaker’s cheeks, jaw, lips and nose in Blender. Transfer the movement of the smile and jaw. Check the hairline, brow and fit of her aviators. Render skin and hair detail. | Readable relaxed smile with natural transitions into the cheek and chin from the front, three quarters and side. No lip gaps at rest. Check laughter and dialogue separately. |
| 3–4 h | Bake detail for the cast, clothes and accessories. | Skin, neck and arms match in daylight. Hair and fabric keep their direction during movement. |
| 4–6 h | Render materials for the most visible street surfaces, restaurants, building fronts and roads. | Check hard sun and wet pavement. Look for seams, obvious repeats and distant shimmer. |
| 6–7½ h | Extend the material work to vehicles, interiors and other frequently seen assets. | Materials remain distinct during a drive. Share maps and preserve distant geometry and batching. |
| 7½–9 h | Package, measure and review. Allow time to adjust expensive or distracting details. | Check the actual pack on Metal at 2560 × 1440, High + RT. Compare day, evening and rain routes, character poses and street views with the previous release. Verify the Mac signature and launcher. |

These are allocation estimates. Cycles renders can run while other assets are being prepared. Retain only bakes that are connected to game materials. Keep source recipes with the game and large working files under the local build directory. Preserve existing saves and input bindings.

## Rebuilding the art

Use the Blender Python environment with `bpy` 4.5.18, NumPy and SciPy, plus Godot 4.7.2. Run from the project root. The checked-in resources are sufficient to play. Regenerating the heads requires the original local intermediate meshes and cast data under `.build-tools/portraits`. The big working files and local builds are outside Git.

1. Run [players.py](detail/players.py) to produce the shape keys, render meshes and groom. Run the Godot scripts [faces.gd](detail/faces.gd) and [eyewear.gd](detail/eyewear.gd) with `--headless --path . --script res://docs/detail/NAME.gd`. Run [check_eyewear.py](detail/check_eyewear.py) to check the frame against the face at four expression weights. Run `python docs/detail/skinlight.py singer finger singer_frame` to bake the two sets of head maps and the separate shadow from the aviators.
2. Run [finishes.py](detail/finishes.py), [reliefs.py](detail/reliefs.py) and [billows.py](detail/billows.py) for the remaining tiles. Each accepts individual output names. Use a fresh Blender process for each script. In a clean workspace create `.build-tools/detail/tiles` first. Each image has a packed Blender source and a raw RGB file.
3. Pack changed maps by name with [compile.gd](surfaces/compile.gd). For example, `godot --headless --path . --script res://docs/surfaces/compile.gd -- --detail laminate gilding incisor` saves the linear data and mip chains to `assets/detail`.
4. Run [venues.py](overnight/venues.py) with one number per invocation from 16 through 27. Do the same for [upstairs.py](overnight/upstairs.py) with 28 through 37. Each produces a 768 × 576 foreground and background. Run `godot --path . --script res://docs/surfaces/windows.gd -- --venues` with a real graphics device. It keeps the first 32 layers and replaces the rest.
5. [pack.sh](graphics/pack.sh) runs a camera script using the Mac app’s packaged data and an isolated user profile. For the animated expression sequence use `bash docs/graphics/pack.sh reviewFace likeness_fit "dist/Gas City - Metal HD 8.2.app" motion`. Other camera scripts include `cast_fit`, `material_fit`, `venue_fit`, `suite_fit`, `finish_fit`, `event_fit`, `plume_fit`, `pod_fit` and `rail_review`. Give each one its own profile name.

The raw captures stay under the local review profiles. Keep F1 notes and player saves separate.
