# Hairlines and faces in the street

These [game frames](resident_views.gd) compare the same person in the same outfit and light. The new column includes [eye and lid fitting](gaze.md), [neck work](skin.md) and the [hair shadow](hairshade.md).

| 3.8.31 | 3.8.32 |
| --- | --- |
| ![Ponytail](temples-before.jpg) | ![Short hairs in front of the tie](temples.jpg) |
| ![Short hair](barber-before.jpg) | ![Short curls](barber.jpg) |
| ![Side part in speech](part-before.jpg) | ![Swept fringe](part.jpg) |
| ![Resting face](fit-before.jpg) | ![Cheeks and gaze at rest](fit.jpg) |
| ![Speaking](speech-before.jpg) | ![Speaking](speech.jpg) |

The [Blender fitting script](../partings.py) samples the outer hair and casts rays onto the fitted head for each of six cuts. The hair follows the forehead, clears the temples and ends at different lengths within each small group. The three swept styles gain 720 strands each. The two ponytails and a close crop each gain 550. Their 6,600 to 8,640 additional triangles only appear on the near groom. They share the current material and draw. The same cut and tint follow a person into a seat. Drivers and walkers can wear either the close curls or smooth version of the short fringe.

[Portrait shading](../../../scripts/portrait.gdshader) also narrows the outer comb, varies the direction and density at the part, and deforms the fine and coarse hairs together. Hair shade is calculated against the new guides and the fitted crown. The bake now looks for the resident haircut intermediates after the sculpted layer, ahead of the original raw strands. This also updates the light received under the short curls.

The long-haired pedestrian uses a fitted head. The additional cheek and jaw variation applied to other pedestrians was widening the face a second time. The new fit tapers that variation and keeps the teeth with the lip corners. The inner cheek has its own dark lining when the mouth opens at an angle. [Skin shading](../../../scripts/portrait_skin.gdshaderinc) retains scan detail while reducing the oversized highlights under the mouth and on the chin.

## Check the work

The [hair bake instructions](hairshade.md) generate the six detailed cuts automatically. The packer compares every original hair and beard point with the installed comb before saving. [Head tests](../../../tests/portraits.gd) inspect the width and taper of the strands, their unit tangents and the stability of the style on foot and in a car.
