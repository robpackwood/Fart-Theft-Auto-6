extends "res://scripts/character_mesh.gd"

# Indexed pieces shared by both floors of The Dutch Oven.
const Press := preload("res://scripts/press.gd")
enum { MAT, PADDING, STEELWORK, LAMP }

func _face(a:Vector3,b:Vector3,c:Vector3,d:Vector3,color:Color,kind:int) -> void:
	var offset := positions.size()
	var normal := (b-a).cross(d-a).normalized()
	for p:Vector3 in [a,b,c,d]:
		positions.append(p)
		colors.append(color)
		normals.append(normal)
		styles.append(Vector2(kind,0))
		radial.append(Vector2.ZERO)
	triangles.append_array(PackedInt32Array([offset,offset+2,offset+1,offset,offset+3,offset+2]))

func _box(p:Vector3, size:Vector3, color:Color, kind:int=PADDING) -> void:
	var a := Vector3.RIGHT*size.x*.5
	var b := Vector3.UP*size.y*.5
	var c := Vector3.BACK*size.z*.5
	for j in 3:
		_face(p-a-b+c,p+a-b+c,p+a+b+c,p-a+b+c,color,kind)
		_face(p+a-b-c,p-a-b-c,p-a+b-c,p+a+b-c,color,kind)
		var next := a
		a=b
		b=c
		c=next

func _bar(a:Vector3,b:Vector3,r:float,tint:Color,style:int=STEELWORK) -> void:
	sweep([a,b],[r,r],tint,0.,style,8)

func _sign(parent:Node3D,line:String,at:Vector3,height:float,width:float,tint:Color) -> void:
	var letter := Label3D.new()
	letter.font=Press.typeface(true)
	letter.font_size=106
	letter.text=line
	letter.modulate=tint
	letter.outline_size=0
	letter.pixel_size=minf(height/106.,width/letter.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,106).x)
	letter.position=at
	letter.double_sided=false
	parent.add_child(letter)
