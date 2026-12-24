# Tires under load

| Round tire | With flex |
| --- | --- |
| ![Sedan](rest-before.jpg) | ![Stationary sedan, with contact](rest.jpg) |
| ![Estate](rubber-estate-before.jpg) | ![Estate with contact](rubber-estate.jpg) |
| ![Player tread](tread-before.jpg) | ![Cornering, front right](tread.jpg) |
| ![Player car](contact-before.jpg) | ![Front wheel with lateral and vertical load](contact.jpg) |

Both columns use the 3.8.32 development car, before and after the [rubber shader](../../../scripts/tire_rubber.gdshader) change. The [camera script](rubber_views.gd) keeps the spring input and turn angle fixed.

The tread meets a plane 10 mm below the nominal road. Flex depends on the compression of each corner after travel limits. Turning puts a small shear into the rubber. The letters, grooves and blocks move with the tire. Rim and brake geometry remain rigid. The casing is round in flight. This is a visual approximation and does not change tire grip, wheel speed or the collision hull.

The [GPU test](../../../tests/tire_render.gd) reads the rendered silhouette at three angles and four loads on each of five wheel sizes on Metal and OpenGL. Measured at 1.6 mm above the road, the sedan showed 107 mm under light load, 169 mm at rest and 212 mm under full compression in the first sample. The [wheel travel test](../../../tests/wheel_travel.gd) checks the four load values through turns and after parking for every design.
