extends SceneTree

# Lens channels 1, 2, 3, curb plate 4, streetlight 5, WALK glass 6.
const DIRECTORY:="res://.build-tools/overnight/signals/"
const FIELDS:=13

func part(label:String,axis:int,close:bool)->ArrayMesh:
	var data:=FileAccess.get_file_as_bytes(DIRECTORY+label+".fixture").to_float32_array()
	if data.is_empty() or data.size()%(FIELDS*3)!=0:return null
	var box:=AABB(Vector3(-1.09,.149,-.37),Vector3(1.46,3.29,.74))
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var caps:=0
	var channels:={}
	for i in range(0,data.size(),FIELDS):
		var p:=Vector3(data[i],data[i+1],data[i+2])
		var n:=Vector3(data[i+3],data[i+4],data[i+5])
		var uv:=Vector2(data[i+9],data[i+10])
		var channel:=roundi(data[i+11])
		var ao:=data[i+12]
		if not box.has_point(p) or not p.is_finite() or not n.is_finite() or absf(n.length()-1.)>.002:return null
		if not uv.is_finite() or channel<0 or channel>9 or ao<.3 or ao>1.:return null
		if channel>0 and channel<7 and close:return null
		if channel>0 and channel<4:
			if absf(n.x)<.999 or p.x*n.x<.124:return null
			if absf(p.y-(2.53+.24*(channel-1))-(uv.y-.5)*.204)>.0001:return null
			if absf(p.z*n.x+(uv.x-.5)*.204)>.0001:return null
			caps|=1<<(channel-1+(3 if n.x<0. else 0))
		channels[channel]=true
		tool.set_normal(n)
		tool.set_color(Color(data[i+6],data[i+7],data[i+8]))
		tool.set_uv(uv)
		tool.set_uv2(Vector2(channel,ao))
		tool.add_vertex(p)
	if not close and (caps!=63 or not channels.has(4) or not channels.has(6) or channels.has(5)!=(axis==0)):return null
	tool.index()
	var model:=tool.commit()
	model.resource_name=label
	print("DATA ",label," faces ",model.surface_get_array_index_len(0)/3," channels ",channels.keys())
	return model

func _initialize()->void:
	var kit:=Resource.new()
	for axis in 2:
		for close in [false,true]:
			var label:=("Crossing" if axis==0 else "Avenue")+("Trim" if close else "Post")
			var mesh:=part(label,axis,close)
			if not mesh:
				push_error("Invalid signal part "+label)
				quit(1)
				return
			kit.set_meta(label,mesh)
	var status:=ResourceSaver.save(kit,"res://assets/detail/signals.res",ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS signals")
	quit(status)
