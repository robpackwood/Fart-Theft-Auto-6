# Civilian body panels

These [game cameras](pressing_views.gd) use the same paint, position, daylight and lens with both builds. Each pair shows the complete car, including its [lights](optics.md), [cabin](cabins.md) and the [pavement](paving.md).

| 3.8.31 | New close model |
| --- | --- |
| ![GT](fastback-before.jpg) | ![Flared wings, hood vents and a continuous lower bumper](fastback.jpg) |
| ![Sedan](sedan-door-before.jpg) | ![Door shuts and shadow beneath the pulls](sedan-door.jpg) |
| ![V12 flank](inlet-before.jpg) | ![Sculpted V12 intake](inlet.jpg) |
| ![V12 rear](rear-quarter-before.jpg) | ![Brake housing, quad pipes, deck and lettering](rear-quarter.jpg) |
| ![SUV](hatch-before.jpg) | ![Liftgate and rear glass](hatch.jpg) |
| ![Utility](spare-before.jpg) | ![Full spare carrier and tailgate hardware](spare.jpg) |
| ![Pickup nose](pickup-corner-before.jpg) | ![Grille, crash bar, running boards and wheel arches](pickup-corner.jpg) |
| ![Pickup bed](hauler-before.jpg) | ![Rolled tailgate, cover and raised model lettering](hauler.jpg) |

## Workshop

The [Blender generator](../../overnight/pressings.py) derives each panel from a cross section of the corresponding street model. Door gaps, fender lips, roof fittings, badge locations and rocker panels follow the contours. The light units meet the metal at the same hard points as the [lower detail bodies](../../../scripts/coachwork.gd). Bumpers turn back onto the fender and taper into it. The crease and shoulder on each flank give the paint a moving highlight.

The [contact bake](../../overnight/coach_cavity.py) fires 36 cosine-weighted rays per distinct position and normal against a Blender BVH of the closed body. The radius is 155 mm. Shading under a pull or a grille remains local to the panel. Paint and trim use vertex alpha for that exposure, so the material needs no extra texture. Glass, tires and occupants are excluded. The hinges carry the baked values with the cut doors. The pattern, Blender and packing commands are listed in [the optics build](optics.md).

## Checks

- [Body probes](../../../tests/pressings.gd) check the exported normals and vertex colours, cast through both door skins and sweep tire and registration clearances on all eight bodies.
- [Lighting tests](../../../tests/optics_render.gd) check visibility through the finished assembly on Metal and OpenGL. [Boarding](../../../tests/boarding.gd) checks the door cuts and mounted mirrors.
- The closed bodies use five surfaces each with a second set of indices for distance. The near bodies range from 41,401 to 50,960 triangles, including glass, lamps, trim and badges. The cap is 54,000. No change to the physics wheelbase or registration location is required.
