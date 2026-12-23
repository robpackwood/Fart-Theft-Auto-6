extends SceneTree

const Kit:=preload("res://docs/overnight/roof_parts.gd")
const DIR:="res://.build-tools/overnight/porches/"
const LIMIT:=AABB(Vector3(-5.92,-.015,-4.56),Vector3(11.84,7.96,10.91))
const PARTS:=["Gables","BarrelTiles","SunBreaks","Balconies"]

func valid(mesh:ArrayMesh)->bool:
	if not mesh:return false
	var data:=mesh.surface_get_arrays(0)
	var positions:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var tags:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	var ends:PackedInt32Array=mesh.get_meta("indices")
	if ends[0]>72000 or ends[1]>12900 or ends[2]>2100:return false
	var sides:={}
	var mailbox:=false
	for i in positions.size():
		var p:=positions[i]
		if tags[i].x==3.:
			var mount:=1.128 if mesh.resource_name=="SunBreaks" else 1.244
			if absf(absf(p.x)-mount)>.14 or absf(p.y-2.181)>.201 or absf(p.z-4.188)>.117:return false
			sides[signf(p.x)]=true
		if absf(p.x+2.154)<.18 and absf(p.y-1.163)<.065 and p.z>=6.242:return false
		if p.z>=6.206 and absf(p.x+2.154)<.315:mailbox=true
		if p.z>4. and absf(p.x)<.88 and p.y<2.415:return false
	return sides.size()==2 and mailbox

func _initialize()->void:
	var kit:=Resource.new()
	for key in PARTS:
		var mesh:=Kit.part(DIR,key,LIMIT,0,Vector2(.005,.022))
		if not valid(mesh) or not Kit.caster(DIR,key,mesh):
			push_error("Check pivots, lamp centres, post and door clearance at "+key)
			quit(1)
			return
		kit.set_meta(key,mesh)
	var digits:=Image.load_from_file(DIR+"digits.png")
	if not digits or digits.get_size()!=Vector2i(960,384) or digits.detect_alpha()==Image.ALPHA_NONE:
		push_error("Missing brass digits")
		quit(1)
		return
	for i in 10:
		var region:=digits.get_region(Rect2i((i%5)*192,(i/5)*192,192,192)).get_used_rect()
		print("DATA digit ",i," ",region)
		if region.size.y<108 or region.position.x<10 or region.end.x>182:
			push_error("Invalid digit "+str(i))
			quit(1)
			return
	digits.fix_alpha_edges()
	digits.generate_mipmaps()
	kit.set_meta("Numbers",ImageTexture.create_from_image(digits))
	var error:=ResourceSaver.save(kit,"res://assets/detail/porches.res",ResourceSaver.FLAG_COMPRESS)
	if error==OK:print("PASS four porches with three detail levels and shadow proxies")
	quit(error)
