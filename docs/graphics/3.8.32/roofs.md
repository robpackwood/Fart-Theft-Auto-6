# Rooftops on the middle towers

The four [Blender models](../sky_decks.py) use 40 office roofs between
30 and 54 m, plus the 121 existing crowned buildings. All use the same
habitable floor heights, balcony placements and map coordinates.
Addresses select an outline once and keep it at every view distance.
The four new models share the existing rooftop material. All 161 use
53 instanced batches around the island, up from 35.

| Blender assembly | Addresses | Triangles near / medium / distant |
| --- | ---: | ---: |
| [Copper cupola with fluted lantern glass](../sources/CopperLantern.blend) | 8 | 10068 / 3480 / 456 |
| [Supper club under a swept canopy](../sources/SkyTable.blend) | 11 | 5874 / 2088 / 364 |
| [Relay with dishes and a service ladder](../sources/RelayHouse.blend) | 11 | 4588 / 2480 / 404 |
| [Ribbed garden conservatory](../sources/Orangery.blend) | 10 | 4990 / 2172 / 348 |

All illuminated rooftop glass now uses the [city reflection grid](reflections.md)
near the camera when enabled. The restaurant and garden have recessed
[interiors](suites.md). When a district loses power the lights switch
off. The windows can still reflect the sky.

| 3.8.31 | [Same game camera](rooftop_views.gd) |
| --- | --- |
| ![](copper-roof-before.jpg) | ![](copper-roof.jpg) |
| ![](sky-table-before.jpg) | ![](sky-table.jpg) |
| ![](radio-deck-before.jpg) | ![](radio-deck.jpg) |
| ![](winter-garden-before.jpg) | ![](winter-garden.jpg) |
| ![](night-block-before.jpg) | ![](night-block.jpg) |

## Rebuild and verify

Use Blender 4.5 Python and Godot from the root.

```sh
python docs/graphics/sky_decks.py
godot --headless --path . --script res://docs/graphics/import.gd -- CopperLantern SkyTable RelayHouse Orangery
```

The mesh importer rejects differences in case from an existing asset
and checks the type before saving over an existing model.
[Island tests](../../../tests/island.gd) checked counts, addresses,
bounds and distance levels. [Skyline tests](../../../tests/skyline_render.gd)
measured the change in brightness at six roof types on Metal and OpenGL
Compatibility with power off and on.
