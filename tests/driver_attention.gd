extends SceneTree

const Attention:=preload("res://scripts/driver_attention.gd")
var failed:=false

func check(ok:bool,what:String)->void:
	if not ok:
		failed=true
		push_error(what)

func transient(rate:int)->Vector3:
	var driver:=Attention.new()
	var h:=1./rate
	driver.advance(h,0.,.0,11.,Vector2.ZERO,.0,.0,.0)
	for j in roundi(.2*rate):
		driver.advance(h,(j+1)*h,.8,11.,Vector2(5.,-1.2),.016,-.035,.0)
	return driver.angles

func _initialize()->void:
	var driver:=Attention.new()
	var dt:=1./60.
	driver.advance(dt,.0,.0,13.,Vector2.ZERO,.0,.0,.0)
	driver.advance(dt,dt,1.,13.,Vector2.ZERO,.0,.0,.0)
	check(driver.angles.y>0. and driver.angles.y<.024 and driver.focus.x>.003,
		"Eyes lead the slower turn of the head")
	for j in 46:driver.advance(dt,(2+j)*dt,1.,13.,Vector2(6.,0.),.0,-.037,.0)
	check(driver.angles.y>.31 and driver.angles.y<.335 and driver.focus.x<.0026
		and driver.offset.x>.009 and driver.offset.x<.016,"Load toward outside shoulder, eyes toward bend")
	var held:=driver.angles
	driver.advance(.0,3.,-1.,-3.,Vector2.ZERO,.0,.0,.0)
	check(held==driver.angles,"No drift while paused")
	check(transient(30).distance_to(transient(60))<.003 and transient(144).distance_to(transient(60))<.007,
		"Comparable transient across frame rates")
	driver.advance(dt,2.,.0,.0,Vector2.ZERO,.0,.0,.0)
	check(driver.angles.y==.0 and driver.rate==Vector3.ZERO,"No stale swivel after a car comes back into view")
	driver.advance(dt,2.5,.0,9.,Vector2(.0,-8.),-.041,.0,.0)
	check(driver.offset.z<-.014 and driver.angles.x<-.014,"Braking moves the head toward the windshield")
	driver.advance(dt,5.1,.0,14.,Vector2.ZERO,.0,.0,.0)
	check(driver.mirror>.98 and driver.angles.y<-.18 and driver.focus.x<-.003 and driver.focus.y>.001,
		"Mirror above and to the right of the driver")
	for condition in [Vector3(0.,0.,0.),Vector3(.344,10.,0.),Vector3(.0,11.,.94)]:
		driver.advance(dt,5.1,condition.x,condition.y,Vector2.ZERO,0.,0.,condition.z)
		check(driver.mirror==.0,"Skip a glance when stopped, turning or bracing")
	driver.advance(dt,5.1,.0,16.,Vector2(0.,-6.),.0,.0,.0)
	check(driver.mirror==.0,"Keep eyes on road during a sudden stop")
	driver.advance(dt,8.,.0,-3.,Vector2.ZERO,.0,.0,.0)
	check(driver.mirror>.75 and driver.focus.y>.00082,"Reversing uses the inside mirror")
	var peaks:={}
	for i in 15:
		driver.reset()
		driver.phase=fposmod(i*.61803399,.99999)
		var first:=-1
		var frames:=0
		for j in 1200:
			driver.advance(dt,j*dt,.0,15.,Vector2.ZERO,.0,.0,.0)
			if driver.mirror>.1:
				if first<0:first=j
				frames+=1
		check(first>=0 and frames<88,"Short and occasional mirror checks")
		peaks[first]=true
	check(peaks.size()>=12,"Traffic does not glance in unison")
	if not failed:print("PASS driver_attention")
	quit(int(failed))
