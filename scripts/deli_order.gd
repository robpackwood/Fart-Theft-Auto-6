extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")
# One indexed sub with a wider cut of paper on the longest order. The origin
# sits on the cutting board or tray so all three sizes follow the same grip.
const Prop:=preload("res://scripts/mission_prop.gd")
const ORDER:=preload("res://assets/missions/Hoagie.res")
const JAR:=preload("res://assets/missions/Gherkins.res")
const PORTIONS:=[.62,.81,1.]

static func serve(parent:Node3D,at:Vector3,index:int,material:ShaderMaterial=null)->MeshInstance3D:
	var sub:=Prop.mount(parent,ORDER,material if material else Prop.coating(),at)
	sub.scale=Vector3(PORTIONS[index],.83+.055*index,.94)
	ObjectValues.write(sub, "ink_shift",index*.173)
	return sub

static func stock(parent:Node3D)->void:
	var mat:=Prop.coating()
	for i in 3:
		serve(parent,Vector3([-1.846,-1.283,1.696][i],1.094,.093),i,mat).rotation.y=[-.18,.096,-.026][i]
	for side in [-1,1]:
		var jar:=Prop.mount(parent,JAR,mat,Vector3(2.097*side,1.078,-.225))
		jar.rotation.y=-.295*side
		jar.scale=Vector3.ONE*(1.18 if side==1 else .97)
