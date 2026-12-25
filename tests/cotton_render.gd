extends "res://tests/dressing_room.gd"

# Pose only the loose fabric. All body transforms, lighting and printing
# stay fixed so a camera move cannot pass as a moving fold.
func delta(a:Image,b:Image,lo:int,hi:int)->int:
	var total:=0
	for y in range(lo,hi):
		for x in range(120,528):
			var c:=a.get_pixel(x,y)-b.get_pixel(x,y)
			if maxf(absf(c.r),maxf(absf(c.g),absf(c.b)))>.018:total+=1
	return total

func run()->void:
	if not studio():return
	hero.performer.set_process(false)
	camera.size=.37
	for id in [1,2]:
		hero.choose_lead(id)
		hero._pose(.0)
		hero.performer.sync()
		for sleeve in hero.sleeves:sleeve.hide()
		var jersey:=hero.jersey
		var centre:=jersey.to_global(Vector3(.0,.164,-.13))
		camera.position=centre-jersey.global_basis.z*.7
		camera.look_at(centre,jersey.global_basis.y)
		var still:=await picture("drape%d"%id)
		ObjectValues.write(jersey,"shoulder_draw",1.)
		var left:=await picture("reach%d-left"%id)
		ObjectValues.write(jersey,"shoulder_draw",-1.)
		var right:=await picture("reach%d-right"%id)
		ObjectValues.write(jersey,"shoulder_draw",.0)
		var rest:=await picture("drape%d-rest"%id)
		var drape:=delta(left,still,112,310)
		var swing:=delta(left,right,112,310)
		var belt:=delta(left,right,345,383)
		var stop:=delta(still,rest,112,310)
		print("Garment ",id," reach, swing, belt, reset ",[drape,swing,belt,stop])
		check(drape>900 && swing>900 && belt<70 && stop<24,"Both reaches move the knit, preserve the binding and settle")
	await finish_studio("cotton_render")
