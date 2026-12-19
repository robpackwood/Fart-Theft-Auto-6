extends RefCounted

# Broad phase for a single pass over the planar simulation. Bins and the
# query buffer are retained only up to the peak number of simultaneous
# actors. A block visited on the last lap holds no references on the next.
const SPAN := 12.0
var lookup: Dictionary[Vector2i, Array] = {}
var bins: Array[Array] = []
var used := 0
var _matches: Array[Node3D] = []

func begin(actors: Array[Node3D]) -> void:
	for i in used:
		bins[i].clear()
	_matches.clear()
	lookup.clear()
	used = 0
	for actor in actors:
		var p := actor.position
		var cell := Vector2i(floori(p.x/SPAN),floori(p.z/SPAN))
		if not lookup.has(cell):
			_open(cell)
		lookup[cell].append(actor)

func _open(cell: Vector2i) -> void:
	if used == bins.size():
		var empty: Array[Node3D] = []
		bins.append(empty)
	lookup[cell] = bins[used]
	used += 1

func moved(actor: Node3D, prior: Vector3) -> void:
	var here := actor.position
	var a := Vector2i(floori(prior.x/SPAN),floori(prior.z/SPAN))
	var b := Vector2i(floori(here.x/SPAN),floori(here.z/SPAN))
	if a == b:
		return
	lookup[a].erase(actor)
	if not lookup.has(b):
		_open(b)
	lookup[b].append(actor)

# Borrowed until the next query. Exact checks stay in the caller, including
# altitude, swept contacts, visibility, injuries and collision priorities.
func around(at: Vector3, radius: float) -> Array[Node3D]:
	_matches.clear()
	var x0 := floori((at.x-radius)/SPAN)
	var z0 := floori((at.z-radius)/SPAN)
	var x1 := floori((at.x+radius)/SPAN)
	var z1 := floori((at.z+radius)/SPAN)
	for x in range(x0,x1+1):
		for z in range(z0,z1+1):
			var cell := Vector2i(x,z)
			if lookup.has(cell):
				_matches.append_array(lookup[cell])
	return _matches
