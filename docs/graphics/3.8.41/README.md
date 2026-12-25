# Gas City · 3.8.41

## Pull My Finger

![Finger in the back-to-back pose](finger.png)

The male lead's smile now follows the lip line through both corners. It releases when he talks. The jaw tapers toward the chin with less forward projection and softer highlights. His head sits closer to level in the back-to-back photo.

Run [portrait_render](../../../tests/portrait_render.gd) in Forward+ and Compatibility. It checks the closed half-smile, speech, cheeks, blink and full grin. Use `-- --save` to keep the portrait views in the test profile.

## Wedding cake

![Vanilla tiers with chocolate and piped roses](cake.jpg)

The original mesh had baked shadows under the flowers that stretched all the way down the icing. The material now uses the hue of the vertex paint to separate vanilla from the roses, preserves the modelled piping and gives only the raised band a chocolate glaze. The display cake and loose tiers use the same shader. [Street tests](../../../tests/street.gd) check the three tiers, their finish and the detachable topper.

## Approaching the city

- High quality uses a screen-space mesh error of 1.32 pixels, down from 1.82. Balanced uses 1.88, down from 2.2. Tower frames, crowns, mechanical rooms and upper-floor assemblies retain detail farther out.
- Island fittings now account for the distance from a sector’s centre to its edge. Forward+ fades fittings, shopfront details and elevated track ties over a distance band. The palm near mesh follows the grove’s visibility decision. Compatibility uses aligned bounds and a single switch at the same position for both meshes.
- Detailed car bodies stay in view to 45 m. Wheel detail stays to 31 m. The one-piece distant model takes over at 67 m for cars and 47 m for wagons. Forward+ blends the entire assembly through that transition. Traffic still disappears before its recycling radius.

Run [street_visibility](../../../tests/street_visibility.gd), fleet, rush and recycle with Test-GasCity.ps1. [motor_render](../../../tests/motor_render.gd) checks the actual switch with wheel markers under both renderers.

### Reviewing camera movement

Run [continuity.py](continuity.py) with the original and new negatives directories in the [film environment](../../overnight/film/README.md). The script measures local luminance changes outside the preceding and following frames’ neighbourhoods on four 640 × 360 camera paths. Check those frames by eye. A passing column or the end of a train crossing bright sky also produces a large change.

The red bridge approach showed a visible improvement. The lamp's metal cage is present as it enters view, where the old light started as a blank bright block. The largest local change on this move fell from 24.03 to 12.79 grey levels. The two train paths were nearly unchanged and the aerial maximum increased from 3.55 to 4.41. These are specific shot checks. Mesh changes, moving occluders and fine detail can still be visible.

## Build 64 checks

The two desktop packs contain the same 8,565 game files. The Mac bundle passed signature verification and the Windows ZIP matched the extracted files. The Windows pack ran on this Mac through Godot's Compatibility renderer. Native Windows and physical iPhone playback remain untested.

The two-minute trailer uses 93 shots from 20 recordings of this build. The in-game Metal player matched the frames at 17, 57, 77 and 117 seconds and restored the menu, music and story state at 120.01 seconds. Both 1080p MP4s contain 3,600 frames and 5,760,000 audio samples per channel. During a cold Metal compile the real-time playback monitor missed frames. Repeating after compilation captured every frame in both MP4s at normal speed.
