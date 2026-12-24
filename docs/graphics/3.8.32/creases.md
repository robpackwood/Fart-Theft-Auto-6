# Collision damage

The game samples the same deformation at each joint between paint,
trim, glass and lenses. Compression moves the bumper inward. A fold
lifts the hood more than the trunk and tapers off below the window.
A loose section of the apron flutters with speed. Scored paint now
stays near the contact patch. Overlapping strikes deepen a dent
without adding several full panel displacements together.

The registration plate stays rigid on three supports. The mount samples
both edges as well as the centre. This is solved on impact or repair,
then the suspension moves it with the rest of the body.

[Same sequence of impacts](dent_views.gd) on this round's vehicles
before and after correcting the panel deformation. Lens output is
tested separately.

| Prior bending | Revised |
| --- | --- |
| ![](fold-gt-before.jpg) | ![](fold-gt.jpg) |
| ![](fold-plate-before.jpg) | ![](fold-plate.jpg) |
| ![](fold-patrol-before.jpg) | ![](fold-patrol.jpg) |
| ![](fold-bean-before.jpg) | ![](fold-bean.jpg) |
| ![](fold-wagon-before.jpg) | ![](fold-wagon.jpg) |

## Checks

- [GPU checks](../../../tests/crumple_render.gd) passed on Metal and
  OpenGL Compatibility. At three length ratios, 24 draws sample four
  heights per car. The two body coordinate systems agree within 0.1 mm.
  The rear deck stayed below 119 mm of rise even on overlapping hits.
  A single hard hit compressed the sampled reinforcement about 292 mm.
- [Impacts](../../../tests/impacts.gd) checks repeated impacts on a
  banked car, repair while pitched and the final return to the factory
  mounting points. The wreck and rollover suites passed as well.
