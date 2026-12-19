extends RefCounted

# An urban block is four commercial lots. Each property has a back
# frontage. The alleys join all four lanes and remain completely open.
const COLORS:=[Color("e99741"),Color("008472"),Color("b84536"),Color("286693"),Color("762c4c"),Color("475f49")]
const TYPES:=[&"LoadingDocks",&"Arcades",&"Galleries"]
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
