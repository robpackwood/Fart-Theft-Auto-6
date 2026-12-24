extends RefCounted

# Body coordinates in metres. Measure the centre of each projector
# group and aim the beam from just beyond the clear cover. Positive
# X is the passenger side of an unrotated, left-hand-drive car.
const FRONT:=[
	Vector3(.698,.591,-2.253),Vector3(.670,.465,-1.928),Vector3(.632,.417,-1.993),
	Vector3(.630,.588,-2.257),Vector3(.630,.521,-2.257),Vector3(.658,.626,-2.375),
	Vector3(.695,.968,-2.438),Vector3(.692,.800,-2.522),Vector3(.597,.662,-2.181),
	Vector3(.696,.906,-2.679),Vector3(.708,.707,-2.21),Vector3(.638,.624,-2.308),
	Vector3(.663,.653,-2.309),Vector3(.736,.837,-2.552),Vector3(.691,.571,-1.96)]
const REAR:=[
	Vector3(.725,.835,2.255),Vector3(.733,.731,1.914),Vector3(.703,.76,1.957),
	Vector3(.677,.791,2.235),Vector3(.677,.791,2.235),Vector3(.720,.986,2.351),
	Vector3(.795,1.016,2.21),Vector3(.805,.971,2.493),Vector3(.618,.923,2.162),
	Vector3(.794,1.049,2.656),Vector3(.708,.693,2.172),Vector3(.716,.793,2.286),
	Vector3(.662,.814,2.313),Vector3(.765,1.041,2.53),Vector3(.679,.704,1.962)]
const REVERSE:=[
	Vector3(.494,.791,2.27),Vector3(.494,.684,1.929),Vector3(.417,.707,1.99),
	Vector3(.488,.746,2.235),Vector3(.488,.746,2.235),Vector3(.494,.928,2.365),
	Vector3(.791,.799,2.209),Vector3(.801,.754,2.501),Vector3(.522,.871,2.159),
	Vector3(.79,.831,2.653),Vector3(.417,.672,2.16),Vector3(.536,.757,2.285),
	Vector3(.433,.817,2.3),Vector3(.43,1.02,2.542),Vector3(.421,.735,1.955)]
const PROJECTOR:=0
const REFLECTOR:=1
const WIDE:=2
const PROFILE:=[0,0,0,1,1,0,2,2,0,2,1,0,0,2,0]
const TINT:=[Color("eff5ff"),Color("ffdb9e"),Color("ffeed6")]

static func frame(car:Node3D)->Transform3D:
	var base:=car.global_transform
	if not car.has_meta("spring_rest") or not car.has_meta("cabin_glass"):return base
	var panel:Node3D=car.get_meta("cabin_glass")
	var rest:Dictionary=car.get_meta("spring_rest")
	var key:=panel.get_instance_id()
	if rest.has(key):
		var parked:Transform3D=rest[key]
		return (panel.global_transform*parked.affine_inverse()).orthonormalized()
	return base

static func configure(beam:SpotLight3D,id:int,side:float)->void:
	var pos:Vector3=FRONT[id]
	beam.position=Vector3(pos.x*side,pos.y,pos.z)
	beam.rotation.x=-atan2(pos.y,7.2)
	beam.light_color=TINT[PROFILE[id]]
	beam.light_volumetric_fog_energy=.12
	beam.spot_range=16.25 if side!=.0 else 12.
	beam.spot_angle=26. if side!=.0 else 33.
	beam.spot_angle_attenuation=1.6
	beam.spot_attenuation=.943

# One spill light covers a reversing pair. Move it towards the surviving
# lens when a circuit fails, without erasing the current suspension pose.
static func reversing(car:Node3D,beam:SpotLight3D,design:int,power:Vector4)->void:
	var location:Vector3=REVERSE[design]
	location.x*=(power.w-power.z)/maxf(.001,power.z+power.w)
	location.z+=.036
	var rest:Dictionary=car.get_meta("spring_rest",{})
	var key:=beam.get_instance_id()
	if rest.has(key):
		var previous:Transform3D=rest[key]
		var desired:=Transform3D(previous.basis,location)
		beam.transform=beam.transform*previous.affine_inverse()*desired
		rest[key]=desired
	else:beam.position=location
	beam.light_energy=.34*(power.z+power.w)
