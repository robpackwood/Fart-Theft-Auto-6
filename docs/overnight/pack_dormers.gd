extends SceneTree
const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/attic/"

func valid(mesh:ArrayMesh,bay:bool)->bool:
	if not mesh:return false
	var arrays:=mesh.surface_get_arrays(0)
	var positions:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
	var tags:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
	var levels:PackedInt32Array=mesh.get_meta("indices")
	var glazing:=0
	var pots:={}
	if levels[0]>9000 or levels[1]>1200 or levels[2]>290:return false
	for i in positions.size():
		var p:=positions[i]
		if tags[i].x==5.:
			if absf(p.x)>.43 or absf(p.y-.675)>.39 or absf(p.z)>.021 or not bay:return false
			glazing+=1
		elif not bay and p.y>1.2:
			pots[signf(p.x)]=true
	return glazing>0 if bay else pots.size()==2

func _initialize()->void:
	var parts:=Resource.new()
	for key:String in ["Dormer","Flue"]:
		var bay:=key=="Dormer"
		var bounds:=AABB(Vector3(-.716,.05,-1.13),Vector3(1.432,1.57,1.34)) if bay else AABB(Vector3(-.48,-.025,-.41),Vector3(.96,1.32,.82))
		var mesh:=Kit.part(DIR,key,bounds,0,Vector2(.009,.038))
		if not valid(mesh,bay) or not Kit.caster(DIR,key,mesh):
			push_error("Invalid "+key+" bounds, glass, pots or silhouette")
			quit(1)
			return
		parts.set_meta(key,mesh)
	var error:=ResourceSaver.save(parts,"res://assets/detail/dormers.res",ResourceSaver.FLAG_COMPRESS)
	if error==OK:print("PASS dormer and flue at three distances with shadows")
	quit(error)
