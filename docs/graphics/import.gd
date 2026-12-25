extends SceneTree
# Run headless from the root. Only overwrite a game resource after all
# geometry, weights, levels of detail and optional armature validate.
const DIR:="res://.build-tools/graphics/models/"
const DEST:="res://assets/missions/"
const FIELDS:=20
const CRANES:=["TowerCrane","LuffingCrane"]
const ROOFS:=["Summit","FoldedGlass","Belvedere","Stacks","Terrace","TheDraft","SilverCrest",
	"CopperLantern","SkyTable","RelayHouse","Orangery"]
const DISTRICTS:=["FondantBase","FondantMiddle","FondantTop","FirstDance","BreezyPorch","NewsCamera","Parasol","BeachTowel","PierOffice","WeatherPier","FieldMic","SeaBreeze","Anemometer","WaterMain","PavementBreaker","FoundryFrame","FreightHoist","SwitchBoard","IronLanding","ReturnStair",
	"BelvedereRail","RivieraShade","ExchangeFins","BrassRecess","ChromeRecess",
	"MicroLink","TwinFlue","ExtractorFan","BeaconRoom","CascadeVent","RadioShaft",
	"DockSeal","RefuseSkip","ShippingPallet","ColdChain","RushParcels","StoreRun","CivicClock","MapLamp","TouringWheel",
	"IslandFerry","CoastLaunch","SidewalkCoffee","TextMessage","Groceries","PavementBistro","DanishPlate","DoubleSlider","StreetTaco","CornerSlice","ChiliBowl"]
const FRAMES:=["FlutedPier","SteelWing","Spandrel","Diagrid","LiftSpine"]
# Only rigid models. Their silhouettes stay fixed as the camera crosses
# the detailed mesh thresholds. Animated parts need their vertex shader.
const CASTERS:=["CargoLong","PierKerb","PierFender","PierLight",
	"ControlGate","FlueRail","StackCage","SteamRack","JettyBeacon"]
var errors:=0

func _initialize()->void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEST))
	for name in OS.get_cmdline_user_args():
		if not pack_mesh(name):errors+=1
	if errors==0:print("PASS Blender mission mesh import")
	quit(errors)

