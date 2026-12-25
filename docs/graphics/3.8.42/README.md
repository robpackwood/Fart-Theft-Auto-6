# Gas City · 3.8.42 beta

## The Finger's expression

![Two daylight angles and a night view, old on top and beta underneath](smile.jpg)

These are crops of the in-game photo camera. The top row shows 3.8.41. The lower row shows the beta. The change applies to the live head in gameplay, dialogue and photos. The other lead and pedestrians retain their own poses.

The old smile pulled the corners up twice. A dark dimple below the lip also made each end look hooked. The new pose narrows both lips together where they meet the cheek. The right side still leads slightly. A broad smile widens the mouth and speech releases the corner adjustment. The skin material puts less shadow on the old, lower crease.

[smile_render](../../../tests/smile_render.gd) traces the projected lip boundary using the live vertex shader. At the photo pose the two corners rose 3.76 and 5.93 mm above the centre in 3.8.41. They rise 2.93 and 4.63 mm in Metal now. The test also checks the seal, teeth and vowels. It and [portrait_render](../../../tests/portrait_render.gd) passed in Forward+ and Compatibility.

For fixed views, copy [expression_views.gd](expression_views.gd) to the tests directory in a development copy and use Godot's `--script res://tests/expression_views.gd` with a temporary profile. The three series show the front, a three-quarter angle and the lips in detail at six smile strengths and during speech. The photo comparison uses [duo_views.gd](../3.8.39/duo_views.gd) with its version guard set to the two builds compared here.
