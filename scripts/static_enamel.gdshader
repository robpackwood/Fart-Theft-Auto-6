shader_type spatial;
// Fixed hardware shares the same finish but consumes no per-instance slots.
const bool plate_light = false;
const bool license_plate = false;
const bool street_name_plate = false;
const bool bumper_rubber = false;
const bool shop_sign_lit = false;
#include "res://scripts/enamel_finish.gdshaderinc"