func pack_mesh(key:String)->bool:
	var bones:Array=JSON.parse_string(FileAccess.get_file_as_string(DIR+key+".json"))
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sizes:=PackedInt32Array()
	var limit:=56. if key in CRANES else 12.
	var vessel:=key in ["IslandFerry","CoastLaunch"]
	var glazing:=SurfaceTool.new()
	if vessel:glazing.begin(Mesh.PRIMITIVE_TRIANGLES)
	for level in [2,1,0]:
		var data:=FileAccess.get_file_as_bytes(DIR+key+str(level)+".tri").to_float32_array()
		if data.size()==0 or data.size()%(3*FIELDS)!=0:return false
		sizes.append(data.size()/FIELDS)
		for k in range(0,data.size(),FIELDS):
			var p:=Vector3(data[k],data[k+1],data[k+2])
			var n:=Vector3(data[k+3],data[k+4],data[k+5])
			if not n.is_finite() or absf(n.length()-1.)>.004 or not p.is_finite() or p.length()>limit:
				push_error("Bad coordinates in %s level %d offset %d"%[key,level,k])
				return false
			# Transparent bridge and saloon windows move with the ship,
			# but need their own draw after the opaque cabin fittings.
			if vessel and int(data[k+9])==12:
				sizes[-1]-=1
				if level==2:
					glazing.set_normal(n)
					glazing.add_vertex(p)
				continue
			tool.set_normal(n)
			tool.set_color(Color(data[k+6],data[k+7],data[k+8]))
			if key=="Bottlenose":
				# Side projection in bind space keeps fine marks anchored to skin.
				tool.set_uv(Vector2((p.z+1.2)/2.74,p.y+.46+absf(p.x)*.14))
			else:
				tool.set_uv(Vector2(data[k+10],data[k+11]))
			tool.set_uv2(Vector2(data[k+9],p.x))
			if not bones.is_empty():
				var ids:=PackedInt32Array([int(data[k+12]),int(data[k+13]),int(data[k+14]),int(data[k+15])])
				for id in ids:
					if id<0 or id>=bones.size():return false
				var weights:=data.slice(k+16,k+20)
				if absf(weights[0]+weights[1]+weights[2]+weights[3]-1.)>.001:return false
				tool.set_bones(ids)
				tool.set_weights(weights)
			tool.add_vertex(p)
	tool.index()
	var arrays:=tool.commit_to_arrays()
	var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	if sizes[0]<=sizes[1] or sizes[1]<=sizes[2] or indices.size()!=sizes[0]+sizes[1]+sizes[2]:return false
	var thresholds:=Vector2(.003,.012)
	if key=="Bottlenose":thresholds=Vector2(.008,.026)
	elif key=="Beans":thresholds=Vector2(.009,.031)
	elif key=="Solar":thresholds=Vector2(.009,.024)
	elif key in ["ControlGate","GeneratingHall","AirCooler"]:thresholds=Vector2(.018,.062)
	elif key in CRANES:thresholds=Vector2(.092,.198)
	elif key in ROOFS:thresholds=Vector2(.024,.062)
	elif key in ["Parasol","BeachTowel"]:thresholds=Vector2(.006,.027)
	elif key in ["PierOffice","BreezyPorch"]:thresholds=Vector2(.013,.054)
	elif key in ["NewsCamera","WeatherPier","FieldMic","SeaBreeze","Anemometer"]:thresholds=Vector2(.003,.012)
	elif key in ["WaterMain","PavementBreaker","ColdChain","RushParcels","StoreRun"]:thresholds=Vector2(.006,.017)
	elif key in ["MapLamp","TouringWheel","Groceries","SidewalkCoffee","TextMessage","PavementBistro","DanishPlate","DoubleSlider","StreetTaco","CornerSlice","ChiliBowl"]:thresholds=Vector2(.004,.008)
	elif vessel:thresholds=Vector2(.038,.128)
	elif key in DISTRICTS:thresholds=Vector2(.021,.068)
	elif key in FRAMES:thresholds=Vector2(.052,.146)
	var split:=sizes[0]+sizes[1]
	arrays[Mesh.ARRAY_INDEX]=indices.slice(0,sizes[0])
	var mesh:=ArrayMesh.new()
	mesh.resource_name=key
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{
		thresholds.x:indices.slice(sizes[0],split),thresholds.y:indices.slice(split)})
	if not bones.is_empty():
		var skin:=Skin.new()
		var parents:=PackedInt32Array()
		for b in bones:
			# The runtime poses use game-space joint axes. The exported
			# Blender groups bind at their rest heads in the same coordinates.
			var center:=Vector3(b[2][0],b[2][1],b[2][2])
			skin.add_named_bind(b[0],Transform3D(Basis.IDENTITY,-center))
			parents.append(int(b[1]))
		mesh.set_meta("armature",skin)
		mesh.set_meta("parents",parents)
	if key in CASTERS:
		var silhouette:=FileAccess.get_file_as_bytes(DIR+key+"Shade0.tri").to_float32_array()
		if silhouette.is_empty() or silhouette.size()%(3*FIELDS)!=0 or silhouette.size()>=sizes[2]*FIELDS:
			push_error("Run docs/graphics/dock_shadows.py before importing "+key)
			return false
		var shadow:=SurfaceTool.new()
		shadow.begin(Mesh.PRIMITIVE_TRIANGLES)
		var bounds:=mesh.get_aabb().grow(.025)
		for k in range(0,silhouette.size(),FIELDS):
			var p:=Vector3(silhouette[k],silhouette[k+1],silhouette[k+2])
			var n:=Vector3(silhouette[k+3],silhouette[k+4],silhouette[k+5])
			if not bounds.has_point(p) or not n.is_normalized():
				push_error("Misaligned shadow in "+key+" at "+str(p))
				return false
			shadow.set_normal(n)
			shadow.add_vertex(p)
		shadow.index()
		var caster:=shadow.commit()
		if caster.get_surface_count()!=1:return false
		caster.resource_name=key+"Shadow"
		mesh.set_meta("caster",caster)
	if vessel:
		glazing.index()
		var panes:=glazing.commit()
		if panes.get_surface_count()!=1 or panes.surface_get_array_index_len(0)<48:return false
		panes.resource_name=key+"Glass"
		mesh.set_meta("panes",panes)
	mesh.set_meta("indices",sizes)
	print("DATA ",key," ",sizes," ",mesh.get_aabb()," bones ",bones.size())
	var folder:="res://assets/detail/" if key=="Solar" or key in CRANES or key in ROOFS or key in FRAMES or key in DISTRICTS else DEST
	# Apple and Windows development filesystems can resolve a mesh name
	# to an existing texture even when the spelling differs by case.
	var file:=key+".res"
	for old in DirAccess.get_files_at(folder):
		if old.nocasecmp_to(file)!=0:continue
		if old!=file or not ResourceLoader.load(folder+old,"",ResourceLoader.CACHE_MODE_IGNORE) is ArrayMesh:
			push_error("Cannot replace "+folder+old+" with "+file)
			return false
	return mesh.get_surface_count()==1 and ResourceSaver.save(mesh,folder+file,ResourceSaver.FLAG_COMPRESS)==OK
