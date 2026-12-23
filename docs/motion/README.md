# Gas City character motion

[Compare HD 4 and HD 5](../../dist/GasCity-HD5-Comparison.html) or [watch the in-game cast](../../dist/GasCity-HD5-Motion.mp4). The first four seconds show a walk and the next four show a run. Both use real game poses at fixed time steps. The two players stand between the bartender and a resident in a blazer.

The [HD 5 Blender scene](../../dist/Gas%20City%20-%20HD5%20Motion.blend) has four editable 41-bone rigs and eight actions. Select an armature and choose its Walk or Run action in the Action Editor. Play frames 1–32 for walking or 1–16 for running. Each clip includes a closing key on the next frame. Blender uses fitting colors. Godot adds facial expressions, fabric dynamics, lettering, and hair shading. See [rig preparation](../performers/README.md) to regenerate the scene.

## Recorded movement

**The 100STYLE Dataset - Ian Mason** is licensed under [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/). [Source and author credits](https://www.ianxmason.com/100style/). Preserve the motion credit and change description in [the project credits](../../assets/ART-CREDITS.txt) with the game and derived media. The Blender file has a Motion credits text block. The video has a [credit file](../../dist/GasCity-HD5-Credits.txt).

The source consists of 60 Hz Xsens motion capture. These are the excerpt boundaries in zero-based source samples. The loop crossfade also reads the lead-in.

| File | Motion | Start | End | Loop samples |
| --- | --- | ---: | ---: | ---: |
| Neutral_FW.bvh | Forward walk | 574 | 654 | 48 |
| Neutral_FR.bvh | Forward run | 498 | 545 | 48 |
| Neutral_ID.bvh | Standing idle | 496 | 1096 | 96 |

The extractor resolves joint transforms, removes world travel and heading, aligns the lead foot, filters the data, blends the loop seam and centers each channel. It keeps pelvic, chest and head rotation, body travel, shoulder and ankle offsets, arm swing, abduction and elbow bend. Both sides retain their recorded timing. The player blends these tracks by speed. Residents use them to build their animation clips. Ground contact, props, jumps, boxing and vehicle poses still use the game's controllers.

To rebuild the small runtime resource, download those three files from the Neutral row of the [source table](https://www.ianxmason.com/100style/) into `.build-tools/hd5/`. Run these commands from the project root with Python, NumPy, SciPy and Godot 4.7.2 installed.

```sh
python3 docs/motion/extract.py
godot --headless --path . --script res://tests/performers.gd
godot --headless --path . --script res://tests/footwork.gd
godot --headless --path . --script res://tests/locomotion.gd
```

## Fabric and hair

Each player T-shirt has a separate chest panel with an inner hem, two sleeves and fitted trim. In `scripts/fabric_motion.gd` two damped springs follow the torso. Speed, acceleration, rotation and rain change the hem displacement. The front rises with the forward thigh. The shoulder frame keeps the front hair layer near the chest when looking around. The long ends have their own spring. Nearby NPCs use the fabric springs on their outer garments within 14 metres. These are bounded approximations. Extreme poses can still intersect. Distant clothing and cabin models use simpler animation.

To rebuild the long layers after generating the [portrait sources](../portraits/README.md), keep the singer mesh from the sculpt pass and the fine strands from the haircuts pass under `.build-tools/portraits/`. The layer generator uses the same seed for every build. It deforms both surfaces, transports the normals and growth direction, then adds spline-guided locks and fine ribbons.

```sh
python3 docs/portraits/layers.py
godot --headless --path . --script res://docs/portraits/compile.gd -- style
godot --headless --path . --script res://tests/portraits.gd
godot --path . --script res://tests/portrait_render.gd
```
