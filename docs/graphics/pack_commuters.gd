extends SceneTree

const SRC:="res://.build-tools/graphics/models/"
const OUT:="res://assets/detail/commuters.res"
const NAMES:=["Henley","Overshirt","FlightJacket","ServiceBlouse"]
const BASE:=19
const LEFT:=26
const RIGHT:=27

func panel(id:int)->Array:
	var packed:=FileAccess.get_file_as_bytes(SRC+NAMES[id]+"2.tri").to_float32_array()
	assert(packed.size()>6000 and packed.size()%60==0)
	var builder:=SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in range(0,packed.size(),20):
		var p:=Vector3(packed[k],packed[k+1],packed[k+2])
		var n:=Vector3(packed[k+3],packed[k+4],packed[k+5])
		var role:=int(packed[k+9])
		assert(n.is_finite() and p.is_finite() and p.length()<.64 and role>=BASE and role<=RIGHT)
		builder.set_normal(n.normalized() if n.length_squared()>.8 else Vector3.FORWARD)
		builder.set_color(Color(packed[k+6],packed[k+7],packed[k+8]))
		builder.set_uv(Vector2(role,id))
		builder.add_vertex(p)
	builder.index()
	var result:=builder.commit_to_arrays()
	var p:PackedVector3Array=result[Mesh.ARRAY_VERTEX]
	var uv:PackedVector2Array=result[Mesh.ARRAY_TEX_UV]
	var indices:PackedInt32Array=result[Mesh.ARRAY_INDEX]
	var torso:=PackedInt32Array()
	var driver:=PackedInt32Array()
	var visitor:=PackedInt32Array()
	for k in range(0,indices.size(),3):
		var a:=uv[indices[k]].x
		assert(a==uv[indices[k+1]].x and a==uv[indices[k+2]].x)
		if a==LEFT:driver.append_array(indices.slice(k,k+3))
		elif a==RIGHT:visitor.append_array(indices.slice(k,k+3))
		else:torso.append_array(indices.slice(k,k+3))
	assert(driver.size()==visitor.size() and driver.size()>2000)
	print(NAMES[id]," points ",p.size()," visible triangles ",(torso.size()+driver.size())/3.)
	return [p,result[Mesh.ARRAY_NORMAL],uv,result[Mesh.ARRAY_COLOR],torso,driver,visitor]

func _initialize()->void:
	var library:=Resource.new()
	for id in NAMES.size():library.set_meta(NAMES[id],panel(id))
	if ResourceSaver.save(library,OUT,ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(1)
		return
	var verify:=ResourceLoader.load(OUT,"",ResourceLoader.CACHE_MODE_IGNORE)
	for label in NAMES:assert(verify.get_meta(label).size()==7)
	print("PASS commuter clothing")
	quit()
