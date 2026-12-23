extends RefCounted

const PHOTOS := [
	preload("res://assets/materials/island_tree_01_leaves_diff.jpg"),
	preload("res://assets/materials/pachira_aquatica_01_leaves_diff.jpg"),
	preload("res://assets/materials/jacaranda_tree_leaves_diff.jpg"),
]
const CUTOUTS := [
	preload("res://assets/materials/island_tree_01_leaves_alpha.jpg"),
	preload("res://assets/materials/pachira_aquatica_01_leaves_alpha.jpg"),
	preload("res://assets/materials/jacaranda_tree_leaves_alpha.jpg"),
]
const NORMALS := [
	preload("res://assets/materials/island_tree_01_leaves_nor_gl.jpg"),
	preload("res://assets/materials/pachira_aquatica_01_leaves_nor_gl.jpg"),
	preload("res://assets/materials/jacaranda_tree_leaves_nor_gl.jpg"),
]

const TREES := preload("res://assets/detail/broadleaf.res")
# Three street species, a mature garden tree, and two low borders.
var crowns: Array[ArrayMesh] = []
var trunks: Array[ArrayMesh] = []
var finishes: Array[ShaderMaterial] = []

func build() -> void:
	crowns.assign(TREES.get_meta("crowns"))
	trunks.assign(TREES.get_meta("trunks"))
	for species in 3:
		var finish := ShaderMaterial.new()
		finish.shader = preload("res://scripts/foliage.gdshader")
		if RenderingServer.get_current_rendering_method()=="forward_plus":
			finish.set_shader_parameter("leaf_cells",preload("res://assets/detail/lamella.res"))
		finish.set_shader_parameter("photo", PHOTOS[species])
		finish.set_shader_parameter("cutout", CUTOUTS[species])
		finish.set_shader_parameter("relief", NORMALS[species])
		finish.set_shader_parameter("fern", species == 2)
		finishes.append(finish)
