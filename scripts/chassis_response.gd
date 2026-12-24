extends RefCounted

# Suspension tuning in the same order as Fleet.design. The first two
# numbers are ride frequency (Hz) and damping ratio. The last two are
# pitch and roll deflection (radians per m/s²), including anti-roll bars.
const TUNING:=[
	Vector4(1.79,.57,.00171,.00317), # sedan
	Vector4(2.19,.67,.00125,.00221), # Jet
	Vector4(2.32,.69,.00113,.00204), # V12
	Vector4(1.48,.42,.00212,.00428), # older springs
	Vector4(1.64,.52,.00188,.00367),
	Vector4(1.88,.61,.00156,.00287),
	Vector4(1.56,.56,.00207,.00446), # van
	Vector4(1.68,.60,.00197,.00405), # SUV
	Vector4(1.98,.59,.00151,.00294),
	Vector4(1.61,.53,.00205,.00431), # truck
	Vector4(1.54,.51,.00201,.00394), # estate
	Vector4(2.03,.64,.00141,.00257), # BEAN-01
	Vector4(1.98,.68,.00148,.00283), # cruiser
	Vector4(1.84,.66,.00179,.00345), # patrol utility
	Vector4(2.21,.71,.00127,.00222)  # interceptor
]
var tuning:Vector4=TUNING[0]
var design:=-1
# Inputs shared by the drivetrain and nearby route-following cars.
var speed := 0.0
var steer_angle := 0.0
var lockup := 0.0
var travel := 0.0
var turn_distance := 0.0
var pitch:=.0
var bank:=.0
var pitch_rate:=.0
var bank_rate:=.0
var lift:=.0
var lift_rate:=.0

func tune(id:int)->void:
	design=id
	tuning=TUNING[id]

func reset_load()->void:
	pitch=.0
	bank=.0
	pitch_rate=.0
	bank_rate=.0
	lift=.0
	lift_rate=.0

# Load transfer is independent of road camber. Positive longitudinal
# acceleration lifts the nose. Leftward acceleration loads the right tires.
func transfer(dt:float,longitudinal:float,leftward:float)->void:
	var heave:=TAU*tuning.x
	lift_rate-=(lift*heave+2.*tuning.y*lift_rate)*heave*dt
	lift=clampf(lift+lift_rate*dt,-.023,.048)
	var dive:=clampf(longitudinal*tuning.z,-.049,.038)
	var lean:=clampf(-leftward*tuning.w,-.079,.079)
	var pitch_frequency:=TAU*tuning.x*1.19
	var roll_frequency:=TAU*tuning.x*1.08
	# Damp unloading more than initial compression. This also absorbs
	# a returning impact impulse without a sustained pendulum motion.
	var fore:=tuning.y*(1.28 if pitch_rate*pitch<0. else 1.)
	var side:=tuning.y*(1.29 if bank_rate*bank<0. else 1.)
	pitch_rate+=((dive-pitch)*pitch_frequency-2.*fore*pitch_rate)*pitch_frequency*dt
	bank_rate+=((lean-bank)*roll_frequency-2.*side*bank_rate)*roll_frequency*dt
	pitch=clampf(pitch+pitch_rate*dt,-.067,.054)
	bank=clampf(bank+bank_rate*dt,-.094,.094)
