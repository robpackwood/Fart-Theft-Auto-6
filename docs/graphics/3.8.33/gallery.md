# Compare the eight graphics changes

Open [the local gallery](../index.html) in a browser from the checkout. All 37 scenes use local images from Godot on Metal. GitHub shows the HTML source online, so the stills below also link directly to the JPEGs.

Drag across a pair or move the slider to compare the same shot at two points in development. Each comparison isolates one change. The chase camera follows the same path with two different camera positions. The pedestrian crossing and the carton handoff are single frames. Use the arrow keys to step through a category and **Full size** to open the image occupying more than half the frame. Choose **Earlier scenes** to return to the previous gallery.

| Scene | Earlier frame | Updated frame |
| --- | --- | --- |
| [Patrol](../index.html#patrol) | [Previous cruiser](../3.8.32/patrol-before.jpg) | [Cruiser](../3.8.32/patrol.jpg) |
| [Pavement](../index.html#pooling) | [Previous surface](../3.8.32/pooling-before.jpg) | [Rain on the avenue](../3.8.32/pooling.jpg) |
| [Cars and drivers](../index.html#hands) | [Earlier pose](../3.8.32/hands-before.jpg) | [Wheel grip](../3.8.32/hands.jpg) |
| [Suspension](../index.html#ride-curb) | [Previous contact](../3.8.32/ride-curb-before.jpg) | [On the curb](../3.8.32/ride-curb.jpg) |
| [Night offices](../index.html#night-block) | [Earlier roofline](../3.8.32/night-block-before.jpg) | [Night block](../3.8.32/night-block.jpg) |
| [Lights and weather](../index.html#stoplight) | [Earlier brake lights](../3.8.32/stoplight-before.jpg) | [Wet street](../3.8.32/stoplight.jpg) |
| [Street life](../index.html#frank) | [Earlier cart](frank-before.jpg) | [Frank & Beans](frank.jpg) |
| [Chase camera](../index.html#chase-turn) | [Earlier framing](chase-turn-before.jpg) | [Corner entry](chase-turn.jpg) |

The [WebKit test](../gallery.swift) checks both collections, thumbnail navigation, URL fragments, the comparison controls, and decoding and matched dimensions for the new images. From the project root on Mac run `swift docs/graphics/gallery.swift` and then `swift docs/graphics/gallery.swift --phone`.
