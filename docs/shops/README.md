# Storefront art

The game ships with three storefront textures plus the pursuit and boat markings baked in `assets`. Regenerate these only after changing art or copy. Run from the repository root with Node and Godot 4.7.2. Use the path to your Godot binary if it is not on PATH.

```powershell
node docs/shops/bake.cjs
godot --headless --path . --script res://docs/shops/pack.gd
godot --windowed --resolution 800x450 --path . --script res://docs/shops/lettering.gd
godot --windowed --resolution 800x450 --path . --script res://docs/shops/fleet.gd
godot --windowed --resolution 800x450 --path . --script res://docs/shops/marine.gd
```

- `stock.cjs` defines the 24 product arrangements. `shelf.cjs` renders each still life. Pass zero-based shop indices to rebuild individual displays, e.g. `node docs/shops/bake.cjs 7 12`. Missing displays are rendered automatically. Rebuild all after changing the renderer.
- `pack.gd` converts the complete sheet into `market_stock.res`. Preview PNGs and intermediate data live in `.build-tools/displays`.
- `lettering.gd` uses an offscreen viewport to typeset `market_cards.res` and `dutch_stamp.res`. Use a graphical session. These were originally baked on Windows with Impact and Georgia. Fonts may change the layout when regenerating elsewhere.
- Keep the order of both sheets aligned with `ISLAND` in `scripts/shop_directory.gd`. Each has four columns and six rows. `scripts/window_goods.gdshaderinc` places them at separate depths. The restaurant stamp is shared by the takeout packaging and the Fart Club canvas.

- `fleet.gd` typesets the municipal shield, side lettering, fleet numbers and motto into `department.res`. The strips line up with mask coordinates in `scripts/vehicle_paint.gdshader`.

- `marine.gd` draws 18 names and the home port into `vessel_names.res`, using a row per vessel. Keep the order consistent with the launches and ferries in `harbor_traffic.gd`.
