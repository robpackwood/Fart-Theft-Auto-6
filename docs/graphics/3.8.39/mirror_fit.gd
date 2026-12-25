extends SceneTree

const Fleet:=preload("res://scripts/fleet.gd")
class Studio extends Node3D:
	signal rain_changed
	var wet:=false

func _initialize()->void:
	var fleet:=Fleet.new()
	for id in 15:
		if id in [3,4,10]:continue
		for close in [true,false]:
			var special:=Fleet.workshop(id)
			var mesh:ArrayMesh=special.get_meta("coach" if close else "street") if special else fleet.coach(id,close)
			var a:=mesh.surface_get_arrays(2)
			var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var paint:PackedColorArray=a[Mesh.ARRAY_COLOR]
			var windows:={}
			for i in points.size():
				var color:=paint[i]
				var p:=Vector3(-points[i].z*1.065,points[i].y*.94,points[i].x*.94)
				if p.x<.75 or p.y<.73 or p.z>=-.15 or color.g<.614 or color.b-color.r<.038:continue
				var key:=color.to_html(false)
				if not windows.has(key):windows[key]=AABB(p,Vector3.ZERO)
				windows[key]=windows[key].expand(p)
			for key in windows:
				print("LENS ",id," ",close," ",key," ",windows[key].get_center()," ",windows[key].size)
	var city:=Studio.new()
	var art:=preload("res://scripts/actor_art.gd").new(city)
	for id in [3,4]:
		var donor:=fleet._form(art.sedan_mesh,id)
		for s in donor.get_surface_count():
			var a:=donor.surface_get_arrays(s)
			var pts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
			var norms:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
			var area:=AABB()
			var count:=0
			for i in pts.size():
				var p:=Vector3(-pts[i].z*1.065,pts[i].y*.94,pts[i].x*.94)
				if p.x<.86 or p.y<.79 or p.z>=-.15 or p.z < -1.35 or norms[i].x<.42:continue
				area=area.expand(p) if count>0 else AABB(p,Vector3.ZERO)
				count+=1
			if count:print("OLD ",id," ",donor.surface_get_material(s).resource_name," ",count," ",area.get_center()," ",area.size)
	city.free()
	print("PASS wing survey")
	quit()
