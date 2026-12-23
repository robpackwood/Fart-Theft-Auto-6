extends RefCounted

# Simulation, route lengths and saved records stay in SI units. Convert
# only at the display boundary, before any rounding or padding.
const METRES_PER_YARD := 0.9144
const METRES_PER_MILE := 1760.0 * METRES_PER_YARD

static func mph(metres_per_second: float) -> float:
	return absf(metres_per_second) * 3600.0 / METRES_PER_MILE

static func yards(metres: float) -> float:
	return metres / METRES_PER_YARD

static func distance(metres: float) -> String:
	return "%d yd" % roundi(yards(metres)) if is_finite(metres) else ""

# Countdown labels must not announce the finish while still approaching.
static func remaining(metres: float) -> String:
	return "%d yd" % ceili(yards(maxf(0.0, metres)))
