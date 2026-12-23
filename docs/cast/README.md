# Gas City · The cast

[Play the Mac build](../../dist/Gas%20City%20-%20Metal%20HD%208.2.app) · [Compare 63 views with 3.6](../../dist/Gas%20City%20-%20Cast/index.html) · [Watch the motion study](../../dist/Gas%20City%20-%20Cast/Stride.mp4) · [Open the heads in Blender](../../dist/Gas%20City%20-%20Cast/Leads.blend)

In Free Roam, stand on a clear stretch of street, press **P** and then **B** for both leads. Try a close view, then walk past a parked car at sunset. Compare the eyebrow and lip movement, the hair against the collar and the contact between the shirt and the jeans.

## Character work

The two leads keep their fitted faces, body rigs and wardrobe. Replacing both heads with one scanned likeness would lose their distinct jawlines, speech keys, eyelid fit and alignment with hats and sunglasses. The new Blender deformation adjusts the lid and cheek planes, philtrum, chin, lip corners and nose on each expression key. The runtime speech control now limits jaw travel during rounded vowels. The two radio portraits were rendered again with these meshes.

The head models use a solid underlying cut with 2,408 and 2,457 guided ribbons. The comb pass tapers the tips, layers the longer waves and recalculates the strand tangents. Separate springs drive the mid-lengths and tips, with opposing motion across the part when Heartbreaker turns. The driver uses a separate response to steering, pitch and open windows.

The fitted Blender drape supplies the resting shirt. A 16-point control cage simulates the lower panel and binding, with time steps up to 1/120 second. The solver limits shear, constrains the inward displacement to the sewn clearance and raises the front contact surface with the thighs. It is a local approximation of the hip and thigh surfaces. Sleeves retain independent springs. The closest residents use the ring solver with a static hip envelope and return to simpler deformation beyond six metres.

The crowd has five torso profiles and seven height settings. The same street identity retains its proportions and palette. New movement blends preserve foot placement and change shoulder movement, stride and arm swing. A nearby speaker can prompt a short greeting. The phone-hand capture drives the hand-to-ear pose.

## Sources and rebuilding

