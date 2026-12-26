extends RefCounted

# Object values live on the geometry for gameplay queries, door transfers
# and showroom copies on every renderer. On GL they also need to reach the
# material, since the GPU has no room for a city of instance uniform blocks.
# Override only the draw RID. The nodes and the game's lighting, paint and
# weather controllers keep their original material references.
static var _compat := RenderingServer.get_current_rendering_method() == "gl_compatibility" and DisplayServer.get_name() != "headless"
static var _waiting := {}
static var _active := {}
static var _sources := {}

# Only opt in at creation, for materials with an explicit set of live
# uniforms. Immutable textures and per-draw overrides still bind normally.
const LIVE := &"_live_draw_parameters"

static func watch(material: ShaderMaterial, parameters: Array[StringName]) -> void:
	if RenderingServer.get_current_rendering_method()=="gl_compatibility":
		material.set_meta(LIVE, parameters)

class Source:
	var base: ShaderMaterial
	var copies := {}
	var previous := {}
	var keys: Array[StringName] = []
	var watched: Array[StringName]

	func _init(material: ShaderMaterial) -> void:
		base = material
		for property in base.shader.get_shader_uniform_list():
			var key := StringName(property.name)
			keys.append(key)
			previous[key] = base.get_shader_parameter(key)
		watched = base.get_meta(LIVE, keys)

	# ShaderMaterial does not emit changed on uniform edits. Check each
	# original material once, independent of how many draws share it.
	func sync() -> void:
		for key in watched:
			var value: Variant = base.get_shader_parameter(key)
			if previous[key] == value:
				continue
			previous[key] = value
			for copy: ShaderMaterial in copies:
				if not copies[copy].has(key):
					copy.set_shader_parameter(key, value)

class Draw:
	var material: ShaderMaterial
	var source: Source

class Item:
	var values := {}
	var surfaces := {}

const DATA := &"_draw_values"

static func read(node: GeometryInstance3D, key: StringName) -> Variant:
	if not _compat:
		return node.get_instance_shader_parameter(key)
	return node.get_meta(DATA, {}).get(key)

static func write(node: GeometryInstance3D, key: StringName, value: Variant) -> void:
	if not _compat:
		node.set_instance_shader_parameter(key, value)
		return
	# Even writing a name absent from the shader can reserve a GL block.
	# Keep values through reparenting, including construction off tree.
	if not node.has_meta(DATA):
		node.set_meta(DATA, {})
		node.tree_entered.connect(_queue.bind(node))
		node.tree_exiting.connect(_forget.bind(node.get_instance_id()))
	var values: Dictionary = node.get_meta(DATA)
	values[key] = value
	if node.is_inside_tree():
		_queue(node)

# Setting material_override, even back to the same material, overwrites
# the GL draw's private RID. Keep that binding when only the mesh changed.
# Recreate it when the base changes, even if the values stay identical.
static func override_material(node:GeometryInstance3D,material:Material)->void:
	if node.material_override==material:return
	node.material_override=material
	if _compat and node.has_meta(DATA) and node.is_inside_tree():
		_forget(node.get_instance_id())
		_queue(node)

static func _queue(node: GeometryInstance3D) -> void:
	if _waiting.is_empty() and not RenderingServer.frame_pre_draw.is_connected(_flush):
		RenderingServer.frame_pre_draw.connect(_flush)
	_waiting[node.get_instance_id()] = true

static func _release(draw: Draw) -> void:
	var source := draw.source
	source.copies.erase(draw.material)
	if source.copies.is_empty():
		_sources.erase(source.base)

static func _forget(id: int) -> void:
	_waiting.erase(id)
	if not _active.has(id):
		return
	var item: Item = _active[id]
	for draw: Draw in item.surfaces.values():
		_release(draw)
	_active.erase(id)

static func _bind(node: GeometryInstance3D, item: Item, slot: int, base: ShaderMaterial, changes: Dictionary) -> void:
	var draw: Draw = item.surfaces.get(slot)
	if draw and draw.source.base != base:
		_release(draw)
		item.surfaces.erase(slot)
		draw = null
	if not base or not base.shader:
		return
	if not draw:
		if not _sources.has(base):
			_sources[base] = Source.new(base)
		var source: Source = _sources[base]
		if not source.keys.any(func(key): return item.values.has(key)):
			if source.copies.is_empty():
				_sources.erase(base)
			return
		draw = Draw.new()
		draw.source = source
		draw.material = base.duplicate()
		item.surfaces[slot] = draw
		source.copies[draw.material] = item.values
		changes = item.values
		if slot == -1:
			RenderingServer.instance_geometry_set_material_override(node.get_instance(), draw.material.get_rid())
		else:
			RenderingServer.instance_set_surface_override_material(node.get_instance(), slot, draw.material.get_rid())
	for key in changes:
		if draw.source.previous.has(key):
			draw.material.set_shader_parameter(key, changes[key])

static func _flush() -> void:
	for source: Source in _sources.values():
		source.sync()
	for id: int in _waiting:
		var node := instance_from_id(id) as GeometryInstance3D
		if not node:
			continue
		if not _active.has(id):
			_active[id] = Item.new()
		var item: Item = _active[id]
		var values: Dictionary = node.get_meta(DATA)
		var changes := {}
		for key in values:
			if not item.values.has(key) or item.values[key] != values[key]:
				changes[key] = values[key]
		item.values.merge(changes, true)
		if node.material_override:
			_bind(node, item, -1, node.material_override as ShaderMaterial, changes)
		elif node is MeshInstance3D:
			for slot in node.get_surface_override_material_count():
				_bind(node, item, slot, node.get_active_material(slot) as ShaderMaterial, changes)
	_waiting.clear()
	if _active.is_empty():
		RenderingServer.frame_pre_draw.disconnect(_flush)
