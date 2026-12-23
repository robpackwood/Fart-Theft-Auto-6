extends SceneTree
# Recover the labelled fascia curves directly from the paint and dent model.
# Builder coordinates are metres across, up, aft. Lamp colours encode function.
const OUT := "res://.build-tools/overnight/coach/"
const Fleet := preload("res://scripts/fleet.gd")
const MODELS := [0,1,2,5,6,7,8,9]

class Draft extends "res://scripts/coachwork.gd":
	var bands := []
	var discs := []
	var intake := false
	var mirrors := []
	var windows := []
	var count := [0,0,0,0,0]

	func xyz(v:Vector3)->Array:
		return [v.x,v.y,v.z]

	func _quad(mat:int,a:Vector3,b:Vector3,c:Vector3,d:Vector3,face:Vector3,tint:=Color.WHITE)->void:
		count[mat]+=1
		super._quad(mat,a,b,c,d,face,tint)

	func _nose()->void:
		intake = true
		super._nose()
		intake = false

	func _signature(s:float,x:float,y:float)->void:
		intake = false
		super._signature(s,x,y)
		intake = true

	func _strut(a:Vector3,b:Vector3,w:float,h:float,tint:Color,mat:=INLAY)->void:
		# The new grille has a complete rolled edge.
		if maxf(absf(a.x),absf(b.x))<.55 and maxf(a.z,b.z)<-length_front+.08:
			return
		super._strut(a,b,w,h,tint,mat)

	func _band(dir:float,x:float,x2:float,y:float,y2:float,h:float,h2:float,tint:Color,push:=.008,mat:=INLAY)->void:
		if intake and absf(x)<.552 and absf(x2)<.552:
			var lip_light := lip-(.136 if square else .084)
			if id in [6,9] or y<lip_light-.062 or absf(x2)>.425:
				return
		bands.append([dir,x,x2,y,y2,h,h2,tint.to_html(false),push,mat])

	func _disc(dir:float,x:float,y:float,outer:float,inner:float,tint:Color,push:float,mat:=INLAY)->void:
		discs.append([dir,x,y,outer,inner,tint.to_html(false),push,mat])

	func _mirror(s:float)->void:
		var at:=Vector3(s*(width+.055),base_y+.139,start+.366)
		mirrors.append([s,xyz(at),xyz(_pane(s,at.z-.046,.22))])

	func _canopy()->void:
		super._canopy()
		for s:float in [-1.,1.]:
			var trim := []
			for pair:Array in [[start+.008,header],[header,tail],[tail,end-.012]]:
				var run := []
				for i in 17:
					var z := lerpf(pair[0],pair[1],float(i)/16.)
					run.append([xyz(_crown(s,z,1.)),xyz(_crown(s,z,.957)),xyz(_pane(s,z,.901)),xyz(_pane(s,z,.045))])
				trim.append(run)
			var posts := []
			for z in ([.42] if sport else ([.126,1.165] if tall and id!=9 else [.126])):
				var pillar := []
				for j in 6:
					pillar.append(xyz(_pane(s,z,.05+.182*j)))
				posts.append(pillar)
			windows.append([s,trim,posts])

	func profile()->Dictionary:
		return {"id":id,"bands":bands,"discs":discs,"mirrors":mirrors,"windows":windows,
			"sill":sill,"lip":lip,"pitch":ratio,"width":width,"tall":tall,"square":square,
			"ends":[[-length_front,_width(-length_front),lip],[length_back,_width(length_back),_belt(length_back)]],
			"envelope":[width,roof_y,radius,maxf(absf(header),absf(tail))*ratio]}

func _initialize()->void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	for id:int in MODELS:
		var builder := Draft.new()
		builder.form(id,Fleet.length_ratio(id),true)
		var path := OUT+"%02d"%id
		var file := FileAccess.open(path+".json",FileAccess.WRITE)
		file.store_string(JSON.stringify(builder.profile()))
		file.close()
		for slot in 5:
			file = FileAccess.open(path+"_%d.body"%slot,FileAccess.WRITE)
			if builder.count[slot] > 0:
				var tool: SurfaceTool = builder.surfaces[slot]
				tool.index()
				tool.generate_normals()
				var a := tool.commit_to_arrays()
				var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
				var colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
				var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				for k:int in indices:
					var v := vertices[k]
					var n := normals[k]
					var c := colors[k]
					file.store_buffer(PackedFloat32Array([-v.z*1.065,v.y*.94,v.x*.94,-n.z/1.065,n.y/.94,n.x/.94,c.r,c.g,c.b]).to_byte_array())
			file.close()
		print("DATA ",id," ",builder.bands.size()," bands ",builder.discs.size()," discs ",builder.count)
	print("PASS coach patterns")
	quit()
