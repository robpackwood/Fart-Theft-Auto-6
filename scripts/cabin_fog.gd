extends Node3D

# A fixed set of billboards in local vehicle space. No collision queries
# against the street below and no trails left behind the moving vehicle.
const GAS:=preload("res://scripts/gas_plume.gdshader")
static var quad:=QuadMesh.new()
var extent:=Vector3(.92,.716,4.42)
var age:=0.
var volume:=.0
var accent:=.0
var puffs:Array[MeshInstance3D]=[]
var compact:=false

func fill(small:=false)->void:
	compact=small
	if small:extent=Vector3(.516,.269,.787)
	for i in (11 if small else 23):
		var puff:=MeshInstance3D.new()
		puff.mesh=quad
		puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var film:=ShaderMaterial.new()
		film.shader=GAS
		film.set_shader_parameter("wisps",preload("res://assets/materials/vapor.res"))
		film.set_shader_parameter("phase",float(i)*3.71)
		film.set_shader_parameter("age",.36+.077*(i%4))
		puff.material_override=film
		add_child(puff)
		puffs.append(puff)
	hide()

func clear()->void:
	age=.0
	volume=.0
	accent=.0
	hide()

func burst()->void:
	accent=1.
	age=.0

func drift(dt:float,eye:Camera3D,amount:float)->void:
	volume=move_toward(volume,amount,dt*(1.4 if amount>volume else .98))
	accent=maxf(.0,accent-dt*.46)
	age+=dt
	visible=volume+accent>.004
	if not visible:return
	var rot:=global_basis.inverse()*eye.global_basis
	var local_eye:=to_local(eye.global_position)
	for i in puffs.size():
		var u:=i*2.39997
		var swirl:=age*(.33+.07*(i%5))
		var rush:=smoothstep(.0,1.26,age)
		var cloud:=Vector3(cos(u+swirl),sin(u*2.341+age*.59),sin(u+swirl*.39))*extent
		var puff:=puffs[i]
		var r:=.672+.091*(i%3) if compact else 1.377+.219*(i%5)
		if accent>.0 and i<7:
			cloud*=Vector3(.724,1.,.587)*rush
			cloud.y-=(1.-rush)*(.15 if compact else .296)
			r*=.361+rush*.62
		var fade:=smoothstep(.234,.811,cloud.distance_to(local_eye))
		puff.transform=Transform3D(rot.scaled(Vector3.ONE*r),cloud)
		puff.material_override.set_shader_parameter("strength",fade*(.544*volume+accent*(1. if i<7 else .37)))
