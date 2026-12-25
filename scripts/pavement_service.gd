extends RefCounted

# Only lots with a continuous walking lane between the furniture and
# the curb. The wall on the left of each doorway shelters the table.
const LOTS:=[Vector2i(-2,1),Vector2i(1,-2),Vector2i(-5,2),Vector2i(-1,-2),
	Vector2i(2,1),Vector2i(2,-5),Vector2i(-3,3),Vector2i(1,-1),Vector2i(2,4),
	Vector2i(-1,14),Vector2i(-24,-16),Vector2i(21,16),Vector2i(-30,-8)]
const BISTRO:=preload("res://assets/detail/PavementBistro.res")
const STATION:=Vector3(-1.99,.144,5.173)
var tables:Array[MeshInstance3D]=[]

func setup(city:Node3D)->void:
	for site:Dictionary in city.shops_open:
		if site.style not in [3,14,15,16,18]:continue
		var lot:Node3D=site.lot
		if Vector2i(floori(lot.position.x/23.),floori(lot.position.z/23.)) not in LOTS:continue
		var table:=MeshInstance3D.new()
		table.name="WindowTable"
		table.position=STATION
		table.mesh=BISTRO
		table.material_override=city.boulevard.districts.finish
		table.visibility_range_end=136.
		table.visibility_range_end_margin=12.
		lot.add_child(table)
		tables.append(table)
		# The cast pedestal bolts to the pavement. Keep collision present
		# even with no guests, and leave the full doorway unobstructed.
		city.obstacle(table,Vector3.ZERO,Vector2(1.75,.586))
		city.register_camera_prop(table,Vector3(0,.75,0),Vector3(.58,.058,.58))
		for side in [-1.,1.]:
			var seat:=Vector3(.612*side,.477,0.)
			city.register_camera_prop(table,seat,Vector3(.45,.07,.46))
			city.register_camera_prop(table,Vector3(side*.812,.711,.0),Vector3(.081,.411,.421))
			city.street_shadows.box(table.to_global(seat),Vector3(.423,.044,.418))
		city.street_shadows.box(table.to_global(Vector3.UP*.75),Vector3(.531,.04,.531))
		city._prop_shadow(table,Vector3.UP*.009,Vector2(1.93,.795))
