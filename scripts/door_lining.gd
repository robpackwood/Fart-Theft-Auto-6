extends "res://scripts/studio_parts.gd"

# Padded insert, seal, door pocket, latch, window switch and woofer.
# All pieces pivot with the source skin, in vehicle coordinates.
const BOOT:=Color("272731")
const INSERT:=Color("52443e")
const TRIM:=Color("b5a797")
func lining(p:Dictionary,s:float)->void:
	var x:float=p.width-.116
	var height:float=p.belt-p.low
	var span:float=p.end-p.front
	var center:=Vector3(x*s,p.low+height*.49,(p.front+p.end)*.5)
	var inner:=Vector3.LEFT*s
	# The V12 intake presses the painted door inward by up to 115 mm.
	# Reduce only the outboard thickness, leaving the interior fixtures
	# and hand contact on the same plane as on the other coupés.
	var recess:=.078 if p.id==2 else .0
	pad_mesh(center+inner*recess*.5,Vector3(.156-recess,height*.991,span-.017),BOOT,VINYL,.024)
	pad_mesh(center+inner*.078,Vector3(.026,height*.515,span*.911),INSERT,VINYL,.012)
	pad_mesh(center+Vector3.UP*(height*.482)+inner*recess*.5,Vector3(.189-recess,.055,span-.011),CHARCOAL,VINYL,.018)
	_box(center+inner*.103+Vector3.UP*(height*.263),Vector3(.016,.019,span*.919),TRIM,11)
	var latch:=Vector3(s*(x-.108),p.belt-.137,p.front+span*.363)
	pad_mesh(latch,Vector3(.027,.081,.191),DARK,MAT,.012)
	_box(latch+inner*.021,Vector3(.016,.021,.153),STEEL,11)
	var rest:=Vector3(s*(x-.117),center.y-.021,p.front+span*.592)
	pad_mesh(rest,Vector3(.127,.083,span*.501),BOOT,VINYL,.031)
	for i in 3:
		_box(rest+Vector3(.0,.046,-.153+.047*i),Vector3(.055,.012,.035),JET)
		_box(rest+Vector3(.0,.053,-.153+.047*i),Vector3(.024,.003,.004),ICE,LAMP)
	var speaker_at:=Vector3(s*(x-.091),p.low+.14,p.front+.152)
	for i in 3:
		var rad:=.112-.013*i
		var count:=positions.size()
		cap(Vector3.ZERO,rad,.009,STEEL if i==1 else DARK,11 if i==1 else FOAM,28)
		var axis:=Basis(Vector3.BACK,s*PI*.5)
		for j in range(count,positions.size()):
			positions[j]=speaker_at+inner*(i*.009)+axis*positions[j]
			normals[j]=axis*normals[j]
	pad_mesh(Vector3((x-.127)*s,p.low+.091,p.end-.289),Vector3(.111,.131,.464),CHARCOAL,VINYL,.032)
	pad_mesh(Vector3((x-.127)*s,p.low+.157,p.end-.289),Vector3(.062,.006,.377),DARK,MAT,.002)
	for j in 2:
		var z:float=p.front+.036 if not j else p.end-.036
		var top_z:float=p.header if not j else z
		var inset:float=.106 if p.id in [6,7,9] else .144
		var at:=Vector3(s*(p.glass-.018),p.belt-.019,z)
		var roof:=Vector3(s*(p.glass-inset),p.top-.021,top_z)
		_bar(at,roof,.027,BOOT)
		if not j:_bar(roof,Vector3(roof.x,roof.y,p.end-.029),.021,BOOT)
	_box(Vector3((x-.013-recess*.5)*s,p.low+.073,p.end-.005),Vector3(.073,.044,.018),RED,LAMP)

func frame_kit(p:Dictionary,s:float)->void:
	var span:float=p.end-p.front
	var x:float=(p.width-.177)*s
	var z:float=p.end-span*.5
	var at:=Vector3(x,p.low-.046,z)
	pad_mesh(at,Vector3(.291,.093,span+.034),JET,MAT,.021)
	pad_mesh(at+Vector3.UP*.051,Vector3(.154,.015,span*.849),STEEL,11,.006)
	for i in 3:_box(at+Vector3((i-1)*.037,.061,.0),Vector3(.005,.006,span*.739),DARK)
	for j in [-1.,1.]:
		var post:=at+Vector3(.0,.037,j*(span*.5+.034))
		_box(post+Vector3.UP*((p.belt-p.low)*.5),Vector3(.22,p.belt-p.low,.072),BOOT,VINYL)
		_bar(post+Vector3(.093*s,.0,-j*.037),post+Vector3(.093*s,p.belt-p.low,-j*.037),.011,CHARCOAL)
		if j<0:
			for y in [.097,.314]:
				_box(post+Vector3(.048*s,y,.042),Vector3(.099,.068,.062),GRAY,11)
		else:_box(post+Vector3(.031*s,.279,-.051),Vector3(.06,.021,.041),STEEL,11)
