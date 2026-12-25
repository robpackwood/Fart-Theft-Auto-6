# Gas City · 3.8.41

## Pull My Finger

![Finger in the back-to-back pose](finger.png)

The male lead's smile now follows the lip line through both corners. It releases when he talks. The jaw tapers toward the chin with less forward projection and softer highlights. His head sits closer to level in the back-to-back photo.

Run [portrait_render](../../../tests/portrait_render.gd) in Forward+ and Compatibility. It checks the closed half-smile, speech, cheeks, blink and full grin. Use `-- --save` to keep the portrait views in the test profile.

## Wedding cake

![Vanilla tiers with chocolate and piped roses](cake.jpg)

The original mesh had baked shadows under the flowers that stretched all the way down the icing. The material now uses the hue of the vertex paint to separate vanilla from the roses, preserves the modelled piping and gives only the raised band a chocolate glaze. The display cake and loose tiers use the same shader. [Street tests](../../../tests/street.gd) check the three tiers, their finish and the detachable topper.
