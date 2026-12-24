# Sidewalk kitchens

Each of the 25 $4 stands now displays the food on its sign. Walk up to Holy Guac for nachos, Frank & Beans for dogs on a roller grill, or Bun Intended for pork buns in bamboo baskets. The order still gives up to 60 gas. Pins, clerks and collision footprints use the existing corners.

| Previous | Current |
| --- | --- |
| ![Frank and Beans before](frank-before.jpg) | ![Frank and Beans with the canvas valance](frank.jpg) |
| ![The old hot dogs at the nacho stand](guac-before.jpg) | ![Nachos, salsa and guacamole](guac.jpg) |

![Rain at Holy Guac](guac-night.jpg)
![Cabinet, wheel, swivel fork and louvres](vents.jpg)

Captured in Godot on Metal using [the counter cameras](kitchen_views.gd). Daylight and rain share the same geometry. The sign, bulbs and work lights respond to daylight. The canopy hem and piping flex together. Five paint schemes share a single cart mesh. The steel and the fabric sample existing brushed metal and linen maps.

## Rebuild

1. Run [cart.py](../cart.py) with Blender Python from the graphics toolchain. [Pushcart.blend](../sources/Pushcart.blend) contains the named editable parts.
2. Run [specials.py](../specials.py) in the same environment. The 25 collections in [SidewalkSpecials.blend](../sources/SidewalkSpecials.blend) are laid out in five rows. Each export uses the position on the worktop. The name in the generated manifest must match the item sold.
3. Run Godot headless with `--script res://docs/graphics/pack_cart.gd` from the project root. The packer checks vertex bounds, normals, finishes and index counts. It produces [pushcart.res](../../../assets/detail/pushcart.res). Only this resource, the shader and the runtime scripts are needed to draw the carts.

The cart drops from 16,924 to 812 triangles at distance. Each worktop is a second surface with an independent level of detail and a 61 m cutoff. [Quick bites](../../../tests/quick_bites.gd) checks every sign, matching dish, material reuse, counter heights, keyboard and gamepad purchases, staff limits, impact and recovery. The street object, midway, traffic and junction suites cover the surrounding systems.
