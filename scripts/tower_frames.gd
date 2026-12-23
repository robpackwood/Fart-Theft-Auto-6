extends RefCounted

# The envelope stays on the lot's original structural grid. Measurements
# here are metres. Only the vertical members stretch between floor plates.
const KINDS:=[&"FlutedPier",&"SteelWing",&"Spandrel",&"Diagrid",&"LiftSpine"]
const PITCH:=3.08
const Crowns:=preload("res://scripts/sky_crowns.gd")
const Facades:=preload("res://scripts/upper_floors.gd")
var shapes:={}
var counts:={}
var finish:=ShaderMaterial.new()

func _init()->void:
	finish.shader=preload("res://scripts/tower_frame.gdshader")
	finish.set_shader_parameter("cladding",preload("res://assets/detail/brightwork.res"))
	for kind:StringName in KINDS:
		shapes[kind]=load("res://assets/detail/"+kind+".res")
		counts[kind]=0

static func eligible(style:int,storeys:int)->bool:
	return style==2 and storeys>=11

func _place(grid:RefCounted,kind:StringName,at:Vector3,size:Vector3,ink:Color,turn:int=0)->void:
	grid._instance(kind,at,size,ink,turn*PI*.5)
	counts[kind]+=1

func fit(grid:RefCounted,tile:Vector2i,plate:Dictionary,form:int,variation:float)->void:
	var foot:Vector3=plate.base
	var lower:Vector3=plate.size
	var upper:Vector3=plate.upper
	var seam:int=plate.podium
	var levels:int=plate.floors
	var ink:=Crowns.light_color(tile,variation)
	if seam>0:
		_place(grid,&"Spandrel",foot+Vector3.UP*(PITCH*seam),Vector3(lower.x/8.,1.,lower.z/8.),ink)
	if form==4:
		# The fixed sunshades leave this floor free on every third storey.
		for slab in range(2,levels,3):
			_place(grid,&"Spandrel",foot+Vector3.UP*(PITCH*slab),Vector3(lower.x/8.,1.,lower.z/8.),ink)
	elif form==6:
		var sign_x:=1. if posmod(tile.x+tile.y,2)==0 else -1.
		# Repeat louvres in bays of three to five floors. A single
		# stretch would turn the grilles into widely spaced platforms.
		var sections:=maxi(1,roundi((levels-1)/4.))
		for i in sections:
			var start:=1+roundi(float(i*(levels-1))/sections)
			var end:=1+roundi(float((i+1)*(levels-1))/sections)
			var bottom:=3.34 if i==0 else PITCH*start+.009
			var top:=PITCH*end-(.14 if i==sections-1 else .009)
			var point:=foot+Vector3((lower.x*.5-.839)*sign_x,(top+bottom)*.5,lower.z*.5)
			_place(grid,&"LiftSpine",point,Vector3(1.,(top-bottom)/12.,1.),ink)
	else:
		if seam>0:
			_shaft(grid,tile,foot,lower,form,0,seam,ink)
		var head:Vector3=foot+plate.setback+Vector3.UP*(seam*PITCH)
		_shaft(grid,tile,head,upper,form,seam,levels-seam,ink)

func _shaft(grid:RefCounted,tile:Vector2i,base:Vector3,width:Vector3,form:int,first:int,n:int,ink:Color)->void:
	if form==2:
		# A four-storey brace fits on either side of the facade with
		# brise-soleil. Never bridge a setback or a shop entrance.
		var direction:=Facades.facing(tile)
		var start:=1 if first>0 else 2
		for i in range(start,n-3,4):
			for side in [1,3]:
				var turn:int=(direction+side)%4
				var axis:=Vector3.BACK.rotated(Vector3.UP,turn*PI*.5)
				var span:=width.x if turn%2==0 else width.z
				var depth:=width.z if turn%2==0 else width.x
				var position:=base+Vector3.UP*((i+2)*PITCH)+axis*(depth*.5)
				_place(grid,&"Diagrid",position,Vector3(span/8.,1.,1.),ink,turn)
		return
	var kind:StringName=&"FlutedPier" if form in [1,3] else &"SteelWing"
	var bottom:=3.34 if first==0 else .21
	var top:=PITCH*n-.125
	for turn in 4:
		var edge:=Vector3(1.,0.,1.).rotated(Vector3.UP,turn*PI*.5)
		var position:=base+edge*width*.5+Vector3.UP*((top+bottom)*.5)
		_place(grid,kind,position,Vector3(1.,(top-bottom)/12.,1.),ink,turn)
