extends RefCounted

const ObjectValues := preload("res://scripts/object_values.gd")

# Compact hills with a zero-gradient join to the plains. Keep both coasts
# and the original downtown at datum. Coordinates in metres (east,south).
const RIDGES := [
	Vector4(-416,-64,263,303), Vector4(-382,238,216,191),
	Vector4(-216,-313,209,151), Vector4(468,-129,205,247),
	Vector4(449,190,182,182)]
const RISE := [37.0,22.0,19.0,28.0,22.0]
const SPACING := 3.0

# Bucket the fixed hill footprints once. Sampling stays analytic, in the
# original ridge order including overlaps. Empty cells are exactly flat.
const TILE := 64.0
const FLAT: Array[int] = []
static var _tiles := _index_ridges()

static func _index_ridges() -> Dictionary[Vector2i, Array]:
	var tiles: Dictionary[Vector2i, Array] = {}
	for i in RIDGES.size():
		var h: Vector4 = RIDGES[i]
		for x in range(floori((h.x-h.z)/TILE), floori((h.x+h.z)/TILE)+1):
			for z in range(floori((h.y-h.w)/TILE), floori((h.y+h.w)/TILE)+1):
				var cell := Vector2i(x,z)
				if not tiles.has(cell):
					tiles[cell] = []
				tiles[cell].append(i)
	return tiles

static func altitude(at:Vector2) -> float:
	if at.x > -150.0 and at.x < 260.0 and at.y > -159.0:return 0.0
	var total:=0.0
	for i:int in _tiles.get(Vector2i(floori(at.x/TILE),floori(at.y/TILE)), FLAT):
		var hill:Vector4=RIDGES[i]
		var u:=(at.x-hill.x)/hill.z
		if absf(u)>=1.0:continue
		var v:=(at.y-hill.y)/hill.w
		var weight:=1.0-u*u-v*v
		if weight>0.0:total+=RISE[i]*weight*weight
	return total

static func gradient(at:Vector2) -> Vector2:
	var result:=Vector2.ZERO
	for i:int in _tiles.get(Vector2i(floori(at.x/TILE),floori(at.y/TILE)), FLAT):
		var hill:Vector4=RIDGES[i]
		var u:=(at.x-hill.x)/hill.z
		if absf(u)>=1.0:continue
		var v:=(at.y-hill.y)/hill.w
		var falloff:=1.0-u*u-v*v
		if falloff>0.0:result-=4.0*RISE[i]*falloff*Vector2(u/hill.z,v/hill.w)
	return result

static func ground(point:Vector3) -> float:
	return altitude(Vector2(point.x,point.z))

static func tangent(heading:float, grade:Vector2) -> Basis:
	var forward:=Vector2(-sin(heading),-cos(heading))
	var pitch:=atan(grade.dot(forward))
	var right:=Vector2(cos(heading),-sin(heading))
	var bank:=atan(grade.dot(right)*cos(pitch))
	return Basis.from_euler(Vector3(pitch,heading,bank))

# Split the grid for frustum and occlusion culling. Keep the 3 m samples
# across every sector boundary. Flat patches need only their outline and
# one centre vertex. A hill retains the full grid and original diagonals.
const CELLS:=Vector2i(464,320)
const SECTOR:=80
const PATCH:=16
const HALF:=PATCH/2

static func mount(root:Node3D,material:ShaderMaterial)->void:
	for y in range(0,CELLS.y,SECTOR):
		for x in range(0,CELLS.x,SECTOR):
			var start:=Vector2i(x,y)
			var span:=(CELLS-start).min(Vector2i(SECTOR,SECTOR))
			var ground_mesh:=MeshInstance3D.new()
			ground_mesh.name="Terrain_%d_%d"%[x,y]
			ground_mesh.mesh=_section(start,span)
			ground_mesh.material_override=material
			ground_mesh.position.y=-.021
			ground_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(ground_mesh)

static func coordinate(cell:Vector2i)->Vector2:
	var p:=Vector2(CELLS/2-cell)*SPACING
	# Stretch only the final strip. The fragment shader cuts the shoreline.
	if cell.x==0 or cell.x==CELLS.x:p.x=signf(p.x)*2900.
	if cell.y==0 or cell.y==CELLS.y:p.y=signf(p.y)*2900.
	return p

