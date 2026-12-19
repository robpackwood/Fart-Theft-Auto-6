extends RefCounted

# Distances in metres. A phase of PI covers one step, 2*PI covers one
# cycle of the same shoe. Simulation, footfall audio and pose share it.
const ANKLE := 0.098
const SPRINT := 8.05

static func length_at(speed: float) -> float:
	var travel := 0.48 + minf(speed,3.0)*0.205 + maxf(0.0,speed-3.0)*0.144
	return clampf(minf(travel,0.27+speed*0.34),0.30,1.90)

static func reach_at(length: float) -> float:
	return minf(.29,length*.44)+.025*smoothstep(1.32,1.88,length)

static func contact_span(length: float) -> float:
	return minf(.735/length,1.13)

# Position of the lowest part of the outsole as the ankle rolls around
# the heel or the toe. Use the same profile as Tailor.sneaker.
static func ankle_height(pitch: float) -> float:
	var c := cos(pitch)
	var s := sin(pitch)
	if pitch >= 0.0:
		return .008 + maxf(.090*c+.055*s,.087*c+.074*s)
	return .008 + maxf(maxf(.090*c-.133*s,.084*c-.174*s),maxf(.076*c-.197*s,.074*c-.207*s))

static func grounded(x: float, pitch: float) -> Vector3:
	var pivot := -.062 if pitch >= 0.0 else .176
	var roll := pivot*(1.0-cos(pitch))-.09*sin(pitch)
	return Vector3(x+roll,ankle_height(pitch),pitch)

# X is forward reach, Y is ankle height and Z is sole pitch. On the
# support leg, subtract the exact distance the runner just travelled.
# Only the airborne part of the step interpolates between key poses.
static func sample(phase: float, speed: float) -> Vector3:
	var unit := fposmod(phase,TAU)/PI
	var length := length_at(speed)
	var reach := reach_at(length)
	var stance := contact_span(length)
	var jog := smoothstep(1.65,4.92,speed)
	var sprint := smoothstep(4.9,SPRINT,speed)
	var roll := smoothstep(.26,.73,length)
	var strike := (.21-.067*jog-.06*sprint)*roll
	var push := (.58-.06*jog-.08*sprint)*roll
	if unit <= stance:
		var p := unit/stance
		var pitch := strike*(1.-smoothstep(.0,.235,p))-push*smoothstep(.60,1.,p)
		return grounded(reach-unit*length,pitch)
	var t := (unit-stance)/(2.-stance)
	var exit_speed := length*(2.-stance)
	var back := grounded(reach-stance*length,-push)
	var recover := Vector3(maxf(-.603,back.x-.080*exit_speed), .228+.115*jog+.097*sprint, -.66-.22*jog-.20*sprint)
	recover.y = lerpf(.141,recover.y,roll)
	recover.z *= roll
	var crest := grounded(reach,strike)
	var high := Vector3(crest.x+.036*exit_speed,.157+.036*jog+.043*sprint,strike+.088*roll)
	var result: Vector3
	if t < .235:
		var a := back+Vector3(-.068*exit_speed,.024+.014*jog+.037*sprint,-.094*roll)
		var b := recover-Vector3(0,.02+.02*sprint,-.05*roll)
		result = back.bezier_interpolate(a,b,recover,t/.235)
	elif t < .86:
		var a := recover+Vector3(0,.053+.053*sprint,-.133*roll)
		var b := high+Vector3(0,.013+.01*sprint,-.065*roll)
		result = recover.bezier_interpolate(a,b,high,(t-.235)/.625)
	else:
		var a := high+Vector3(0,-.003-.002*sprint,.014*roll)
		var b := crest+Vector3(.037*exit_speed,.009+.018*sprint,0)
		result = high.bezier_interpolate(a,b,crest,(t-.86)/.14)
	result.y = maxf(result.y,ankle_height(result.z))
	return result
