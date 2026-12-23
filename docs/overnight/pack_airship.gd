extends SceneTree

const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/airship/"
const BOUNDS:=AABB(Vector3(-8.55,-4.17,-3.66),Vector3(16.66,7.91,7.32))

func validate(model:ArrayMesh)->bool:
	if not model:return false
	var arrays:=model.surface_get_arrays(0)
	var positions:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var tags:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var axes:=0
	var faces:=0
	for i in positions.size():
		var p:=positions[i]
		if tags[i].x==8.:
			var offset:=Vector2(p.y+3.31,absf(p.z)-1.739)
			if offset.length()>.594 or absf(p.x+1.419)>.059:return false
			axes|=1 if p.z>0. else 2
		if tags[i].x==0. and absf(p.z)>2.6:faces|=1 if p.z>0. else 2
	return axes==3 and faces==3

func _initialize()->void:
	var model:=Kit.part(DIR,"Airship",BOUNDS,0,Vector2(.023,.104))
	var plate:=Image.load_from_file(DIR+"frequency.png")
	if not validate(model) or not plate or plate.get_size()!=Vector2i(2048,1024):
		push_error("Airship geometry or call sign failed validation")
		quit(1)
		return
	plate.convert(Image.FORMAT_RGBA8)
	var rgba:=plate.get_data()
	var body:=PackedByteArray()
	body.resize(rgba.size()/4)
	var ink:=0
	for i in body.size():
		body[i]=rgba[i*4+3]
		if body[i]>127:ink+=1
	if ink<300000 or ink>1050000:
		push_error("Invalid call sign coverage")
		quit(1)
		return
	var mask:=Image.create_from_data(2048,1024,false,Image.FORMAT_R8,body)
	mask.generate_mipmaps()
	model.set_meta("frequency",ImageTexture.create_from_image(mask))
	var status:=ResourceSaver.save(model,"res://assets/detail/airship.res",ResourceSaver.FLAG_COMPRESS)
	if status==OK:print("PASS airship with ",ink," pixels of print")
	quit(status)
