extends "res://scripts/character_mesh.gd"

# One indexed mesh for the restaurant sign and the delivery special.
# Surface tags in UV.x separate the lid, vent tubes, crock and hardware.
const RED := Color("ed4521")
const DEEP := Color("99241a")
const SEAL := Color("3a1e27")
const COPPER := Color("ffba5c")
const GLOW := Color("fff2ad")
const FINISH := preload("res://scripts/casserole.gdshader")

func _round(profile:Array, pigment:Color, tag:int, count:=44) -> void:
	var rows := []
	for item:Vector2 in profile:
		rows.append([item.x,item.y,item.y,0.])
	shape(rows,pigment,tag,1.,count)

func pot(size_m:float, marquee:=true) -> MeshInstance3D:
	_round([Vector2(.0,.001),Vector2(.0,.328),Vector2(.009,.39),
		Vector2(.048,.447),Vector2(.105,.478),Vector2(.19,.492),
		Vector2(.385,.505),Vector2(.403,.501),Vector2(.41,.477),Vector2(.38,.45)],RED,0)
	_round([Vector2(.33,.455),Vector2(.398,.477),Vector2(.411,.492),
		Vector2(.418,.483),Vector2(.417,.466),Vector2(.382,.446),
		Vector2(.144,.393),Vector2(.09,.369),Vector2(.07,.001)],SEAL,1)
	_round([Vector2(.354,.499),Vector2(.361,.507),Vector2(.377,.51),
		Vector2(.38,.5)],COPPER,2)
	for side:float in [-1.,1.]:
		var handle := []
		var widths := []
		for i in 21:
			var at := PI*i/20.
			handle.append(Vector3((.439+.243*pow(sin(at),.49))*side,.282+.072*sin(at),.16*cos(at)))
			widths.append(.036+.014*absf(cos(at)))
		sweep(handle,widths,RED,0,0,12)
		for direction:float in [-1.,1.]:
			oval(Vector3(.471*side,.288,.154*direction),Vector3(.062,.065,.049),DEEP,1.,.0,0)
	_round([Vector2(.411,.001),Vector2(.411,.484),Vector2(.415,.51),
		Vector2(.428,.521),Vector2(.451,.514),Vector2(.468,.461),
		Vector2(.471,.451),Vector2(.481,.44),Vector2(.484,.417),
		Vector2(.49,.412),Vector2(.492,.397),Vector2(.498,.388),
		Vector2(.545,.22),Vector2(.554,.115),Vector2(.555,.001)],RED,3)
	_round([Vector2(.429,.512),Vector2(.434,.522),Vector2(.449,.518),Vector2(.452,.51)],COPPER,4)
	_round([Vector2(.541,.101),Vector2(.558,.118),Vector2(.571,.084),
		Vector2(.586,.081),Vector2(.611,.133),Vector2(.636,.14),
		Vector2(.661,.121),Vector2(.665,.001)],COPPER,4,24)
	if marquee:
		# The steam trails are real bent tubes. Their bases travel with
		# the rim while the tips drift a little farther away.
		for i in range(-1,2):
			var bends := []
			var widths := []
			for j in 25:
				var t := j/24.
				bends.append(Vector3(.213*i-.037*sin(t*7.),
					.733-.065*absf(i)+(.256+.077*(1.-absf(i)))*t,.068*cos(t*7.)))
				widths.append(.019*minf(1.,sqrt(25.*t*(1.-t))+.01))
			sweep(bends,widths,GLOW,0.,5,8)
	var model := MeshInstance3D.new()
	model.name = "DutchOven"
	model.mesh = bake()
	var surface := ShaderMaterial.new()
	surface.shader = FINISH
	surface.set_shader_parameter("marquee",marquee)
	model.material_override = surface
	model.extra_cull_margin = .34*size_m
	model.scale = Vector3.ONE*size_m
	return model
