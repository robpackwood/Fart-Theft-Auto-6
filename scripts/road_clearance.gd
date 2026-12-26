extends RefCounted

# Separate static broad phases for foot traffic and bumper probes.
# One bit per square metre, 384 KiB per radius. A set bit
# always falls back to the ordinary continuous collision checks.
const Island := preload("res://scripts/island.gd")
const River := preload("res://scripts/river.gd")
const HALF_X := 1024
const HALF_Z := 768
const STRIDE := (2 * HALF_X) / 32
const PAD := 0.015
var blocked := PackedInt32Array()
var active := false

func _init() -> void:
	blocked.resize(STRIDE * 2 * HALF_Z)

# Prop removal can leave conservative bits behind. Restoring a prop is
# safe and needs no storage or reindexing. New shapes are marked on entry.
func cover(rect: Rect2) -> void:
	var x0 := maxi(0, floori(rect.position.x - PAD) + HALF_X)
	var z0 := maxi(0, floori(rect.position.y - PAD) + HALF_Z)
	var x1 := mini(2 * HALF_X - 1, floori(rect.end.x + PAD) + HALF_X)
	var z1 := mini(2 * HALF_Z - 1, floori(rect.end.y + PAD) + HALF_Z)
	if x0 > x1 or z0 > z1:
		return
	for word in range(x0 >> 5, (x1 >> 5) + 1):
		var first := maxi(x0 - word * 32, 0)
		var last := mini(x1 - word * 32, 31)
		var bits := ((1 << (last - first + 1)) - 1) << first
		for z in range(z0, z1+1):
			blocked[z * STRIDE + word] |= bits

func bake(city: Node3D, radius: float) -> void:
	for bounds: Rect2 in city.island.lots.values():
		cover(bounds.grow(radius))
	for trunk: Vector2 in city.island.palms.values():
		cover(Rect2(trunk,Vector2.ZERO).grow(radius+0.23))
	for x in range(-city.HALF_CITY, city.HALF_CITY):
		for z in range(-city.HALF_CITY, city.HALF_CITY):
			var tile := Vector2i(x,z)
			if tile in city.PLAZAS:
				cover(Rect2(Vector2(tile)*city.BLOCK,Vector2.ONE*city.BLOCK).grow(radius))
			elif city._has_standard_building(tile):
				cover(city._building_bounds(tile, radius))
	active = true

func empty_sweep(a: Vector2, b: Vector2, water: bool) -> bool:
	var size := b-a
	if size.x>10.0 or size.y>10.0:
		return false
	# Keep bridge rails and riverbanks on their analytic path.
	if a.x <= River.AXIS + 21.0 and b.x >= River.AXIS - 21.0:
		return false
	var start := floori(a.x) + HALF_X
	var end := floori(b.x) + HALF_X
	var top := floori(a.y) + HALF_Z
	var bottom := floori(b.y) + HALF_Z
	if start < 0 or end >= 2*HALF_X or top < 0 or bottom >= 2*HALF_Z:
		return false
	# The coast field varies by less than four metres per metre. Bound
	# the whole box by its centre sample, and leave the surf to open_at.
	if not water:
		var centre := (a+b)*.5
		if maxf(absf(centre.x),absf(centre.y))>320. and Island.inland(centre)<4.+2.*size.length():
			return false
	var col := start >> 5
	if start == end and top == bottom:
		return (blocked[top * STRIDE + col] & (1 << (start & 31))) == 0
	var mask := ((1 << (end-start+1)) - 1) << (start & 31)
	var other := mask >> 32
	mask &= 0xffffffff
	for z in range(top, bottom+1):
		var offset := z*STRIDE + col
		if blocked[offset] & mask or (other and blocked[offset+1] & other):
			return false
	return true
