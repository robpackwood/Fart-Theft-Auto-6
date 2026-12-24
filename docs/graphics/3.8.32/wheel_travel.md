# Room for the tires

| 3.8.31 | Fitted wheels |
| --- | --- |
| ![Original front](beater-front-before.jpg) | ![Clear arch above front tire](beater-front.jpg) |
| ![Original rear](beater-rear-before.jpg) | ![Clear arch above rear tire](beater-rear.jpg) |

The [in-game cameras](wheel_views.gd) use the same street and parked cars in the Mac pack and the development project. The two vintage shells have smaller openings than the modern cars. Both now use 298 mm rolling radii, a narrower tread and the original track width of the donor. The brake saddles, wheel shadows and distant tires follow the revised positions.

The lowered cargo floor in [the estate](../../../scripts/vehicle_wagon.gd) now has wheel tubs under the outer seat cushions. Regenerate both hinged body halves with the [cabin packer](../pack_traffic_cabins.gd) when changing the floor.

[Wheel travel tests](../../../tests/wheel_travel.gd) use the live axle locations, including the estate's 106 mm wheel inset. They trace 27 vertical segments through each of 60 wheel wells. The checks compare each result with a circular tread envelope. This measures static vertical travel near the tread centre, independent of steering.

| Designs | Minimum space at rest |
| --- | ---: |
| Rust Bucket and Last | 59 mm |
| Estate | 38 mm |
| Four large civilian vehicles | 68 mm |
| Sedan, Jet, Vortex and Lil Rip | 49 mm |
| BEAN-01 | 48 mm |
| Cruiser and interceptor | 47 mm |
| Patrol utility | 65 mm |
