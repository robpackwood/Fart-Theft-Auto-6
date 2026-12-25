# Blender bodies and animation

The [current fit scene](../../dist/Gas%20City%20-%20Tailored%20Rigs.blend) contains all four rigged base fits. The latest fit reduces Heartbreaker’s chest projection and reshapes the fabric at sleeves, waists, knees and ankles while keeping the original bone weights and animation bindings. The separate player shirt, hands and passenger meshes use their own fitting functions in Godot. See the [surface studio](../surfaces/README.md) for the matching skin and cotton textures.

[Open the HD 5 motion scene](../../dist/Gas%20City%20-%20HD5%20Motion.blend) in Blender 4.5 or later. Press Space to play the walk. To inspect the bones, select a Rig in the Outliner and enable viewport overlays and X-Ray. Each armature has Walk and Run actions in the Action Editor. Walk loops over frames 1–32 and Run over 1–16. Frame 33 or 17 repeats the first pose.

The scene uses flat material colors for fitting. The game supplies skin, prints, hair motion, facial performances, finger curls and clothing effects. The crowd figures include a hidden copy of the working bind mesh under the assembled outfit. The gameplay resources are already compiled in `assets/performers/`.

The [motion guide](../motion/README.md) covers the adapted 100STYLE recordings by Ian Mason (CC BY 4.0), clothing simulation, and hair layers. The [earlier HD 4 rig scene](../../dist/Gas%20City%20-%20Body%20Rigs.blend) remains available.

## How movement works

The [Blender Studio Human Base Meshes 1.4.1](https://download.blender.org/demo/asset-bundles/human-base-meshes/human-base-meshes-bundle-v1.4.1.zip) body sculpts are CC0. They have no armatures. The build creates four 41-bone Blender armatures and weights the dressed surfaces to them. The people in the game use the [existing animated portraits and hands](../portraits/README.md) at the corresponding sockets.

- `scripts/performer.gd` follows the player's controls after foot placement, boxing, prop handling and boarding. The spine shares the turn between the hips and shoulders. The forearm shares wrist roll without shifting the grip.
- `scripts/citizen_rig.gd` installs the new bind poses on the crowd skeletons. `scripts/citizen_tailor.gd` fits the street or beach clothing and merges it with the weighted body in one draw per outfit. The mesh cache keeps clothing changes independent of the current animation.
- At long range, the game still uses reduced detail. Cars retain the specialized cabin meshes for the steering wheel, hands and belts.

## Rebuild from the project root

Use Godot 4.7.2 and Python 3.11 with bpy 4.5, NumPy and SciPy. Put the extracted `human_base_meshes_bundle.blend` in `.build-tools/portraits/`. Keep the raw inputs and poses in the local build directory. To recreate the game resources, run the following commands in order.

```sh
godot --headless --path . --script res://docs/performers/measure.gd
python docs/performers/bake.py
python docs/graphics/3.8.39/denim.py
godot --headless --path . --script res://docs/performers/compile.gd
godot --headless --path . --script res://tests/performers.gd
godot --headless --path . --script res://tests/footwork.gd
godot --headless --path . --script res://tests/wardrobe.gd
```

The optional scene export records the actual game poses and dresses the Blender figures. These commands replace the generated file in `dist/`. Save manual edits under a separate name before running them.

```sh
godot --headless --path . --script res://docs/performers/capture.gd
python docs/performers/scene.py
```

Changes to the exported scene stay in Blender. Edit the source fitting and weighting functions in `bake.py` to regenerate the in-game surfaces. Character poses and movement remain controlled by the game.
