# The counter crew

Six clerks share the 25 [street kitchens](kitchens.md). Each has a tailored shirt and an apron with neck straps, brass rings, pencil pocket, waist ties and a divided pouch. During a lull they check their worktop. When an order goes through the clerk looks up, replies and lifts a checked carton by its handles. A full tank or an unpaid order gets a reply without a carton. These gestures use the existing captions, with no new audio.

| Preparing | Handing over the order |
| --- | --- |
| ![Checking the worktop](vendor-prep.jpg) | ![Lifting the carton](vendor-serve.jpg) |

![Apron fitting with the cart hidden](vendor-fit.jpg)

The [Metal inspection replay](service_views.gd) cycles all six people at the same corner. The last view hides the cart to check the whole apron.

[Apron.blend](../sources/Apron.blend) has a collection for each fit. Rebuild with [apron.py](../apron.py), then run Godot headless with `--script res://docs/graphics/pack_apron.gd`. The [packer](../pack_apron.gd) checks the build and skin and assigns the same bones and transition heights as the shirt. The work garment takes one draw and switches from 4,574 to 380 triangles.

[Service animation](../../../scripts/vendor_service.gd) solves the shoulder, elbow and hand against each counter in local coordinates. It runs inside 24 m. A displaced cart releases the arm, gaze and package before the clerk flees. A returning clerk never carries an order from the previous assignment. The box reuses the delivery carton without the restaurant stamp. The original stamped restaurant version remains the default.

[The cart test](../../../tests/quick_bites.gd) checks all six fits, 75 samples per handoff across the rear lip and burner, refused purchases, successful orders, a car strike, staff recycling and the distance cutoff.
