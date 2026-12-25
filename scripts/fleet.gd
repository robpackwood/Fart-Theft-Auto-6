extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

# The contact patch, hubs and bumpers stay anchored to the common chassis.
# The Blender shell and distant profile share all five material roles.
const SPECS:=[
	{},
	{"name":"JET STREAM R","power":32.,"brakes":39.,"top":62.,"turn":1.93},
	{"name":"VORTEX V12","power":36.,"brakes":42.,"top":71.,"turn":1.81},
	{"name":"RUST BUCKET","power":8.6,"brakes":16.,"top":15.5,"turn":1.19},
	{"name":"THE LAST LEGS","power":10.,"brakes":17.,"top":18.,"turn":1.34},
	{"name":"WHIFF GT","power":24.,"brakes":35.,"top":51.,"turn":1.86},
	{"name":"WIND BREAKER","power":15.8,"brakes":27.,"top":34.,"turn":1.45},
	{"name":"CIRRUS XL","power":21.8,"brakes":32.,"top":42.,"turn":1.54},
	{"name":"LIL RIP","power":19.2,"brakes":32.,"top":39.5,"turn":2.1},
	{"name":"HAUL ASS","power":17.6,"brakes":29.,"top":39.,"turn":1.32}
]
const COLORS:=["","ff492b","f9bd10","a2aa82","69a6aa","336b9c","899582","bbc2cd","42beb4","98402e"]
const LENGTH:=[1.,.849,.870,1.,1.,1.04,1.068,1.10,.954,1.17]
const MASS:=[1320.,1220.,1260.,1430.,1510.,1825.,2190.,2340.,1440.,2300.]
var shells:Dictionary={}
var coaches:Dictionary={}
const Coachwork:=preload("res://scripts/coachwork.gd")
const Sculpted:=preload("res://assets/detail/coachwork.res")

# Physical series are also used for AI, camera, doors and save data.
# The workshop key is for art caches only. Both precincts and active
# pursuits use identical parts without replacing civilian vehicles.
const PATROL := {0:12, 7:13, 1:14}
const BEAN := 11

static func design(car: Node3D) -> int:
	if car.has_meta("bean_01"):
		return BEAN
	if car.has_meta("wagon"):
		return 10
	return car.get_meta("coach_index", car.get_meta("series", 0))

static func workshop(index: int) -> Resource:
	if index == BEAN:
		return preload("res://assets/detail/bean01.res")
	if index >= 12:
		return preload("res://assets/detail/patrol.res").get_meta("model_%d"%index)
	return null

static func length_ratio(id:int)->float:
	return LENGTH[id]

func coach(id:int,near:bool)->ArrayMesh:
	if near:
		return Sculpted.get_meta("series_%d"%id)
	if not coaches.has(id):
		coaches[id]=Coachwork.new().make(id,length_ratio(id),false)
	return coaches[id]

# Two old beaters retain their battered donor panels.
func fit(car:Node3D,body:MeshInstance3D,trim:RefCounted) -> void:
	var id:int=car.get_meta("series",0)
	if id==0:return
	for part:MeshInstance3D in [body,car.get_node("StreetBody")]:
		var key:=id+(0 if part==body else 10)
		if not shells.has(key):
			shells[key]=_form(part.mesh,id)
		part.mesh=shells[key]
		ObjectValues.write(part, "chassis_ratio",length_ratio(id))
		# Use exactly the same centre for both sides of the 45 m switch.
		part.custom_aabb=body.mesh.get_aabb()
	trim.special(car,id)

# Two crossed blades and their mounting arms are part of the donor's
# black trim surface. Drop just those faces when forming the old saloons.
# Other glass edges, wheel wells and belt seals share this material.
static func _old_arm(p:Vector3)->bool:
	var v:=Vector3(-p.z*1.065,p.y*.94,p.x*.94)
	return absf(v.x)<.425 and v.y>1.011 and v.y<1.23 and v.z> -1.28 and v.z< -1.061

static func _release_blades(a:Array)->void:
	var pts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
	if indices.is_empty():indices=PackedInt32Array(range(pts.size()))
	var kept:=PackedInt32Array()
	for j in range(0,indices.size(),3):
		if _old_arm(pts[indices[j]]) and _old_arm(pts[indices[j+1]]) and _old_arm(pts[indices[j+2]]):continue
		kept.push_back(indices[j])
		kept.push_back(indices[j+1])
		kept.push_back(indices[j+2])
	a[Mesh.ARRAY_INDEX]=kept

func _form(base:ArrayMesh,id:int) -> ArrayMesh:
	var shape:=ArrayMesh.new()
	for i in base.get_surface_count():
		var a:=base.surface_get_arrays(i)
		var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		for j in points.size():
			var p:=points[j]
			var roof:=smoothstep(.925,1.41,p.y)
			p.x+=roof*(.115+.15*p.x) if id==3 else roof*(.135+.212*p.x)
			p.y+=roof*(.13 if id==3 else .21)
			p.z*=1.+.092*roof
			if id==3:
				p.y-=.085*smoothstep(1.9,2.4,p.x)*smoothstep(.05,.69,p.z)
			else:
				p.y-=.072*(1.-smoothstep(-2.41,-1.62,p.x))
			points[j]=p
		a[Mesh.ARRAY_VERTEX]=points
		var source:=base.surface_get_material(i)
		if source and source.resource_name=="black.001":_release_blades(a)
		shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		shape.surface_set_material(i,base.surface_get_material(i))
	return shape
