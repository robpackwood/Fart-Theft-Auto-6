extends RefCounted

const Kit:=preload("res://scripts/breezy_pines.gd")
var shuttle:MeshInstance3D
var legs:MeshInstance3D
var beak:MeshInstance3D
var wings:Array[MeshInstance3D]=[]

func make(parent:Node3D,finish:Material)->void:
	var body:=Kit.new()
	body.oval(Vector3(0,-.019,0),Vector3(.061,.065,.104),Kit.TURQUOISE,0.,0.,Kit.WOOD,18)
	body.oval(Vector3(0,-.025,.047),Vector3(.053,.058,.069),Kit.PALE,0.,0.,Kit.WOOD,18)
	body.oval(Vector3(0,.028,.038),Vector3(.063,.071,.067),Kit.RIND,0.,0.,Kit.WOOD,20)
	for s in [-1.,1.]:
		var p:=Vector3(.032*s,.046,.092)
		body.oval(p,Vector3(.016,.018,.009),Kit.ONYX)
		body.oval(p+Vector3(.002,.006,.008),Vector3.ONE*.005,Kit.PALE)
		body.oval(Vector3(.023*s,.091,.024),Vector3(.013,.028,.013),Kit.ROSE,0.,-.49*s)
	body.oval(Vector3(.0,.023,.12),Vector3(.028,.013,.041),Kit.VERMILION)
	shuttle=body.mount(parent,finish)
	var rail:=Kit.new()
	rail._box(Vector3(0,-.084,-.067),Vector3(.092,.013,.248),Kit.BRASS,Kit.STEELWORK)
	legs=rail.mount(shuttle,finish)
	var bill:=Kit.new()
	bill.oval(Vector3(0,.0,.026),Vector3(.027,.009,.038),Kit.SUNSET)
	beak=bill.mount(shuttle,finish,Vector3(.0,.007,.092))
	for s in [-1.,1.]:
		var wing:=Kit.new()
		wing.oval(Vector3(s*.042,.0,.0),Vector3(.061,.017,.06),Kit.TURQUOISE)
		for j in 3:
			wing.oval(Vector3(s*.075,.002,.028*(j-1)),Vector3(.047,.009,.014),Kit.SAGE)
		wings.append(wing.mount(shuttle,finish,Vector3(.047*s,-.03,.0)))
	sing(-1.)

func sing(age:float)->void:
	# Two strokes of the bellows, a fast lift and a soft spring return.
	var slide:=smoothstep(-.144,.08,age)*(1.-smoothstep(.672,.939,age))
	var open:=smoothstep(-.03,.043,age)*(1.-smoothstep(.104,.277,age))
	open+=smoothstep(.203,.291,age)*(1.-smoothstep(.419,.636,age))
	shuttle.position=Vector3(.0,1.953+open*.011,.198+.251*slide)
	shuttle.rotation.y=.081*slide*sin(14.*age)
	legs.visible=slide>.0
	beak.rotation.x=.523*open
	for i in 2:wings[i].rotation.z=(2.*i-1.)*(-1.13+slide*.762+.961*open)
