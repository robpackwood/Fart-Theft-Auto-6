# Rear passenger in Whoever Smelt It

The mission camera still requested the old one-piece visitor mesh. With the new [seated clothing](../3.8.32/commuters.md), that stopped setup before the controls and the picture could appear. Barry now wears the seated henley with his original color and face. His body follows the rear passenger seat 953 mm behind the front row. His pose stays independent of the front passenger slot.

The inset reuses the patrol interior in a separate 384 × 206 viewport. The camera sits behind the grille, with the modeled headrest and backrest fixed while Barry reacts. The camera shuts down when the job is suspended or finished.

| Speaking | Flinching |
| --- | --- |
| ![Barry talking](rear-bench.jpg) | ![Barry reacting](rear-flinch.jpg) |

[Camera check](booking_views.gd) captures the two frames on Metal and OpenGL in an isolated profile. [Mission test](../../../tests/alibi.gd) verifies the rear seat position, the driver and passenger slots, the shared geometry, checkpoint resume and shutdown.
