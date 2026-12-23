extends SceneTree

const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/streetkit/"
const TYPES:={
	"Names":AABB(Vector3(-.681,-.001,-.681),Vector3(1.362,2.568,1.362)),
	"Seat":AABB(Vector3(-.811,-.001,-.332),Vector3(1.622,.964,.63)),
}

func contact_data(key:String,ext:String)->PackedVector3Array:
	var fields:=FileAccess.get_file_as_bytes(DIR+key+"."+ext).to_float32_array()
	var values:=PackedVector3Array()
	if fields.size()%3!=0:return values
	for i in range(0,fields.size(),3):
		values.append(Vector3(fields[i],fields[i+1],fields[i+2]))
	return values

func pack(types:Dictionary,name:String)->void:
	var resource:=Resource.new()
	for key:String in types:
		var mesh:=Kit.part(DIR,key,types[key],0,Vector2(.007,.025))
		if not mesh or mesh.get_surface_count()!=1 or mesh.get_meta("indices")[2]>2400:
			push_error("Invalid street casting "+key)
			quit(1)
			return
		var points:=contact_data(key,"points")
		var axes:=contact_data(key,"planes")
		if points.size()<8 or axes.size()<4:
			push_error("Missing contact data for "+key)
			quit(1)
			return
		for axis in axes:
			if not axis.is_normalized():
				push_error("Invalid resting plane for "+key)
				quit(1)
				return
		var radius:=0.
		for point:Vector3 in points:radius=maxf(radius,point.length())
		mesh.set_meta("contact_radius",radius)
		mesh.set_meta("contact_points",points)
		mesh.set_meta("resting_axes",axes)
		resource.set_meta(key,mesh)
	var status:=ResourceSaver.save(resource,"res://assets/detail/"+name+".res",ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS ",name)
	quit(status)

func _initialize()->void:pack(TYPES,"streetkit")
