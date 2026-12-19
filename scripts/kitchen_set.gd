extends Node3D

# One foreground camera in the same viewport. Only the room is visible,
# so the street and its weather pass cost no additional draw calls.
const Galley:=preload("res://scripts/galley.gd")
const ROOM:=1<<18
var eye:=Camera3D.new()
var pans:Array[ShaderMaterial]=[]
var vapour:Array[ShaderMaterial]=[]

func build()->void:
	name="TheKitchen"
	Galley.new().install(self)
	var mesh:=Galley.new()._kettle()
	var plume:=QuadMesh.new()
	plume.size=Vector2(.514,.372)
	for i in 3:
		var pot:=MeshInstance3D.new()
		pot.name="Beans%d"%i
		pot.mesh=mesh
		var dye:=Galley.finish()
		var c:Color=Galley.COLORS[i]
		dye.set_shader_parameter("paint",Vector3(c.r,c.g,c.b))
		pot.material_override=dye
		pot.extra_cull_margin=.67
		pot.scale=Vector3.ONE*.93
		pot.position=Vector3(Galley.GAP*(i-1),Galley.HEIGHT,0.)
		add_child(pot)
		pans.append(dye)
		var steam:=MeshInstance3D.new()
		var mist:=ShaderMaterial.new()
		mist.shader=preload("res://scripts/kitchen_steam.gdshader")
		mist.set_shader_parameter("grain",preload("res://scripts/material_grain.gd").grain())
		steam.mesh=plume
		steam.material_override=mist
		steam.position=pot.position+Vector3(0,.315,.116)
		add_child(steam)
		vapour.append(mist)
	for thing:GeometryInstance3D in find_children("*","GeometryInstance3D",true,false):
		thing.layers=ROOM
		thing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eye.cull_mask=ROOM
	eye.environment=Environment.new()
	eye.environment.background_mode=Environment.BG_COLOR
	eye.environment.background_color=Color("240e1c")
	eye.fov=40.8
	eye.near=.035
	eye.far=3.25
	add_child(eye)
	eye.position=Vector3(0,1.44,1.24)
	eye.look_at(Vector3(0,1.075,0))

func cook(i:int,t:float,heat:float,lift:float,blast:float)->void:
	pans[i].set_shader_parameter("clock",t+.71*i)
	pans[i].set_shader_parameter("pressure",heat)
	pans[i].set_shader_parameter("impulse",lift)
	pans[i].set_shader_parameter("power",blast)
	vapour[i].set_shader_parameter("clock",fmod(t,600.)+.39*i)
	vapour[i].set_shader_parameter("heat",heat)
	vapour[i].set_shader_parameter("vent",blast*maxf(0.,lift*(1.-lift)*4.))
	vapour[i].set_shader_parameter("pop",1. if blast>.95 else .0)
