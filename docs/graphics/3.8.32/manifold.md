# Cold starts

[Measured exhaust positions](../../../scripts/exhaust_routes.gd) match
thirty tips on thirteen vehicles. The two electric platforms have no
exhaust. A cold motor produces a thin condensate plume that gradually
fades in dry air. Damp air, throttle and wind change how long it remains
visible and where the vapor goes. The brake lamps tint vapor near a
working rear cluster. Damage steam and campaign boosts remain separate.

[Street cameras](manifold_views.gd) show a cold engine in clear daytime,
fog and a night squall. The same script can open the 3.8.31 release.

| 3.8.31 | New exhaust |
| --- | --- |
| ![](steel-tip-before.jpg) | ![](steel-tip.jpg) |
| ![](truck-outlet-before.jpg) | ![](truck-outlet.jpg) |
| ![](pull-away-before.jpg) | ![](pull-away.jpg) |
| ![](pipework-before.jpg) | ![](pipework.jpg) |
| ![](condensation-before.jpg) | ![](condensation.jpg) |

## Assets and performance

1. Run [outlets.py](../outlets.py) with Blender 4.5 Python. The
   [five fittings](../sources/Outlets.blend) have hollow rolled edges,
   inset carbon bands, welds or perforations and a short-range occlusion
   bake. Run Godot headless with [pack_outlets.gd](../pack_outlets.gd).
   Each car gets one indexed bank with a lighter distance mesh.
2. Run [breath.py](../breath.py) with Blender, NumPy and SciPy. It drives
   a short pulse through a 92 mm opening, solves airflow on a 72³ grid
   at 90 steps per second and writes 24 moving boxes of 40³ samples.
   The script projects velocity onto a divergence-free field using a
   Fourier pressure solve, then advects velocity and buoyant density.
   The [Blender timeline](../sources/Manifold.blend) displays a contour
   of each frame. This is a visual approximation of condensed moisture.
3. Run [pack_breath.gd](../pack_breath.gd) with Metal or Compatibility
   rendering for the volume texture. It checks all 960 slices after
   serialization. The density field takes 1,536,000 bytes in R8.
   In [gameplay](../../../scripts/manifold.gd) a single draw handles
   up to five cars and 140 pulses. A new pulse starts on the sprung
   body. After release it retains momentum and drifts in world space.
   The [shader](../../../scripts/manifold.gdshader) interpolates adjacent
   frames and samples density up to the nearest opaque surface. There
   is no fluid solver running during gameplay.

## Checks

- [Manifold](../../../tests/manifold.gd) checks all 30 outlets, parked,
  hidden, burning, submerged and electric vehicles, a teleport, a timer
  wrap, warm idle and cruising. A nine-second run at 20, 60 and 120 Hz
  emitted 256 pulses from the four sports pipes at each rate.
- [GPU readback](../../../tests/manifold_render.gd) measures plume
  motion on a black background. After 0.341 seconds, crosswind shifted
  the centroid 34 pixels on Metal and 35 on OpenGL Compatibility in a
  480 × 270 viewport. Both occluded and expired samples returned zero.
