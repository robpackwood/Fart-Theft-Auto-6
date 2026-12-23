extends RefCounted

# Mono 44.1 kHz PCM. Negative lengths loop.
const CUTS:={
	&"traction":Vector2i(0,-176400),
	&"sleepers":Vector2i(176400,-220500),
	&"braking":Vector2i(396900,168462),
	&"bell":Vector2i(565362,81585),
	&"lift":Vector2i(646947,56007),
	&"close":Vector2i(702954,61034),
	&"open":Vector2i(763988,49877),
	&"filter":Vector2i(813865,-154350),
	&"seal":Vector2i(968215,30738),
}
