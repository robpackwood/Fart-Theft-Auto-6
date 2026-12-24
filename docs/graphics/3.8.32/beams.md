# Dipped headlights in sea fog

The bright centre follows the projector in each car. Light spreads
further onto the right shoulder. A raised headlight on a truck starts
higher than a low coupe's and each pair moves with the suspension.
Broken corners follow the [electrical circuits](circuits.md).

[Street cameras](beam_views.gd) at 2560 × 1440 compare the previous Mac
release with this lighting pass. The final angle uses a front impact.

| 3.8.31 | Dipped beams |
| --- | --- |
| ![](sea-fog-before.jpg) | ![](sea-fog.jpg) |
| ![](scatter-before.jpg) | ![](scatter.jpg) |
| ![](dipped-before.jpg) | ![](dipped.jpg) |
| ![](low-hit-before.jpg) | ![](low-hit.jpg) |

## Build and runtime

- Run [photometry.py](../photometry.py) in the Blender 4.5 Python
  environment with SciPy. In [LowBeam.blend](../sources/LowBeam.blend)
  enable one light collection at a time for both the viewport and render.
  Cycles projects each of three shielded sources onto a card at eight
  metres. The script measures the linear EXR, checks the upper cutoff and
  verge response and packs each normalized result into one channel.
- Run Godot headless with `--script res://docs/graphics/pack_photometry.gd`
  for the mipmapped 768 × 384 texture. Both renderers use the same data.
- [Projection](../../../scripts/lamp_projection.gd) reserves the first
  pair for the player, then keeps nearby traffic and patrols up to ten
  pairs. All ten share one instanced draw. The range is 24 m. Two city
  queries stop each pair independently. The shader clips the camera ray
  to the first opaque surface, integrates six samples through rain or fog
  and adds a short core near each lens. The two obstacle queries approximate
  the shadow edges. A thin object off the central ray can still let light
  through behind it.

## Checks

[Mount tests](../../../tests/lamp_power.gd) compare the projector
positions to all fifteen sets of vehicle optics and exercise the budget.
[GPU measurements](../../../tests/headlamp_render.gd) use five vehicles
with a black screen, one powered corner, a high sample and a blocker.
On the side view against black, mean brightness rose from 0.016 to 0.233
in fog on Metal and from 0 to 0.125 on OpenGL Compatibility. The occluded
and disabled samples read zero on both. Brightness is measured in the
output image and is specific to that renderer.
