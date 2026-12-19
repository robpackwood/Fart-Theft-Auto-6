extends Node3D

const T:=preload("res://scripts/air_type.gd")
const Housing:=preload("res://scripts/casing.gd")
const Relief:=preload("res://scripts/relief.gd")
const LABEL:=preload("res://assets/print/cover.png")
const CALIBRATION:=preload("res://assets/print/calibration.png")
const BILL:=[preload("res://assets/print/sample.png"),preload("res://assets/print/horn.png")]
const SLIP:=Vector3(0,1.274,.323)
const CENTER:=Vector3(0,.945,.342)
var ticker:Label3D
var paper:Node3D
var lamp:StandardMaterial3D
var casing:=Housing.new()

func _print(texture:Texture2D,glow:=.21)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_texture=texture
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.roughness=.74
	mat.emission_enabled=true
	mat.emission=Color.WHITE
	mat.emission_texture=texture
	mat.emission_energy_multiplier=glow
	return mat

func _plate(at:Vector3,size:Vector2,texture:Texture2D)->MeshInstance3D:
	var plate:=MeshInstance3D.new()
	var mesh:=QuadMesh.new()
	mesh.size=size
	plate.mesh=mesh
	plate.position=at
	plate.material_override=_print(texture)
	plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.visibility_range_end=58.
	add_child(plate)
	return plate

func _paper(id:int)->void:
	paper=Node3D.new()
	add_child(paper)
	paper.position=SLIP
	var mesh:=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	const COLS:=64
	const ROWS:=32
	for j in ROWS+1:
		var v:=float(j)/ROWS
		for i in COLS+1:
			var u:=float(i)/COLS
			var tail:=pow(v,10.)*.048
			var z:=.008*sin(PI*v)+.012*v+tail+.004*sin(12.*v+u*3.2)*v
			var y:=-v*.66+(.005*(i%2) if j==ROWS else .0)
			var ix:=j*(COLS+1)+i
			mesh.set_uv(Vector2(u,v))
			mesh.add_vertex(Vector3((u-.5)*.38,y,z))
			if i>0 and j>0:
				for k in [ix-COLS-2,ix-COLS-1,ix,ix-COLS-2,ix,ix-1]:mesh.add_index(k)
	mesh.generate_normals()
	var slip:=MeshInstance3D.new()
	slip.mesh=mesh.commit()
	var stock:=_print(BILL[id],.43)
	stock.cull_mode=BaseMaterial3D.CULL_DISABLED
	stock.albedo_color=Color("e8e4d7")
	stock.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	stock.emission_enabled=false
	stock.roughness=.91
	stock.metallic_specular=.04
	slip.material_override=stock
	slip.visibility_range_end=26.
	slip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paper.add_child(slip)
	paper.hide()

func build(at:Vector3,id:=0)->void:
	name="AirMeter"+str(id+1)
	position=at+Vector3.UP*Relief.ground(at)
	rotation.y=PI if id else -.17
	var black:=casing.metal(Color("121b27"),.31,.4)
	var gold:=casing.metal(Color("f19312"),.64,.25)
	var edge:=casing.metal(Color("788387"),.37,.18)
	var rubber:=casing.metal(Color("353444"),.33,.59)
	var seal:=casing.metal(Color("a23e38"),.32)
	casing.piece(self,Vector3(0,.084,0),Vector3(.74,.18,.57),.038,black)
	casing.piece(self,Vector3(0,.34,0),Vector3(.45,.41,.29),.026,gold)
	casing.piece(self,Vector3(0,1.24,0),Vector3(.846,1.58,.459),.071,gold)
	casing.piece(self,Vector3(0,1.24,.217),Vector3(.81,1.509,.097),.033,black)
	casing.piece(self,Vector3(0,1.24,.253),Vector3(.757,1.462,.044),.014,rubber)
	_plate(Vector3(0,1.766,.278),Vector2(.668,.334),LABEL)
	casing.piece(self,Vector3(0,1.469,.268),Vector3(.675,.199,.026),.011,black)
	ticker=Label3D.new()
	ticker.font=T.NARROW
	ticker.text="SNIFF HERE" if not id else "HONK HERE"
	ticker.font_size=84
	ticker.pixel_size=.00146
	ticker.position=Vector3(.0,1.467,.286)
	ticker.outline_size=4
	ticker.outline_modulate=Color.BLACK
	ticker.modulate=T.MINT
	ticker.visibility_range_end=54.
	ticker.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ticker)
	casing.piece(self,Vector3(0,1.273,.292),Vector3(.516,.119,.06),.022,edge,43.)
	casing.piece(self,Vector3(0,1.274,.319),Vector3(.464,.043,.012),.005,black,36.)
	casing.piece(self,Vector3(0,.937,.274),Vector3(.493,.49,.021),.008,black,39.)
	_plate(Vector3(0,.934,.287),Vector2(.34,.136),CALIBRATION).rotation.z=.043
	casing.piece(self,Vector3(0,.587,.285),Vector3(.52,.084,.049),.015,edge,39.)
	for side in [-1.,1.]:
		var signboard:=_plate(Vector3(.424*side,1.72,0),Vector2(.313,.125),CALIBRATION)
		signboard.rotation.y=side*PI*.5
		for y in [.578,1.279,1.907]:
			casing.piece(self,Vector3(.327*side,y,.28),Vector3(.033,.034,.018),.008,edge,15.)
			casing.piece(self,Vector3(.327*side,y,.29),Vector3(.019,.005,.002),.001,black,7.).rotation.z=side*y*4.
		for j in 5:
			casing.piece(self,Vector3(.315*side,.843+.051*j,.277),Vector3(.075,.022,.009),.004,black,22.)
		casing.piece(self,Vector3(.27*side,.19,0),Vector3(.072,.06,.072),.008,edge,18.)
	casing.piece(self,Vector3(0,2.042,0),Vector3(.42,.072,.245),.025,seal)
	lamp=StandardMaterial3D.new()
	lamp.emission_enabled=true
	lamp.emission_energy_multiplier=2.8
	lamp.roughness=.135
	lamp.metallic=.38
	casing.piece(self,Vector3(0,2.094,0),Vector3(.368,.102,.208),.047,lamp)
	_paper(id)
	light(false)

func light(ready:bool)->void:
	lamp.emission=T.MINT if ready else T.CORAL
	lamp.albedo_color=lamp.emission.darkened(.24)
	ticker.modulate=T.SUN if ready else T.MINT

func print_bill()->void:
	ticker.text="$39.99"
	paper.show()
	paper.scale.y=.012
	light(true)