static func _flat(first:Vector2i)->bool:
	var upper:=coordinate(first)
	var lower:=coordinate(first+Vector2i(PATCH,PATCH))
	for hill:Vector4 in RIDGES:
		var centre:=Vector2(hill.x,hill.y)
		var near:=(centre.clamp(lower,upper)-centre)/Vector2(hill.z,hill.w)
		if near.length_squared()<1.00001:return false
	return true

static func _section(start:Vector2i,span:Vector2i)->ArrayMesh:
	var stride:=span.x+1
	var map:=PackedInt32Array()
	map.resize(stride*(span.y+1))
	map.fill(-1)
	var positions:=PackedVector3Array()
	var normals:=PackedVector3Array()
	var tangents:=PackedFloat32Array()
	var indices:=PackedInt32Array()
	for oy in range(0,span.y,PATCH):
		for ox in range(0,span.x,PATCH):
			var flat:=_flat(start+Vector2i(ox,oy))
			var base:=oy*stride+ox
			for j in PATCH+1:
				for i in PATCH+1:
					if flat and i!=0 and i!=PATCH and j!=0 and j!=PATCH and (i!=HALF or j!=HALF):continue
					var k:=base+j*stride+i
					if map[k]>=0:continue
					map[k]=positions.size()
					var p:=coordinate(start+Vector2i(ox+i,oy+j))
					var h:=.0 if flat else altitude(p)
					positions.append(Vector3(p.x,h,p.y))
					var rise:=gradient(p) if h>.00001 else Vector2.ZERO
					normals.append(Vector3(-rise.x,1,-rise.y).normalized())
					var tx:=Vector2(1,rise.x).normalized()
					tangents.append(tx.x)
					tangents.append(tx.y)
					tangents.append(.0)
					tangents.append(1.)
			if flat:
				var center:=map[base+HALF*stride+HALF]
				var edge:=base
				for step:int in [1,stride,-1,-stride]:
					for i in PATCH:
						indices.append(center)
						indices.append(map[edge])
						edge+=step
						indices.append(map[edge])
			else:
				for j in PATCH:
					var k:=base+j*stride
					for i in PATCH:
						indices.append(map[k])
						indices.append(map[k+1])
						indices.append(map[k+stride])
						indices.append(map[k+1])
						indices.append(map[k+stride+1])
						indices.append(map[k+stride])
						k+=1
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=positions
	arrays[Mesh.ARRAY_NORMAL]=normals
	arrays[Mesh.ARRAY_TANGENT]=tangents
	arrays[Mesh.ARRAY_INDEX]=indices
	var result:=ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return result

# Navigation, tire sweeps, police routes, conversations and mission volumes
# all use the same 2D street plan. Convert local jump and roll displacement
# into world elevation only after each simulation step. Never carry a pose
# through a teleport, a new trip, or reuse of a pooled walker.
var poses:Dictionary={}
# The entire downtown fleet can be at sea level. An empty pose cache
# therefore does not say whether a simulation step is in progress.
var planar:=false

func begin_step() -> void:
	planar=true
	for actor in poses:
		if not is_instance_valid(actor):continue
		var record:Array=poses[actor]
		if actor.has_meta("actor_shadow"):
			ObjectValues.write(actor.get_meta("actor_shadow"), "grade",Vector2.ZERO)
		if is_equal_approx(actor.position.y,record[1]):
			actor.position.y=record[0]
		if record.size()>2 and is_equal_approx(actor.rotation.x,record[2]) and is_equal_approx(actor.rotation.z,record[3]):
			actor.rotation=Vector3(0,actor.rotation.y,0)
	poses.clear()

func place(actor:Node3D, wheels:=false) -> void:
	if not actor or not actor.visible or poses.has(actor):return
	var at:=actor.position
	var height:=ground(at)
	if height<.00001:return
	var record:=[at.y,at.y+height]
	actor.position.y+=height
	var slope:=gradient(Vector2(at.x,at.z))
	if actor.has_meta("actor_shadow"):
		ObjectValues.write(actor.get_meta("actor_shadow"), "grade",slope)
	if wheels and absf(actor.rotation.x)+absf(actor.rotation.z)<.0001:
		actor.basis=tangent(actor.rotation.y,slope)
		record.append(actor.rotation.x)
		record.append(actor.rotation.z)
	poses[actor]=record

