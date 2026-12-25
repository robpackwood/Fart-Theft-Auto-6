extends RefCounted

# An urban block is four commercial lots. Each property has a back
# frontage. The alleys join all four lanes and remain completely open.
const COLORS:=[Color("e99741"),Color("008472"),Color("b84536"),Color("286693"),Color("762c4c"),Color("475f49")]
const TYPES:=[&"LoadingDocks",&"Arcades",&"Galleries"]
const LOADS:={&"LoadingAprons":preload("res://assets/detail/DockSeal.res"),
	&"CommercialBins":preload("res://assets/detail/RefuseSkip.res"),
	&"Freight":preload("res://assets/detail/ShippingPallet.res")}
var deliveries:Dictionary[Vector2i,int]={}
var blocks:Dictionary[Vector2i,int]={}

func build(land:RefCounted)->void:
	for tile in land.lots:
		if tile.x%2 or tile.y%2 or tile.x==0 or tile.y==0:continue
		var cells:Array[Vector2i]=[tile,tile+Vector2i.LEFT,tile+Vector2i.UP,tile-Vector2i.ONE]
		var valid:=true
		for key in cells:
			if not land.lots.has(key) or land.suburbs.houses.has(key):
				valid=false
				break
		if not valid:continue
		var block:Vector2i=tile/2
		var seed_id:=absi(hash(block+Vector2i(4391,427)))
		var type:=0 if seed_id%10<4 else 1 if seed_id%10<7 else 2
		blocks[block]=type
		for key in cells:
			var tree:Color=land.grid.get_pixel(key.x+48,key.y+240)
			# Use only the unassigned alpha of the existing palm band.
			tree.a=2.+type
			land.grid.set_pixel(key.x+48,key.y+240,tree)
			_front(land,key,block,type,seed_id)

func _front(land:RefCounted,tile:Vector2i,block:Vector2i,type:int,seed_id:int)->void:
	var lot:Rect2=land.lots[tile]
	var center:=lot.get_center()
	var col:=absi(hash(tile+Vector2i(1394,581)))
	var side:=1 if col%2 else 0
	var dir:=Vector2.ZERO
	dir[side]=signf(block[side]*46.-center[side])
	var e:=center+dir*(lot.size[side]*.5+.062)
	var sill:float=land.Relief.altitude(e)
	var floor_level:float=land.Relief.altitude(center)
	var t:=Vector3(e.x,0,e.y)
	# Keep the building's own ground plane and the original collider.
	# Narrow edge columns fit even the smallest shop foundation.
	var color:=Color(COLORS[(seed_id/2+col/5)%COLORS.size()],float(col%103)/103.)
	var shape:=type if col%7!=1 else (type+1)%3
	var rotation:=3 if dir.x<-.1 else 1 if dir.x>.1 else 2 if dir.y<-.1 else 0
	# Keep the cornice level, and meet steep sidewalks with a low
	# plinth rather than leaving the whole display a metre in the air.
	var rise:=clampf((floor_level+3.09-sill)/3.09,.726,1.22)
	t.y=floor_level+3.09-3.09*rise
	land.upper_floors._fit(land,TYPES[shape],t,1.,color,rotation,rise)
	if shape==0 and tile not in land.DINERS and not land.doors.has(tile):
		_receiving(land,tile,block,t,rotation,rise,col)

# The whole number in the palm band's alpha remains the paving style.
# Four bits after the point encode a receiving bay, its cargo and facing.
# The ground shader uses those same measurements for contact and runoff.
func _receiving(land:RefCounted,tile:Vector2i,block:Vector2i,t:Vector3,rotation:int,rise:float,col:int)->void:
	var city:Node3D=land._city
	var yaw:=rotation*PI*.5
	var axes:=Basis(Vector3.UP,yaw)
	var nominal:float=land.Relief.ground(t)
	if absf(nominal-t.y)>.113 or rise<.93:return
	# Do not allow the loading ramp or a consignment into the through lane.
	var junction:=Vector2(block)*46.
	var face:=axes.z
	if absf(Vector2(t.x,t.z).dot(Vector2(face.x,face.z))-junction.dot(Vector2(face.x,face.z)))<4.32:return
	var tint:=Color(float(col%79)/79.,.0,.0,1.)
	land._instance(&"LoadingAprons",t,Vector3(1.,rise,1.),tint,yaw)
	var orientation:=Vector2(absf(face.z),absf(face.x))
	city.window_spill.register_loading_bay(tile,t+axes*Vector3(-.82,2.661*rise,.839),face)
	var corners:=Vector2(.26,.497)
	for x in [-3.145,1.505]:
		var at:=t+axes*Vector3(x,.74*rise,.29)
		var size:=corners if orientation.x>.5 else Vector2(corners.y,corners.x)
		city.obstacle(city,at,size)
		city.register_camera_prop(city,at+Vector3.UP*.51,Vector3(size.x,2.45*rise,size.y))
	var shelf:=Vector3(5.08,.431,1.17) if orientation.x>.5 else Vector3(1.17,.431,5.08)
	var roof:=t+axes*Vector3(-.82,2.743*rise,.59)
	city.register_camera_prop(city,roof,shelf)
	city.shelters.add(&"Receiving",AABB(roof-shelf*.5,shelf))
	var kind:=1
	var draw:=posmod(col>>6,9)
	if draw<6:
		var bin:=draw<3
		var site:=t+axes*(Vector3(-4.485,0,.883) if bin else Vector3(-1.78,0,.964))
		var shape:=Vector2(2.091,1.133) if bin else Vector2(1.31,.951)
		if orientation.x<.5:shape=Vector2(shape.y,shape.x)
		site.y=land.Relief.ground(site)
		var level:=true
		for i in [-.5,.5]:
			for j in [-.5,.5]:
				var corner:=site+Vector3(shape.x*i,0.,shape.y*j)
				var to_road:=Vector2(corner.x,corner.z)-junction
				if minf(absf(to_road.x),absf(to_road.y))<3.09 or maxf(absf(to_road.x),absf(to_road.y))>16.:
					level=false
				if absf(land.Relief.ground(corner)-site.y)>.019 or not city.clear_at(corner,.046):level=false
		if level:
			kind=2 if bin else 3
			land._instance(&"CommercialBins" if bin else &"Freight",site,Vector3.ONE,tint,yaw)
			city.obstacle(city,site,shape)
			city.register_camera_prop(city,site+Vector3.UP*.586,Vector3(shape.x,1.171,shape.y))
	var tag:=4*kind+rotation
	deliveries[tile]=tag
	var coords:=tile+Vector2i(48,240)
	var record:Color=land.grid.get_pixelv(coords)
	record.a+=float(tag)/64.
	land.grid.set_pixelv(coords,record)
