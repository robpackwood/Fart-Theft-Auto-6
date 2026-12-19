extends RefCounted

# Clip a convex door opening out of the existing indexed coachwork.
# All output remains in donor coordinates. Paint, trim, glass, decals
# and impact deformation can consequently keep their usual shaders.
var points:PackedVector3Array
var normals:PackedVector3Array
var uv:PackedVector2Array
var tint:PackedColorArray
var coords:PackedVector3Array
var planes:Array[Plane]=[]
var marks:PackedInt32Array
var shell:PackedInt32Array
var leaf:PackedInt32Array

static func sizes(id:int)->Dictionary:
	# In metres, relative to the chassis centre. Both sides share a
	# profile. The long coupe doors run back to the sport B-pillar.
	var wagon:=id==10
	var old:=id in [3,4]
	var sport:=id in [1,2]
	var wide:=id in [6,7,9]
	var radius:=.399 if id in [6,9] else .376 if id in [5,7] else .332
	var first:=-(1.318*preload("res://scripts/fleet.gd").length_ratio(id)-radius-.11) if not wagon else -.691
	var front:=first if not old else -.893
	var end:=.318 if wagon else .416 if sport else .178 if old else .122
	var base:float=[.898,.773,.794,.921,.962,1.035,1.187,1.142,.991,1.219,.938][id]
	var roof:float=[1.437,1.243,1.219,1.516,1.584,1.638,1.901,1.786,1.53,1.87,1.43][id]
	var header:float=[-.48,-.32,-.447,-.361,-.322,-.47,-.642,-.651,-.519,-.604,-.413][id]
	var width:float=[.958,.983,.993,.958,.958,.992,1.,1.02,.938,1.037,1.016][id]
	var inner:float=[.79,.761,.747,.802,.811,.841,.892,.88,.812,.897,.879][id]
	var low:=.415 if wagon else .344 if old else .384 if wide else .322 if id==5 else .219 if sport else .253
	var at_handle:=base*.761+low*.239-.024
	if wagon or old:at_handle=.799
	return {"id":id,"low":low,"top":roof-(.087 if old else .108),"belt":base,"front":front,
		"end":end,"header":header+.049,"width":width,"glass":inner,
		"hinge":Vector3(width-.065,0,front+.023),
		"handle":Vector3(width+.044-(.048 if id==2 else .0),at_handle,end-.142)}

func _volume(profile:Dictionary,side:float)->void:
	var corner:Vector3=Vector3(0,profile.top,profile.header)
	var direction:=Vector3(.0,profile.belt,profile.front)-corner
	var rake:=direction.cross(Vector3.RIGHT).normalized()
	planes=[
		Plane(Vector3.RIGHT*side,.498 if profile.id==10 else .533),
		Plane(Vector3.UP,profile.low),Plane(Vector3.DOWN,-profile.top),
		Plane(Vector3.FORWARD,-profile.end),Plane(Vector3.BACK,profile.front),
		Plane(rake,rake.dot(corner))
	]

