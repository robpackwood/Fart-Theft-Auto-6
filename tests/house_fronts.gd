extends RefCounted

static func verify(city:Node3D,registry:RefCounted)->bool:
	var island:RefCounted=city.island
	var street:RefCounted=island.suburbs
	var attic:RefCounted=city._frontage._attic
	var roofs:=0
	for node:MultiMeshInstance3D in city.find_children("Dormer","MultiMeshInstance3D",true,false):
		roofs+=1
		for key:StringName in attic.layouts:
			var member:=node.get_parent().get_node_or_null(NodePath(key)) as MultiMeshInstance3D
			if not member or member.multimesh!=attic.layouts[key] or member.position!=node.position:return false
			var shadow:=String(key).ends_with("Shadow")
			if shadow and member.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:return false
			if not shadow and (member.material_override!=attic.material or member.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF):return false
			if member.multimesh.instance_count!=(12 if String(key).begins_with("Dormer") else 2):return false
	if roofs!=11:return false
	print("DATA ",roofs*12," roof windows, ",roofs*2," twin flues")
	var fittings:={}
	var cooling:={}
	var good:=true
	var fan_count:=0
	var addresses:={}
	var live:=DisplayServer.get_name()!="headless"
	for entry:Dictionary in registry.fronts:
		if entry.zone=="house" and entry.trade!="Apartment":
			addresses[registry.grid(entry.step)]=int(entry.title.get_slice(" ",0))
	if addresses.size()!=219:return false
	for tile:Vector2i in street.houses:
		var c:Color=street.plate(tile)
		var n:=roundi(c.r*9.)*1000+roundi(c.g*9.)*100+roundi(c.b*9.)*10+roundi(c.a*9.)
		if tile==street.ADDRESS and n!=0:return false
		if tile!=street.ADDRESS and (n!=addresses.get(tile,-1) or n<100 or n>9999):return false
	var counts:=[0,0,0,0]
	var maps:Resource=preload("res://assets/detail/shingles.res")
	for key in ["Slate","Pantile"]:
		var image:Texture2D=maps.get_meta(key)
		good=good and image!=null and image.get_size()==Vector2(1024.,1024.)
		good=good and street.paint.get_shader_parameter("slate_courses" if key=="Slate" else "pantiles")==image
		if key=="Slate":good=good and city._frontage._finish.get_shader_parameter("slate_courses")==image
	var expected:Texture2DArray=preload("res://assets/detail/drapery.res")
	good=good and street.paint.get_shader_parameter("drapery")==expected
	for part:MultiMeshInstance3D in city.get_node("GulfOfGas").find_children("*","MultiMeshInstance3D",true,false):
		var style:int=street.FITTINGS.find(part.name)
		var fan:=part.name==&"HouseCoolers"
		if style<0 and not fan:continue
		good=good and part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mesh:=part.multimesh
		var shadow:MultiMeshInstance3D
		if fan:
			fan_count+=mesh.instance_count
			good=good and mesh.mesh==city.boulevard.CONDENSER and part.material_override==city.boulevard.cooling
		else:
			shadow=part.get_parent().get_node_or_null(String(part.name)+"Shadow")
			good=good and shadow!=null and shadow.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			good=good and part.material_override==street.joinery and mesh.mesh==street.PORCHES.get_meta(part.name)
			good=good and shadow.multimesh.mesh==mesh.mesh.get_meta("caster") and shadow.multimesh.instance_count==mesh.instance_count
			counts[style]+=mesh.instance_count
		# Godot discards the per-instance buffers in the headless renderer.
		if not live:continue
		for i in mesh.instance_count:
			var t:=mesh.get_instance_transform(i)
			var tile:=Vector2i(floori(t.origin.x/23.),floori(t.origin.z/23.))
			good=good and street.houses.has(tile)
			if not good:break
			var location:Vector2=island.lots[tile].get_center()
			var base:=Vector3(location.x,0,location.y)
			var front:Vector3=street.facings[tile]
			if fan:
				var anchor:=base-front*4.196+Vector3.UP.cross(front)*.763+Vector3.UP*2.311
				good=good and t.origin.distance_to(anchor)<.002 and t.basis.z.dot(front)<-.999
				good=good and not cooling.has(tile)
				cooling[tile]=true
			else:
				good=good and street.styles[tile]==style and t.origin.distance_to(base)<.002 and t.basis.z.dot(front)>.999
				good=good and t.is_equal_approx(shadow.multimesh.get_instance_transform(i)) and not fittings.has(tile)
				good=good and mesh.get_instance_custom_data(i).is_equal_approx(street.plate(tile))
				fittings[tile]=true
	print("DATA house fittings ",counts,", ",fan_count," outdoor fans, ",addresses.size()," numbered plates",(", %d transforms verified"%fittings.size()) if live else "")
	if counts!=[60,56,55,49] or fan_count!=220:return false
	if live and (fittings.size()!=220 or cooling!=fittings):return false
	return good
