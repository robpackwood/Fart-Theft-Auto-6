extends SceneTree

# Bake the relaxed hand once. Only the editor needs ImporterMesh.
# Share the player's UVs, detailed nails and knuckles across the crowd.
const HAND:=preload("res://assets/portraits/palm.res")
const OUT:="res://assets/portraits/resident_hand.res"
const DRIVING:="res://assets/portraits/driving_hand.res"

static func slope(pair:Vector2)->Vector3:
	var v:=pair*2.-Vector2.ONE
	var n:=Vector3(v.x,v.y,1.-absf(v.x)-absf(v.y))
	var fold:=clampf(-n.z,.0,1.)
	n.x-=signf(n.x)*fold
	n.y-=signf(n.y)*fold
	return n.normalized()

# Smooth the crease where thumb and index meet before decimation. The
# motion samples on either side of an atlas seam must share neighbours.
static func webbing(vertices:PackedVector3Array,normals:PackedVector3Array,triangles:PackedInt32Array)->void:
	var weld:={}
	var keys:=PackedInt32Array()
	var neighbours:={}
	var weights:=PackedFloat32Array()
	for i in vertices.size():
		var here:=vertices[i]
		var cell:=Vector3i((here*100000.).round())
		if not weld.has(cell):weld[cell]=i
		keys.append(weld[cell])
		var d:=here.distance_to(Vector3(.006,-.051,-.031))
		weights.append(1.-smoothstep(.008,.024,d))
	for k in triangles.size():
		var a:=keys[triangles[k]]
		if weights[a]==.0:continue
		if not neighbours.has(a):neighbours[a]={}
		for j in [1,2]:
			neighbours[a][keys[triangles[k/3*3+(k+j)%3]]]=true
	for pass_id in 10:
		var before:=vertices.duplicate()
		var axes:=normals.duplicate()
		for idx:int in neighbours:
			var point:=Vector3.ZERO
			var normal:=Vector3.ZERO
			for other:int in neighbours[idx]:
				point+=before[other]
				normal+=axes[other]
			vertices[idx]=before[idx].lerp(point/neighbours[idx].size(),weights[idx]*.53)
			normals[idx]=axes[idx].lerp(normal.normalized(),weights[idx]*.48).normalized()
	for k in vertices.size():
		if weights[k]>.0:
			vertices[k]=vertices[keys[k]]
			normals[k]=normals[keys[k]]

func _initialize()->void:
	var wheel:="wheel" in OS.get_cmdline_user_args()
	var curl:=1. if wheel else .23
	var output:=DRIVING if wheel else OUT
	var a:=HAND.surface_get_arrays(0)
	var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var tint:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
	var curve:PackedFloat32Array=a[Mesh.ARRAY_CUSTOM0]
	var fist:PackedFloat32Array=a[Mesh.ARRAY_CUSTOM1]
	var slopes:PackedFloat32Array=a[Mesh.ARRAY_CUSTOM2]
	for i in vertices.size():
		var j:=i*4
		vertices[i]=vertices[i].lerp(Vector3(curve[j],curve[j+1],curve[j+2]),curl)
		var curled:=slope(Vector2(slopes[j],slopes[j+1]))
		normals[i]=normals[i].lerp(curled,curl).normalized()
		tint[i].x=lerpf(tint[i].x,curve[j+3],curl)
		if wheel:
			const WRAP:=.299
			vertices[i]=vertices[i].lerp(Vector3(fist[j],fist[j+1],fist[j+2]),WRAP)
			normals[i]=normals[i].lerp(slope(Vector2(slopes[j+2],slopes[j+3])),WRAP).normalized()
			tint[i].x=lerpf(tint[i].x,fist[j+3],WRAP)
	webbing(vertices,normals,a[Mesh.ARRAY_INDEX])
	var input:=[]
	input.resize(Mesh.ARRAY_MAX)
	input[Mesh.ARRAY_VERTEX]=vertices
	input[Mesh.ARRAY_NORMAL]=normals
	input[Mesh.ARRAY_TEX_UV]=a[Mesh.ARRAY_TEX_UV]
	input[Mesh.ARRAY_INDEX]=a[Mesh.ARRAY_INDEX]
	var reducer:=ImporterMesh.new()
	reducer.add_surface(Mesh.PRIMITIVE_TRIANGLES,input)
	reducer.generate_lods(64.,25.,[])
	var keys:=["close","street","distant"]
	var remap:={}
	var data:=Resource.new()
	var sizes:=[]
	for k in 3:
		var goal:int=[3316,828,206][k]
		var best:=PackedInt32Array()
		for level in reducer.get_surface_lod_count(0):
			var indices:=reducer.get_surface_lod_indices(0,level)
			if best.is_empty() or abs(indices.size()-3*goal)<abs(best.size()-3*goal):best=indices
		if best.is_empty():
			push_error("No simplified hand built")
			quit(1)
			return
		for j in best.size():
			var source:=best[j]
			if not remap.has(source):remap[source]=remap.size()
			best[j]=remap[source]
		data.set_meta(keys[k],best)
		sizes.append(best.size()/3)
	var points:=PackedVector3Array()
	var axes:=PackedVector3Array()
	var grain:=PackedColorArray()
	for id:int in remap:
		var p:=vertices[id]
		var n:=normals[id]
		points.append(Vector3(-p.z,-p.x,-p.y))
		axes.append(Vector3(-n.z,-n.x,-n.y))
		# Preserve rest coordinates for continuous forearm detail. Fit the
		# small UV chart and its occlusion in one normalized byte channel set.
		var uv:Vector2=a[Mesh.ARRAY_TEX_UV][id]
		grain.append(Color(uv.x,uv.y,tint[id].x*(1.-.079*tint[id].y),smoothstep(-.019,.01,-p.y)))
	# Godot preserves the open wrist boundary through all simplifications.
	# Order and round it once for a common join with the skinned forearm.
	var rim:=PackedInt32Array()
	var order:={}
	for i in points.size():
		if points[i].z>=-.034:continue
		var angle:=atan2((points[i].y+.005)*1.2,points[i].x)
		order[fposmod(angle+.07854,TAU)]=i
	var around:=order.keys()
	around.sort()
	for angle in around:rim.append(order[angle])
	for k in keys:
		var level:PackedInt32Array=data.get_meta(k)
		for idx in rim:
			if not level.has(idx):
				push_error("Incompatible wrist ring at "+k)
				quit(1)
				return
	if rim.size()!=40:
		push_error("Expected a 40-point cuff")
		quit(1)
		return
	for i in rim.size():
		var theta:=TAU*i/rim.size()
		points[rim[i]]=Vector3(.030*cos(theta),.022*sin(theta)-.001,-.041)
		axes[rim[i]]=Vector3(.022*cos(theta),.030*sin(theta),.001).normalized()
	data.set_meta("rim",rim)
	data.set_meta("points",points)
	data.set_meta("normals",axes)
	data.set_meta("grain",grain)
	var error:=ResourceSaver.save(data,output,ResourceSaver.FLAG_COMPRESS)
	print(output,"   ",remap.size()," vertices, triangles per level ",sizes,"   ",error_string(error))
	quit(error)
