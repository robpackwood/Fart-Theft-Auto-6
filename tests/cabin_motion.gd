extends SceneTree

const Swing:=preload("res://scripts/cabin_motion.gd")
var failed:=false

func check(ok:bool,what:String)->void:
	if ok:print("OK ",what)
	else:
		push_error("FAIL "+what)
		failed=true

func corner(hz:int,sense:float)->Vector3:
	var motion:=Swing.new()
	var point:=Vector3.ZERO
	var dt:=1./hz
	var yaw:=3.11
	motion.advance(dt,.0,point,yaw,12.,0.,0.,0.,.0)
	for i in hz:
		yaw=wrapf(yaw+sense*.52*dt,-PI,PI)
		point+=Vector3.FORWARD.rotated(Vector3.UP,yaw)*12.*dt
		motion.advance(dt,(i+1)*dt,point,yaw,12.,0.,0.,0.,.0)
	return motion.angles

func _initialize()->void:
	var motion:=Swing.new()
	var h:=1./60.
	var still:=Vector3(0.,.16,0.)
	motion.advance(h,0.,Vector3.ZERO,0.,.0,0.,0.,0.,.16)
	check(motion.angles==still,"Idling leaves the cord at rest")
	for i in 30:
		motion.advance(h,(i+1)*h,Vector3.ZERO,.0,(i+1)*h*6.,.0,.0,.0,.16)
	check(motion.angles.x<-.20 and absf(motion.angles.z)<.001,"Launch pulls the card toward the seats")
	for i in 20:
		motion.advance(h,(31+i)*h,Vector3.ZERO,.0,maxf(0.,3.-(i+1)*h*11.),.0,.0,.0,.16)
	check(motion.angles.x>.23,"Braking swings it forward")
	var held:=motion.angles
	motion.advance(.0,1.,Vector3.ZERO,.0,12.,.0,.0,.0,.16)
	check(motion.angles==held,"Zero delta freezes both axes")
	for i in 320:
		motion.advance(h,(51+i)*h,Vector3.ZERO,.0,.0,.0,.0,.0,.16)
	check(motion.angles.distance_to(still)<.001,"Comes to rest at a stop")
	var left:=corner(60,1.)
	var right:=corner(60,-1.)
	check(left.z>.18 and absf(left.z+right.z)<.003 and absf(left.x)<.025,
		"A steady turn loads the outside of the car, including across PI")
	check(left.distance_to(corner(30,1.))<.026 and left.distance_to(corner(144,1.))<.019,
		"Same pendulum at 30, 60 and 144 Hz")
	var peak:=.0
	for i in 80:
		var angle:=motion.advance(.1,7.+i*.1,Vector3.ZERO,float(i)*.16,49.,.0,.21,.14,.16)
		peak=maxf(peak,Vector2(angle.x,angle.z).length())
	check(peak>.45 and peak<=Swing.MAX_ANGLE+.00001 and motion.rates.is_finite(),"Hard impacts stay within the mirror clearance")
	var pos:=Vector3(280.,.0,704.)
	motion.advance(h,14.9+h,pos,.0,1.,.0,.0,.0,.16)
	check(motion.angles==still and motion.rates==Vector3.ZERO,"A relocated car discards its previous motion")
	motion.advance(h,49.,pos,.1,11.,.0,.0,.0,.16)
	check(motion.angles==still,"Returning from beyond cabin range resets the sample")
	if not failed:print("PASS cabin_motion")
	quit(int(failed))
