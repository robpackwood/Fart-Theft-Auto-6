extends Node3D

# Course-only timing beacons. Twin chequered sails sit outside both
# lanes, with a strip of paint on the asphalt but nothing over the road.
const Press:=preload("res://scripts/press.gd")
const Frame:=preload("res://scripts/coastal_landmarks.gd")
const INK:=Color("19142d")
const WHITE:=Color("fff9df")
const GOLD:=Color("ffbf15")
const MINT:=Color("27dfb9")

func build(island:RefCounted)->void:
	name="IslandTiming"
	var finish:=geometry(GOLD)
	var checkpoint:=geometry(MINT)
	var marks:=StandardMaterial3D.new()
	marks.vertex_color_use_as_albedo=true
	marks.vertex_color_is_srgb=true
	marks.cull_mode=BaseMaterial3D.CULL_DISABLED
	marks.roughness=.64
	marks.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in 4:
		var gate:=MeshInstance3D.new()
		gate.name="Line%d"%i
		gate.mesh=finish if i==0 else checkpoint
		gate.material_override=marks
		gate.visibility_range_end=220.
		gate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var p:Vector2=island.loop[posmod(-96*i,384)]
		var a:Vector2=island.loop[posmod(-96*i+1,384)]
		var b:Vector2=island.loop[posmod(-96*i-1,384)]
		gate.position=Vector3(p.x,0.,p.y)
		gate.rotation.y=atan2(a.x-b.x,a.y-b.y)
		add_child(gate)
		for side in [-1,1]:
			var title:=Label3D.new()
			title.text="GO" if i==0 else "+GAS"
			title.font=Press.typeface(true)
			title.font_size=96
			title.pixel_size=.0075 if i==0 else .005
			title.modulate=WHITE
			title.outline_size=5
			title.outline_modulate=INK
			title.position=Vector3(side*5.99,3.133,.073)
			title.visibility_range_end=140.
			title.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			gate.add_child(title)

func geometry(ink:Color)->ArrayMesh:
	var rig:=Frame.new()
	rig._begin()
	for j in 24:
		for k in 3:
			var pos:=Vector3((j-11.5)*.351,.022,(k-1)*.351)
			var across:=Vector3(.176,0.,0.)
			var along:=Vector3(0.,0.,.176)
			rig._quad(pos-across-along,pos+across-along,pos+across+along,pos-across+along,WHITE if (j+k)%2 else INK)
	for s in [-1,1]:
		rig._box(Vector3(5.99*s,2.27,0.),Vector3(1.14,4.04,.08),INK)
		rig._box(Vector3(5.99*s,4.23,.05),Vector3(1.14,.154,.019),ink)
		for k in 4:
			for j in 2:
				rig._box(Vector3(5.99*s+(k-1.5)*.284,3.69+.284*j,.05),Vector3(.285,.285,.022),WHITE if (j+k)%2 else INK)
		for j in 3:
			var tip:=Vector3(5.58*s,1.11+j*.609,.069)
			for sign_y in [-1,1]:
				rig._quad(tip,tip+Vector3(.41*s,0.,0.),tip+Vector3(.868*s,.316*sign_y,0.),tip+Vector3(.458*s,.316*sign_y,0.),ink)
		rig._box(Vector3(5.99*s,.48,.05),Vector3(1.14,.355,.027),ink)
	return rig._surface.commit()
