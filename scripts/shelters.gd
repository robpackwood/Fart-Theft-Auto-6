extends RefCounted

# Register solid overhangs while the city is assembled. Use the actual
# projected bounds even if their LOD or draw batch changes later.
const DIM:=96
const CELL:=23.
const MAX_DRIFT:=2.5
var tiles:Dictionary[Vector2i,Array]={}
var counts:Dictionary[StringName,int]={}
var entries:=0
var data:Image

func add(kind:StringName,box:AABB,slope:=.0)->void:
	var at:=box.get_center()
	var half:=Vector2(box.size.x,box.size.z)*.5
	var span:=half+Vector2(MAX_DRIFT+.15,MAX_DRIFT+.15+absf(slope)*half.x)
	var center:=Vector2(at.x,at.z)
	var first:=Vector2i(((center-span)/CELL).floor())
	var last:=Vector2i(((center+span)/CELL).floor())
	var item:=[Color(at.x,at.y,at.z,slope),Color(half.x,half.y,box.size.y*.5,.0)]
	for j in range(first.y,last.y+1):
		for i in range(first.x,last.x+1):
			if i< -48 or j< -48 or i>=48 or j>=48:continue
			tiles.get_or_add(Vector2i(i+48,j+48),[]).append(item)
			entries+=1
	counts[kind]=counts.get(kind,0)+1

# The first square is a lookup per 23 m city lot. Two following
# texels per roof hold dimensions and a possible coastal deck shear.
func bind(material:ShaderMaterial)->void:
	if not entries:return
	data=Image.create(DIM,DIM+ceili(entries*2./DIM),false,Image.FORMAT_RGBAF)
	data.fill(Color(0,0,0,0))
	var cursor:=0
	for tile in tiles:
		var list:Array=tiles[tile]
		var highest:float=-INF
		var start:=cursor
		for item in list:
			@warning_ignore("integer_division")
			var row:=DIM+cursor/DIM
			data.set_pixel(cursor%DIM,row,item[0])
			data.set_pixel(cursor%DIM+1,row,item[1])
			highest=maxf(highest,item[0].g+item[1].b)
			cursor+=2
		data.set_pixelv(tile,Color(start,list.size(),highest,.0))
	material.set_shader_parameter("roofs",ImageTexture.create_from_image(data))
	material.set_shader_parameter("sheltered",true)
