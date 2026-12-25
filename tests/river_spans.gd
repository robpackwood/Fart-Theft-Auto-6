extends RefCounted
const River:=preload("res://scripts/river.gd")
const Shadow:=preload("res://tests/railway.gd")

static func verify(city:Node3D)->bool:
	var river:River=city.island.river
	var bank:=city.get_node("River")
	var count:={}
	var real:=DisplayServer.get_name()!="headless"
	for i in river.decks.size():
		var z:=river.decks[i]
		var frame:=bank.get_node_or_null("Bridge"+str(i+1)) as Node3D
		if not frame or frame.position!=Vector3(River.AXIS,0,z):return false
		var cable:=is_zero_approx(z) or absf(z)==299.
		var arch:=absf(z)<590. and not cable and absf(z)!=115. and absf(z)!=483.
		var expected:={"Rail":24,"Cutwater":4,"Soffit":12}
		expected["Tower" if cable else "Lantern"]=4
		if cable:expected["Lintel"]=2
		if cable or arch:expected["Suspension" if cable else "Arch"]=2
		if frame.get_child_count()!=expected.size():return false
		for key:String in expected:
			var draw:=frame.get_node_or_null(key) as MultiMeshInstance3D
			if not draw or draw.material_override!=river.steelwork:return false
			var mesh:ArrayMesh=River.BRIDGES.get_meta(key)
			var batch:=draw.multimesh
			if batch.mesh!=mesh or batch.instance_count!=expected[key]:return false
			if not Shadow.casts(draw,mesh,real):return false
			if key=="Rail":
				var inserts:=draw.get_node_or_null("Pickets") as MultiMeshInstance3D
				if not inserts or inserts.material_override!=river.infill or inserts.multimesh.mesh!=river.panel:return false
				if inserts.multimesh.instance_count!=24 or not is_zero_approx(inserts.visibility_range_end):return false
				if inserts.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:return false
			if key in ["Arch","Suspension"]:
				var stays:=draw.get_node_or_null("Hangers") as MultiMeshInstance3D
				if not stays or stays.material_override!=river.hanger or stays.multimesh.mesh!=river.wire:return false
				if stays.multimesh.instance_count!=(26 if key=="Arch" else 30) or not is_zero_approx(stays.visibility_range_end):return false
			count[key]=count.get(key,0)+batch.instance_count
			if not real:continue
			var anchors:={}
			for j in batch.instance_count:
				var t:=batch.get_instance_transform(j)
				if t.basis.determinant()<=.93:return false
				var p:=t.origin+frame.position
				anchors[Vector3i((p*1000.).round())]=true
				if key=="Rail":
					var fan:=draw.get_node("Pickets") as MultiMeshInstance3D
					if not t.is_equal_approx(fan.multimesh.get_instance_transform(j)):return false
					# Even on curved bridges, the ends match the lane mask.
					for x in [-1.35,.0,1.35]:
						var point:Vector3=p+t.basis.x*x
						if absf(River.crossing(Vector2(point.x,point.z))+.18)>.005:return false
				if key in ["Cutwater","Tower","Lantern"]:
					if absf(absf(t.origin.x)-10.8)>.001:return false
					if absf(River.crossing(Vector2(p.x,p.z))+.18)>.001:return false
			if anchors.size()!=batch.instance_count:return false
	print("DATA bridges ",count)
	return count=={"Rail":408,"Soffit":204,"Cutwater":68,"Tower":12,"Lantern":56,"Lintel":6,"Suspension":6,"Arch":16}
