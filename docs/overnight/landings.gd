extends "res://docs/overnight/sideways.gd"

func run()->void:
	if not setup():return
	for car:Node3D in g.vehicle_obstacles:car.hide()
	for person:Node3D in g.people:person.hide()
	for i in 7:await process_frame
	var matches:={}
	var visits:=0
	var suburban:=0
	var apartments:=0
	for ref:Dictionary in g.stores.registry.fronts:
		if ref.zone!="house":continue
		var apartment:bool=ref.trade=="Apartment"
		if apartment:apartments+=1
		else:suburban+=1
		var key:String=("flat" if apartment else "porch")+str(ref.id-60)
		if not matches.has(key):matches[key]=[]
		if matches[key].size()<3:matches[key].append(ref)
	print("DATA ",apartments," apartments, ",suburban," houses. Views ",matches.keys())
	for key:String in matches:
		for j in matches[key].size():
			var ref:Dictionary=matches[key][j]
			var mark:=key+str(j)
			g.stores.windows.update(ref.step,{})
			var pose:Transform3D=ref.door.global_transform
			print("DATA ",mark," ",ref.title," ",ref.variant," ",ref.shift," ",ref.trade)
			await aim(mark,pose,Vector3(.246,1.404,3.612),Vector3(.81,1.123,.035),39.)
			if j==0:
				await aim(mark+"wide",pose,Vector3(2.08,1.423,7.749),Vector3(.81,1.616,.0),45.)
			visits+=1
	for key in ["porch00","flat10"]:
		var ref:Dictionary=matches[key.left(-1)][0]
		g.stores.windows.update(ref.step,{})
		var pose:Transform3D=ref.door.global_transform
		await aim(key+"lock",pose,Vector3(.958,1.387,.904),Vector3(1.34,1.001,.06),41.)
		await aim(key+"panel",pose,Vector3(.101,.71,.767),Vector3(.558,.44,.037),44.)
		await aim(key+"upper",pose,Vector3(.458,1.351,.921),Vector3(.83,1.49,.05),43.)
		await aim(key+"mail",pose,Vector3(1.28,1.077,.73),Vector3(.82,.971,.05),38.)
		await aim(key+"base",pose,Vector3(1.274,.541,.921),Vector3(1.432,.127,.015),47.)
	g.city.toggle_golden_hour()
	for key in ["porch0","porch1","porch2","porch3","flat0","flat2"]:
		var ref:Dictionary=matches[key][1]
		g.stores.windows.update(ref.step,{})
		var pose:Transform3D=ref.door.global_transform
		await aim(key+"amber",pose,Vector3(1.946,1.337,3.277),Vector3(.81,1.035,.028),41.)
	g.city.change_time()
	g.city.toggle_rain(g.camera)
	for key in ["porch0","porch1","porch2","porch3","flat0","flat1","flat2","flat3"]:
		var ref:Dictionary=matches[key][0]
		g.stores.windows.update(ref.step,{})
		var pose:Transform3D=ref.door.global_transform
		await aim(key+"wet",pose,Vector3(.383,1.393,3.594),Vector3(.81,1.14,.033),39.)
	g.sound.suspend()
	g.queue_free()
	await process_frame
	await create_timer(.46).timeout
	if not failed and visits>0:print("PASS homes")
	quit(int(failed or visits==0))