- [Infinite, 3D Head Scan by Lee Perry-Smith](https://github.com/mrdoob/three.js/tree/dev/examples/models/gltf/LeePerrySmith), Infinite-Realities, based on work at www.triplegangers.com. [Source licence](https://raw.githubusercontent.com/mrdoob/three.js/dev/examples/models/gltf/LeePerrySmith/LeePerrySmith_License.txt) under [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). The scan UVs register the high-frequency displacement to the bind-space face. Filtering removes the broad anatomy and produces two relief bands and local contrast. The runtime blends those into normals and roughness away from the eyes and mouth.
- [100STYLE by Ian Mason](https://www.ianxmason.com/100style/) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Adaptations use 60 Hz Xsens recordings, transformed to the local rig, filtered and resampled. The gait loops include a short crossfade. The interaction clips use shoulder-to-elbow and elbow-to-wrist directions, with the ear gesture mirrored. See the [packaged credits](../../assets/ART-CREDITS.txt) and [existing motion sources](../motion/README.md).

| Recording | Zero-based samples, end exclusive | Use |
| --- | --- | --- |
| Proud_FW | 659–734 | Walk |
| Rushed_FR | 473–508 | Run |
| Waving_ID | 548–650 | Stationary greeting |
| Waving_FW | 6292–6394 | Passing greeting |
| OnPhoneRight_ID | 490–806 | Hand to ear |

Use the [portrait build](../portraits/README.md) for the source meshes. Run `docs/detail/players.py` in the Blender Python environment, then `docs/detail/faces.gd` with Godot. Supply the GLB and 4096 displacement JPEG in `.build-tools/cast/scan` and the BVHs in `.build-tools/hd5`. The runtime assets are already built.

```sh
godot --headless --path . --script res://docs/cast/decode.gd
python3 docs/cast/relief.py
godot --headless --path . --script res://docs/surfaces/compile.gd -- --detail relief
python3 docs/cast/motion.py
```

The data scripts require NumPy and SciPy. The portrait compiler also uses Blender. Run `docs/portraits/callers.gd` in the graphical project after changing the heads. The editable Blender file contains heads, hair and facial shape keys. The full body rigs live in the [motion project](../../dist/Gas%20City%20-%20HD5%20Motion.blend).

## Validation

The image comparisons use Godot 4.7.2 and Metal Forward+ on an Apple M5 Max. The **Free roam** group uses gameplay controls, the HUD and the stock camera. The rest use staged views, including speech, walking and the cockpit. The silent 30 fps video uses the playable actors with scripted movement and mouth cues. It is recorded frame by frame and cannot measure gameplay speed.

`views.gd` extends the fixed camera suite. Use a disposable project profile under `.build-tools/test-runs` with the windowed QA project. The `matrix` option selects all nine weather presets. The `tracking` option writes 420 frames at 1600 × 900. The gallery script reads the isolated scene and benchmark profiles. The separate `profile.gd` experiment changes individual effects to locate costs. Only the unmodified game benchmark supplies published frame times.

High retains 2× MSAA, FXAA, 16× anisotropic filtering and four blended shadow cascades in direct light. It filters the shadow maps at a fixed radius. Half-resolution ambient occlusion and indirect light use one blur pass. Screen-space rays cover near objects and a separate world-space trace supplies distant building reflections. Dense cloud cuts out moon shadows. Wet nights use direct lamp lighting and reflections with screen-space indirect light off. The world stays at 2560 × 1440 for the comparisons.

### Native Metal benchmarks

Each pass follows Gust Avenue for six measured seconds with traffic and pedestrians. VSync is on, the game frame cap is off and the render scale is 1.0. These are two full runs per version. The comparison viewer includes the individual frame counts, means and 95th percentiles.

| Light | 3.6.0 FPS | 3.7.0 FPS | 3.7.0 p95 in ms | 3.7.0 slowest 1% in FPS |
| --- | --- | --- | --- | --- |
| Daylight | 67.8 / 64.7 | 77.7 / 76.4 | 14.91 / 17.72 | 60.6 / 53.3 |
| Sunset | 64.3 / 66.2 | 78.0 / 64.6 | 15.26 / 17.77 | 60.3 / 50.6 |
| Rain at night | 59.9 / 61.8 | 77.1 / 62.7 | 14.51 / 18.14 | 60.6 / 46.9 |

Both 3.7 runs averaged above 60 FPS in every light. The second run missed the 16.67 ms frame budget on some frames. Results vary with load, and these passes only cover this route.

### Fullscreen scaling

The output size in the [installed app report](../../dist/Gas%20City%20-%20Cast/Fullscreen/render-report.txt) is the actual viewport texture. A 16∶9 canvas in a 3024 × 1896 window uses 3024 × 1701 pixels. Counting the black bars in the scale calculation previously reduced the world to about 2297 × 1292. Auto now fits the 3D world inside the visible canvas and keeps the HUD at canvas resolution. Fixed High retains native rendering.

The final fullscreen run of version 3.7.0 build 20 rendered the world at 2560 × 1440 with a 3024 × 1701 canvas. The capture dimensions match the report. The separate fullscreen check also switches to an expanded canvas and back.

| Scene | Frames | Average FPS | p95 in ms | Slowest 1% in FPS |
| --- | ---: | ---: | ---: | ---: |
| Daylight | 496 | 82.6 | 14.56 | 65.0 |
| Sunset | 510 | 85.0 | 12.78 | 71.3 |
| Rain at night | 503 | 83.7 | 14.54 | 61.5 |

The installed application passed local signature verification. It is ad hoc signed for local use. The project retains the prior Mac filename so existing shortcuts open this build.
