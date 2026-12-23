extends Node3D

const Parts:=preload("res://scripts/power_parts.gd")
const LIP:=Vector3(3.75,7.775,55.028)
const CONSOLE:=Vector3(3.75,7.775,49.168)
const SEATED:=CONSOLE+Vector3.UP*(Parts.SEAT-.874)
var rotors:Array[MeshInstance3D]=[]
var needles:Array[MeshInstance3D]=[]
var breakers:Array[MeshInstance3D]=[]
var gauge:=.0
var rpm:=.0
var console:MeshInstance3D
var key:=OmniLight3D.new()
var spark:=OmniLight3D.new()
var material:=Parts.industrial()

func build(world:Node3D)->void:
	name="Emergency wind turbine"
	global_transform=world.city.get_node("Gas City Nuclear").global_transform
	var wall:=Parts.new()
	var prop:=preload("res://scripts/mission_prop.gd")
	prop.mount(self,preload("res://assets/missions/Ladder.res"),prop.coating(),LIP)
	wall.fenders()
	wall.mount(self,material,LIP)
	var board:=Parts.new()
	board.dais()
	board.label_board(self)
	console=board.mount(self,material,CONSOLE)
	for label:Label3D in find_children("*","Label3D",true,false):label.position+=CONSOLE
	for side:float in [-1.,1.]:
		var fan:=Parts.new()
		fan.rotor()
		rotors.append(fan.mount(console,material,Parts.ROTOR*Vector3(side,1,1)))
		var indicator:=Parts.new()
		indicator.pressure()
		needles.append(indicator.mount(console,material,Parts.TAP*Vector3(side,1,1)+Vector3.BACK*.028))
	for i in 3:
		var light:=Parts.new()
		light.switch_light()
		breakers.append(light.mount(console,material,Parts.CONTACT+Vector3((i-2)*Parts.CONTACT.x,.0,.064)))
	console.add_child(key)
	key.position=Vector3(-1.49,2.19,1.653)
	key.light_color=Color("ffe4c5")
	key.omni_range=5.07
	key.light_specular=.26
	key.light_energy=1.56
	console.add_child(spark)
	spark.position=Vector3(1.132,1.686,.48)
	spark.light_color=Color("78fff3")
	spark.omni_range=3.14
	spark.light_specular=.32
	spark.light_energy=.0
	reset()

func reset()->void:
	rpm=.0
	gauge=.0
	for fan in rotors:fan.rotation.z=.0
	drive(.0,.0,.0,0)

func drive(dt:float,pressure:float,kick:float,active:int)->void:
	var target:=clampf(pressure+kick*.862,.0,1.)
	rpm=lerpf(rpm,3.7*active+kick*31.+pressure*2.91,1.-exp(-dt*lerpf(2.71,16.4,kick)))
	gauge=lerpf(gauge,target,1.-exp(-dt*23.))
	for i in 2:
		rotors[i].rotation.z+=dt*rpm*(1 if i else -1)
		needles[i].rotation.z=2.31-4.62*clampf(gauge*(1. if i==0 else .56)+(.0 if i==0 else .084*active+.201*kick),.0,1.)
	for i in 3:breakers[i].visible=i<active
	spark.light_energy=.173*active+1.412*kick

func sit(hero:Node3D,dt:float,pressure:float,kick:float,wobble:float)->void:
	var glance:=.201*sin(hero.clock*1.31)-.23*pressure
	hero.transform=Transform3D.IDENTITY
	hero.ride_pose(dt,glance,.052+.141*pressure-.279*kick,.052*sin(hero.clock*1.623)+.48*wobble,kick*.74)
	hero.body.rotation.x-=.176*pressure-.245*kick
	hero.head.rotation.x+=.086*pressure-.227*kick
	hero.body.position.y+=kick*.038
	hero.clench(.824+.153*pressure)
	for i in 2:
		var side:=float(2*i-1)
		var grip:=Parts.GRIP*Vector3(side,1,-1)-Vector3.UP*(Parts.SEAT-.874)
		hero._guard(i,side,1.,.0,.0,.0,.0,hero.body.transform.affine_inverse()*grip)
		hero._bend(hero.sleeves[i],hero.elbows[i])
	hero._waist()
	hero.performer.sync()
