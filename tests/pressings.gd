extends SceneTree

const Fleet := preload("res://scripts/fleet.gd")
const Coach := preload("res://scripts/coachwork.gd")
const MODELS := [0,1,2,5,6,7,8,9]
const PLATES := [.636,.496,.49,0.,0.,.71,.548,.781,.644,.755]
var errors := 0
var points: PackedVector3Array
var normals: PackedVector3Array
var faces: PackedInt32Array

func check(ok:bool, what:String)->void:
	if not ok:
		errors+=1
		push_error(what)

# Cast from outside the body. Find the outermost crossing and its
# shading normal, ignoring any interior return of the same panel.
func inspect(start:Vector3, travel:Vector3)->Vector2:
	var nearest:=Vector2(99.,.0)
	for i in range(0,faces.size(),3):
		var a:=faces[i]
		var b:=faces[i+1]
		var c:=faces[i+2]
		var hit:Variant=Geometry3D.segment_intersects_triangle(start,start+travel,points[a],points[b],points[c])
		if hit==null:continue
		var distance:=start.distance_to(hit)
		if distance<nearest.x:
			var outward:=(normals[a]+normals[b]+normals[c]).normalized()
			nearest=Vector2(distance,-outward.dot(travel.normalized()))
	return nearest

func validate(mesh:ArrayMesh,slot:int,label:String)->void:
	var data:=mesh.surface_get_arrays(slot)
	var rotation:=Basis(Vector3.UP,-PI*.5)
	var pose:=Transform3D(rotation.scaled_local(Vector3(.94,.94,1.065)),Vector3.ZERO)
	points=pose*data[Mesh.ARRAY_VERTEX]
	normals=Transform3D(rotation,Vector3.ZERO)*data[Mesh.ARRAY_NORMAL]
	faces=data[Mesh.ARRAY_INDEX]
	var colour:PackedColorArray=data[Mesh.ARRAY_COLOR]
	var shaded:=0
	var lit:=0
	var bad:=0
	for i in faces:
		if not points[i].is_finite() or not normals[i].is_normalized():bad+=1
		if colour[i].a<.79:shaded+=1
		if colour[i].a>.97:lit+=1
	check(bad==0,label+" vertex positions and normals %d"%bad)
	check(shaded>faces.size()*.02 and lit>faces.size()*.015,label+" contact and skylight")
	print(label," indices ",faces.size()," contact ",shaded," lit ",lit)

func body(id:int)->void:
	var label:="Body %02d "%id
	var mesh:ArrayMesh=Fleet.Sculpted.get_meta("series_%d"%id)
	var outline:=Coach.new()
	outline.form(id,Fleet.length_ratio(id),false)
	check(mesh.get_surface_count()==5 and mesh.get_faces().size()<=54000*3,label+" draw budget")
	validate(mesh,2,label+"trim")
	validate(mesh,0,label+"paint")
	for side:float in [-1.,1.]:
		for z:float in [-.481,-.183,.066,.221]:
			for y:float in [.431,.561]:
				var wall:=inspect(Vector3(side*1.22,y,z),Vector3(-.587*side,0,0))
				check(wall.x>.095 and wall.x<.491 and wall.y>.61,label+"outer door %s %s %s %s"%[side,z,y,wall])
		for dir:float in [-1.,1.]:
			var axle:=outline.axle*dir
			for step:float in [-.6,.0,.6]:
				var z:=axle+outline.radius*step
				var y:=outline.radius*(1.+sqrt(1.-step*step))
				var arch:=inspect(Vector3(1.21*side,y,z),Vector3(-.47*side,0,0))
				check(arch.x>1.,label+"tyre clearance %s %s %s"%[side,dir,step])
	var mount:=2.30*outline.ratio-(.21 if id==6 else .0)
	for x:float in [-.202,.0,.202]:
		var plate:=inspect(Vector3(x,PLATES[id],mount+.20),Vector3.FORWARD*.39)
		check(plate.x>.179 and plate.x<.316 and plate.y>.64,label+"plate pocket %s %s"%[x,plate])

func _initialize()->void:
	for id:int in MODELS:body(id)
	if errors==0:print("PASS pressings")
	quit(int(errors>0))
