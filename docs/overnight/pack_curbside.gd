extends "res://docs/overnight/pack_streetkit.gd"

const BOXES:={
	"Litter":AABB(Vector3(-.262,.149,-.276),Vector3(.524,.85,.552)),
	"EveningDraft":AABB(Vector3(-.371,.149,-.276),Vector3(.742,1.017,.582)),
}
func _initialize()->void:pack(BOXES,"curbside")
