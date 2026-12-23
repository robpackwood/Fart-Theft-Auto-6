extends SceneTree
const SOURCE := "res://.build-tools/overnight/shopfront/"
const TARGET := "res://assets/detail/storefront.res"
# UV.x carries the finish, UV.y the dye channel. The neutral paint and
# polished rim take their colours from each shop's own palette.
const SWATCHES := {
	"243d4c":Vector2(0,1),"b89158":Vector2(2,2),"28434d":Vector2(4,1),
	"192d39":Vector2(0,0),"28282c":Vector2(2,0),"a7a49a":Vector2(2,0),
	"786044":Vector2(2,0),"e4d7ba":Vector2(5,0),"6a655e":Vector2(5,0),
	"101a20":Vector2(1,0),"284352":Vector2(6,1),"dfd7bd":Vector2(6,0),
	"bbac8b":Vector2(6,0),"ffdf9e":Vector2(3,0),"dfbb74":Vector2(3,2)
}

func shape(key:String) -> ArrayMesh:
	var data:=FileAccess.get_file_as_bytes(SOURCE+key+".tri").to_float32_array()
	if data.is_empty() or data.size()%27!=0:return null
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(0,data.size(),9):
		var v:=Vector3(data[i],data[i+1],data[i+2])
		var n:=Vector3(data[i+3],data[i+4],data[i+5])
		var dye:=Color(data[i+6],data[i+7],data[i+8])
		var code:=dye.to_html(false)
		if not SWATCHES.has(code):
			push_error("Missing enamel "+code)
			return null
		var channels:Vector2=SWATCHES[code]
		if channels.y>0.:dye=Color(.86,.86,.86) if code=="28434d" else Color.WHITE
		tool.set_color(dye)
		tool.set_uv(channels)
		tool.set_normal(n)
		tool.add_vertex(v)
	tool.index()
	var model:=tool.commit()
	model.resource_name=key
	return model

func _initialize()->void:
	var library:=Resource.new()
	for key:String in ["shop","moulding","crossbars2","crossbars4","colonnade","colonnade_mid","cloth","cloth_mid","canopy","canopy_lamps","marquee","signboard"]:
		var piece:=shape(key)
		if not piece:
			quit(1)
			return
		library.set_meta(key,piece)
		print("DATA ",key," ",piece.get_aabb())
	var code:=ResourceSaver.save(library,TARGET,ResourceSaver.FLAG_COMPRESS)
	if code==0:print("PASS storefront")
	quit(code)
