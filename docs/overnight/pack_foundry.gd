extends SceneTree
const SOURCE := "res://.build-tools/overnight/foundry/"
const TARGET := "res://assets/detail/foundry.res"
# The original junction offsets also position the drain quest. Move the geometry
# down to the road, leaving the actual game transforms unchanged.
const PARTS := {
	"inlet": [Vector2(.54,.71),-.024,768],
	"hatch": [Vector2(.844,.844),-.022,1024],
	"tactile": [Vector2(.87,.68),0.,768],
}

func casting(name:String, size:Vector2, drop:float) -> ArrayMesh:
	var data:=FileAccess.get_file_as_bytes(SOURCE+name+".tri").to_float32_array()
	if data.is_empty() or data.size()%27!=0:
		return null
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,data.size(),9):
		var at:=Vector3(data[i],data[i+1]+drop,data[i+2])
		tool.set_uv(Vector2(at.x,at.z)/size+Vector2(.5,.5))
		tool.set_normal(Vector3(data[i+3],data[i+4],data[i+5]))
		tool.add_vertex(at)
	tool.index()
	var mesh:=tool.commit()
	mesh.resource_name=name
	return mesh

func _initialize()->void:
	var book:=Resource.new()
	for key:String in PARTS:
		var dims:Array=PARTS[key]
		var shape:=casting(key,dims[0],dims[1])
		if not shape:
			quit(1)
			return
		book.set_meta(key,shape)
		print("DATA ",key," ",shape.get_aabb())
		var size:int=dims[2]
		for channel:String in ["_cast","_relief"]:
			var raw:=FileAccess.get_file_as_bytes(SOURCE+key+channel+".rgba")
			if raw.size()!=size*size*4:
				quit(1)
				return
			var map:=Image.create_from_data(size,size,false,Image.FORMAT_RGBA8,raw)
			map.generate_mipmaps()
			var tex:=ImageTexture.create_from_image(map)
			tex.resource_name=key+channel
			book.set_meta(key+channel,tex)
	var status:=ResourceSaver.save(book,TARGET,ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS street iron")
	quit(status)
