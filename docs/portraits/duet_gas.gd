extends RefCounted

# Two independent curls from waist level. Construct the periodic lattice
# once, with adjacent slices in R and G to filter volume noise in one fetch.
static func lattice()->ImageTexture:
	var random:=RandomNumberGenerator.new()
	random.seed=99178
	var data:=PackedByteArray()
	data.resize(256*256*2)
	for k in 65536:data[2*k]=random.randi()&255
	for j in 256:
		for i in 256:data[2*(i+j*256)+1]=data[2*(((i+53)&255)+((j+97)&255)*256)]
	return ImageTexture.create_from_image(Image.create_from_data(256,256,false,Image.FORMAT_RG8,data))

static func release(stage:Node3D)->Array[MeshInstance3D]:
	var noise:=lattice()
	var clouds:Array[MeshInstance3D]=[]
	for side:float in [1.,-1.]:
		var puff:=MeshInstance3D.new()
		var plate:=QuadMesh.new()
		plate.size=Vector2(1.17,.89)
		var shade:=ShaderMaterial.new()
		shade.shader=preload("res://docs/portraits/duet_gas.gdshader")
		shade.set_shader_parameter("seed",4.73 if side>0. else 11.24)
		shade.set_shader_parameter("phase",1.22 if side>0. else .37)
		shade.set_shader_parameter("lattice",noise)
		shade.set_shader_parameter("billow",1.14 if side>0. else .84)
		puff.material_override=shade
		puff.mesh=plate
		stage.add_child(puff)
		var angle:=.269 if side>0. else .118
		var along:=Vector3(side*cos(angle),sin(angle),0.)*(.485 if side>0. else .434)
		var up:=Vector3(-side*sin(angle),cos(angle),0.)*(.558 if side>0. else .455)
		puff.basis=Basis(along,up,Vector3.BACK*side)
		var outlet:=Vector3(side*.54,.837,.141)
		puff.position=outlet+puff.basis*Vector3(.513,.167,0.)
		puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		clouds.append(puff)
	return clouds