# Resolve the walking camera from the actor's finished world position. At a
# facade the shoulder offset can put the pivot *inside* the collision box.
# Start on the pavement instead and slide the boom along the wall. Preserve
# the player's yaw even when there's only room to lift the camera.
func _street_view(game: Node3D) -> void:
	if not game.running or game.current_car or not game.player.visible or game.boarding.active: return
	if game.immersion.active or game.photo_mode.active or game.wrecks.dead or game.boxing.camera_weight > .01: return
	if game.stores.passage.active or game.campaign.frozen(): return
	if game.backlot.job.active and game.backlot.job.stage >= 2: return
	var at: Vector3 = game.player.position
	var p := Vector2(at.x, at.z)
	var city: Node3D = game.city
	var tile := Vector2i((p / city.BLOCK).floor())
	if not city._has_standard_building(tile): return
	var wall: Rect2 = city._building_bounds(tile, .11 if city.island.lots.has(tile) else .48)
	var gap := p - p.clamp(wall.position, wall.end)
	var room := gap.length()
	if room > 4.: return
	# Some doorsteps extend slightly into the camera padding.
	if gap.is_zero_approx():
		var local := p - wall.get_center()
		gap = Vector2(signf(local.x),0) if absf(local.x)-wall.size.x*.5 > absf(local.y)-wall.size.y*.5 else Vector2(0,signf(local.y))
	var normal := Vector3(gap.x, 0, gap.y).normalized()
	var back := Vector3.BACK.rotated(Vector3.UP, game.view_yaw)
	var side := Vector3.RIGHT.rotated(Vector3.UP, game.view_yaw)
	var shoulder: float = .65 if game.close_camera else 0.
	var reach: float = (7.65 if game.close_camera else 11.3) * game.camera_zoom
	var lateral: float = 1.24 * game.camera_zoom if game.close_camera else 0.
	if game.pranks.raised > 0.:
		shoulder = lerpf(shoulder, .68, game.pranks.raised)
		reach = lerpf(reach, lerpf(6.03, 3.44, game.pranks.tight), game.pranks.raised)
		lateral = lerpf(lateral, .82, game.pranks.raised)
	var boom := back * reach + side * lateral
	if room + boom.dot(normal) > .88 and room + side.dot(normal) * shoulder > .2: return
	var pivot: Vector3 = at + Vector3.UP * (1.23 + game.jump_height * .3)
	pivot += normal * maxf(0., .48 - room)
	# Keep the lens beyond projecting sills and give the character headroom
	# when walking away from the wall with the camera directly behind them.
	boom += normal * maxf(0., .88 - room - boom.dot(normal))
	var lift := 1. - smoothstep(1., 4.5, boom.length())
	var slope: float = (.17 if game.close_camera else .52) + game.view_tilt
	var rise := maxf(-.72, boom.length() * tan(minf(slope,1.15)))
	var eye := at + boom
	eye.y = maxf(ground(eye) + .5, pivot.y + lerpf(rise, 3.64, lift))
	var clear: Vector3 = city.camera_clearance(pivot, eye, game.vehicle_obstacles)
	if clear.distance_squared_to(pivot) < 4.:
		clear = city.camera_clearance(pivot, eye + Vector3.UP * 3., game.vehicle_obstacles)
	if clear.distance_squared_to(pivot) < .01: return
	game.camera.position = clear
	game.camera.look_at(pivot - back * lift * 1.25, Vector3.UP)

func finish_step(game:Node3D) -> void:
	planar=false
	# Also lift the hidden player used by range checks while driving.
	if game.current_car and not game.player.visible:
		var p:Node3D=game.player
		var h:=ground(p.position)
		if h>0.0:
			poses[p]=[p.position.y,p.position.y+h]
			p.position.y+=h
	elif not game.metro.ride.active and not game.midway.trip.active and not game.stores.inside:
		place(game.player)
		_street_view(game)
	for car in game.vehicle_obstacles:
		place(car,true)
	place(game.current_car,true)
	place(game.police,true)
	for unit in game.pursuit.team:place(unit.officer)
	if game.campaign.alibi.active:place(game.campaign.alibi.guard)
	if game.campaign.alibi.walking>0.:place(game.campaign.alibi.guest)
	for citizen in game.people:
		place(citizen)
	for vapor in game.clouds:
		place(vapor)