func split(source:Mesh,local:Transform3D,profile:Dictionary,side:float)->Dictionary:
	_volume(profile,side)
	var body:=ArrayMesh.new()
	var door:=ArrayMesh.new()
	var slots:=PackedInt32Array()
	var fixed:=PackedInt32Array()
	var count:=0
	for s in source.get_surface_count():
		var data:=source.surface_get_arrays(s)
		points=data[Mesh.ARRAY_VERTEX]
		normals=data[Mesh.ARRAY_NORMAL] if data[Mesh.ARRAY_NORMAL]!=null else PackedVector3Array()
		uv=data[Mesh.ARRAY_TEX_UV] if data[Mesh.ARRAY_TEX_UV]!=null else PackedVector2Array()
		tint=data[Mesh.ARRAY_COLOR] if data[Mesh.ARRAY_COLOR]!=null else PackedColorArray()
		var indices:PackedInt32Array
		if data[Mesh.ARRAY_INDEX]==null:
			indices.resize(points.size())
			for j in points.size():indices[j]=j
		else:indices=data[Mesh.ARRAY_INDEX]
		shell=PackedInt32Array()
		leaf=PackedInt32Array()
		coords=local*points
		marks.resize(points.size())
		var shared:=63
		for i in points.size():
			var q:=coords[i]
			var code:=0
			for n in planes.size():
				if planes[n].distance_to(q)<-.000001:code|=1<<n
			marks[i]=code
			shared&=code
		if shared==0:
			for j in range(0,indices.size(),3):
				var a:=indices[j]
				var b:=indices[j+1]
				var c:=indices[j+2]
				var mask:=marks[a]|marks[b]|marks[c]
				if marks[a]&marks[b]&marks[c]:
					shell.append(a)
					shell.append(b)
					shell.append(c)
				elif mask==0:
					leaf.append(a)
					leaf.append(b)
					leaf.append(c)
				else:_cut(PackedInt32Array([a,b,c]),mask)
		if leaf.is_empty():
			body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
			fixed.append(s)
		else:
			if not shell.is_empty():
				body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_pack(shell))
				fixed.append(s)
			door.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,_pack(leaf))
			slots.append(s)
			count+=leaf.size()/3
	return {"body":body,"door":door,"slots":slots,"fixed":fixed,"triangles":count}

func _cut(poly:PackedInt32Array,mask:int)->void:
	for n in planes.size():
		if not (mask&(1<<n)):continue
		var outside:=PackedInt32Array()
		var inside:=PackedInt32Array()
		var plane:=planes[n]
		var a:=poly[-1]
		var d:=plane.distance_to(coords[a])
		for b in poly:
			var e:=plane.distance_to(coords[b])
			if (d<-.000001)!=(e<-.000001):
				var t:=clampf(d/(d-e),.0,1.)
				var id:=points.size()
				coords.append(coords[a].lerp(coords[b],t))
				points.append(points[a].lerp(points[b],t))
				if normals.size():normals.append(normals[a].lerp(normals[b],t).normalized())
				if tint.size():tint.append(tint[a].lerp(tint[b],t))
				if uv.size():uv.append(uv[a].lerp(uv[b],t))
				inside.append(id)
				outside.append(id)
			if e<-.000001:outside.append(b)
			else:inside.append(b)
			a=b
			d=e
		_fan(outside,shell)
		if inside.size()<3:return
		poly=inside
	_fan(poly,leaf)

func _fan(polygon:PackedInt32Array,output:PackedInt32Array)->void:
	for k in range(2,polygon.size()):
		var a:=polygon[0]
		var b:=polygon[k-1]
		var c:=polygon[k]
		if (coords[b]-coords[a]).cross(coords[c]-coords[a]).length_squared()<1e-17:continue
		output.append(a)
		output.append(b)
		output.append(c)

func _pack(indices:PackedInt32Array)->Array:
	var verts:=PackedVector3Array()
	var normal_data:=PackedVector3Array()
	var paint:=PackedColorArray()
	var map:=PackedVector2Array()
	var links:=PackedInt32Array()
	links.resize(points.size())
	links.fill(-1)
	var order:=PackedInt32Array()
	order.resize(indices.size())
	for i in indices.size():
		var id:=indices[i]
		if links[id]<0:
			links[id]=verts.size()
			verts.append(points[id])
			if normals.size():normal_data.append(normals[id])
			if tint.size():paint.append(tint[id])
			if uv.size():map.append(uv[id])
		order[i]=links[id]
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=verts
	if normal_data.size():data[Mesh.ARRAY_NORMAL]=normal_data
	if paint.size():data[Mesh.ARRAY_COLOR]=paint
	if map.size():data[Mesh.ARRAY_TEX_UV]=map
	data[Mesh.ARRAY_INDEX]=order
	return data
