extends RefCounted

# All rooftop parts carry the same coating, baked exposure and fan-pivot
# fields. Bounds are in metres from the datum on the original roof.
const FIELDS:=13

static func part(folder:String,key:String,bounds:AABB,motor_count:=0,errors:=Vector2(.009,.027),max_tag:=8.)->ArrayMesh:
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var counts:=PackedInt32Array()
	var rotors:={}
	for lod in [2,1,0]:
		var data:=FileAccess.get_file_as_bytes(folder+key+str(lod)+".office").to_float32_array()
		if data.is_empty() or data.size()%(FIELDS*3)!=0:return null
		counts.append(data.size()/FIELDS)
		for k in range(0,data.size(),FIELDS):
			var p:=Vector3(data[k],data[k+1],data[k+2])
			var n:=Vector3(data[k+3],data[k+4],data[k+5])
			var tag:=Vector2(data[k+9],data[k+10])
			var center:=Vector2(data[k+11],data[k+12])
			if not p.is_finite() or not n.is_finite() or absf(n.length()-1.)>.002:return null
			if not bounds.has_point(p):return null
			if tag.x<0. or tag.x>max_tag or tag.y<=.0 or tag.y>1.:return null
			if tag.x==6.:
				if motor_count==0 or not center.is_finite() or center.distance_to(Vector2(p.x,p.z))>.319:return null
				rotors[center]=true
			tool.set_normal(n)
			tool.set_color(Color(data[k+6],data[k+7],data[k+8]))
			tool.set_uv(tag)
			tool.set_uv2(center)
			tool.add_vertex(p)
	if rotors.size()!=motor_count:return null
	if counts[0]<=counts[1] or counts[1]<=counts[2]:return null
	tool.index()
	var arrays:=tool.commit_to_arrays()
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var end:=counts[0]+counts[1]
	var stages:={errors.x:indices.slice(counts[0],end),errors.y:indices.slice(end)}
	arrays[Mesh.ARRAY_INDEX]=indices.slice(0,counts[0])
	var model:=ArrayMesh.new()
	model.resource_name=key
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],stages)
	model.set_meta("indices",counts)
	model.set_meta("motors",rotors.keys())
	print("DATA ",key," ",counts," ",model.get_aabb())
	return model

# The railway uses its outer Blender silhouette for the directional shadow.
# Omit the colour, UVs and high-detail vertex data in that pass.
static func caster(folder:String,key:String,mesh:ArrayMesh)->bool:
	var raw:=FileAccess.get_file_as_bytes(folder+key+"0.office").to_float32_array()
	if raw.size()!=FIELDS*mesh.get_meta("indices")[2]:return false
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(0,raw.size(),FIELDS):
		tool.set_normal(Vector3(raw[k+3],raw[k+4],raw[k+5]))
		tool.add_vertex(Vector3(raw[k],raw[k+1],raw[k+2]))
	tool.index()
	var shape:=tool.commit()
	shape.resource_name=key+"Shadow"
	if shape.get_surface_count()!=1:return false
	mesh.set_meta("caster",shape)
	return true
