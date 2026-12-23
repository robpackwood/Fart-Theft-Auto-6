extends "res://scripts/counter_fittings.gd"

# The PU Pay replica has three separate bays per storey. Each front faces
# local +Z, and each section pivots around the centre of its own slab.
const WIDTH:=5.04
const HEIGHT:=3.34
const DEPTH:=6.1
const GLASS_PANE:=14
const LIMESTONE:=15
const BRICK:=16
const SLATE:=17
const GRIT:=18
const BRASS:=Color("f8be6e")
const BLUE:=Color("183453")
const GREEN:=Color("088388")
const PEARL:=Color("f3d5ac")
const BREAKER:=Color("ec5c38")
const ROSE:=Color("c74c3d")
const CORAL:=Color("f37a60")
const SILL:=Color("4f5c66")

func platform()->void:
	_box(Vector3.UP*.159,Vector3(15.59,.317,6.749),BLUE,SLATE)
	_box(Vector3.UP*.339,Vector3(15.739,.085,6.832),SILL,LIMESTONE)
	for i in 3:
		var p:=Vector3(0,.071+i*.089,3.91-.188*i)
		_box(p,Vector3(4.38-i*.348,.123,.42),PEARL,LIMESTONE)
		_box(p+Vector3.UP*.056,Vector3(4.427-i*.348,.04,.445),BLUE,SLATE)
	for side:float in [-1.,1.]:
		for i in 2:
			var foot:=Vector3(side*(2.43+3.744*i),.395,3.294)
			_box(foot+Vector3.UP*.241,Vector3(.673,.492,.561),SILL,SLATE)
			_box(foot+Vector3.UP*.494,Vector3(.737,.079,.637),PEARL,LIMESTONE)
			_box(foot+Vector3.UP*.576,Vector3(.555,.091,.491),BRASS,STEELWORK)
			oval(foot+Vector3.UP*.82,Vector3(.247,.297,.247),CHALK,.0,.0,LAMP,14)

func _pane(x:float,sill:float,w:float,h:float,z:float,side:int,shade:int)->void:
	var p:=Vector3(x,sill+h*.5,z)
	var d:=Vector3.BACK*side
	_box(p,Vector3(w+.152,h+.09,.099),BLUE,STEELWORK)
	var tint:Color=[Color("316883"),Color("447487"),Color("294762"),Color("34636a")][shade%4]
	_box(p+d*.047,Vector3(w,h,.045),tint,GLASS_PANE)
	for s:float in [-1.,1.]:
		var col:=p+Vector3.RIGHT*(w*.5+.046)*s
		_box(col+d*.062,Vector3(.113,h+.18,.18),GREEN,STEELWORK)
		_box(col+d*.16,Vector3(.04,h+.14,.029),BRASS,STEELWORK)
		_box(p+Vector3.UP*(h*.5+.031)*s+d*.104,Vector3(w+.32,.104,.265),PEARL,LIMESTONE)
		_box(p+Vector3.UP*(h*.5+.031)*s+d*.243,Vector3(w+.263,.021,.018),GILT,STEELWORK)
	_box(p+d*.106,Vector3(.055,h,.073),BLUE,STEELWORK)
	_box(p+Vector3.UP*(h*.301)+d*.103,Vector3(w,.068,.083),BLUE,STEELWORK)
	if shade%3:
		for k in (4+shade%6):
			var louver:=p+Vector3.UP*(h*.284-.081*k)+d*.082
			_box(louver,Vector3(w-.036,.043,.017),ALLOY if shade%2 else SILL,MAT)
	for j in 3:
		var slat:=p+Vector3.UP*(-h*.5-.184-j*.074)+d*.109
		_box(slat,Vector3(w+.05-.162*j,.038,.063),GREEN,STEELWORK)

func _front_door()->void:
	var anchor:=Vector3(0,0,DEPTH*.5)
	_box(anchor+Vector3.UP*1.518,Vector3(4.933,3.024,.138),GREEN,STEELWORK)
	for sign_x:float in [-1.,1.]:
		var door:=anchor+Vector3(.534*sign_x,.0,.082)
		_box(door+Vector3.UP*1.208,Vector3(1.044,2.434,.117),BRASS,STEELWORK)
		_box(door+Vector3(0,1.263,.056),Vector3(.931,2.077,.039),BLUE,GLASS_PANE)
		for j in 2:_box(door+Vector3(.0,.269+j*1.749,.09),Vector3(.92,.053,.046),GILT,STEELWORK)
		var handle:=door+Vector3(-.329*sign_x,.936,.178)
		_bar(handle,handle+Vector3.UP*.472,.032,BRASS)
		for n in 2:
			var at:=handle+Vector3.UP*(.426*n)
			_bar(at,at+Vector3.FORWARD*.106,.026,BRASS)
		var frame_p:=anchor+Vector3(sign_x*1.863,.0,.121)
		_box(frame_p+Vector3.UP*1.392,Vector3(1.238,2.839,.193),BLUE,SLATE)
		for j in 7:
			var height:=1.86-absf(j-3)*.263
			_box(frame_p+Vector3(sign_x*(j-3)*.113,1.408,.126),Vector3(.057,height,.078),BRASS,STEELWORK)
		_box(frame_p+Vector3(0,1.415,.177),Vector3(.144,.791,.076),CHALK,LAMP)
	var top:=anchor+Vector3(.0,2.769,.292)
	_box(top,Vector3(4.963,.571,1.253),BLUE,MAT)
	for s:float in [-1.,1.]:
		_box(top+Vector3.UP*.308*s,Vector3(5.073,.062,1.327),GILT,STEELWORK)
		_box(top+Vector3.UP*.263*s,Vector3(5.017,.028,1.291),ICE,LAMP)
		for j in 6:_box(top+Vector3(s*(1.673+j*.129),.0,.642),Vector3(.061,.333-j*.036,.049),BRASS,STEELWORK)
	for i in 15:cap(top+Vector3((i-7)*.308,-.357,.541),.045,.039,CHALK,LAMP,8)

func wing(row:int,side:int)->void:
	var base:=row==0
	var wall_color:Color=[PEARL,Color("ffc7a0"),Color("ffdfb4")][row]
	_box(Vector3.UP*HEIGHT*.5,Vector3(WIDTH-.005,HEIGHT-.015,DEPTH),wall_color,LIMESTONE)
	for sign_z:int in [-1,1]:
		var p:=Vector3(0,.0,sign_z*DEPTH*.5)
		_box(p+Vector3.UP*.31,Vector3(WIDTH,.643,.135),BLUE if base else SILL,SLATE)
		_box(p+Vector3.UP*.657,Vector3(WIDTH,.08,.239),BRASS,STEELWORK)
		_box(p+Vector3.UP*3.216,Vector3(WIDTH,.231,.291),PEARL,LIMESTONE)
		_box(p+Vector3.UP*3.237,Vector3(WIDTH,.097,.312),GREEN,MAT)
		if side==0 and base and sign_z>0:
			_front_door()
			continue
		for j in 2:
			var x:=1.149*(j*2-1)
			_pane(x,1.014,1.726,1.886,p.z,sign_z,5+row+j+side-sign_z)
		for j in [-1,1]:
			var pillar:=p+Vector3(j*2.329,.0,.104*sign_z)
			_box(pillar+Vector3.UP*1.639,Vector3(.371,3.298,.266),PEARL,LIMESTONE)
			for i in 3:_box(pillar+Vector3((i-1)*.079,1.729,sign_z*.131),Vector3(.044,2.718,.061),GILT if i==1 else ALLOY,STEELWORK)
			_box(pillar+Vector3.UP*.26,Vector3(.38,.534,.281),GREEN,SLATE)
			_box(pillar+Vector3.UP*2.941,Vector3(.385,.058,.305),BRASS,STEELWORK)
	if side==0:return
	var edge:=Vector3(side*WIDTH*.5,.0,.0)
	_box(edge+Vector3.UP*1.606,Vector3(.204,3.241,6.081),CHALK,BRICK)
	_box(edge+Vector3.UP*3.246,Vector3(.41,.219,6.299),PEARL,LIMESTONE)
	_box(edge+Vector3.UP*.351,Vector3(.396,.718,6.24),BLUE if base else SILL,SLATE)
	for j in range(-1,2):
		var w:=edge+Vector3(.14*side,1.97,j*1.864)
		_box(w,Vector3(.127,1.913,1.452),GREEN,STEELWORK)
		_box(w+Vector3.RIGHT*.062*side,Vector3(.08,1.752,1.319),BLUE,GLASS_PANE)
		_box(w+Vector3.RIGHT*.131*side,Vector3(.067,1.837,.055),GILT,STEELWORK)
		for k in [-1.,1.]:_box(w+Vector3(.111*side,k*.965,.0),Vector3(.364,.131,1.706),PEARL,LIMESTONE)
		_box(w+Vector3(.118*side,.397,.0),Vector3(.084,.057,1.384),GILT,STEELWORK)

func rooftop(side:int)->void:
	_box(Vector3(.0,.147,.0),Vector3(5.138,.294,6.779),BLUE,SLATE)
	for j in 3:
		var z:=6.791+j*.231
		_box(Vector3(0,.315+.153*j,0),Vector3(WIDTH+.07,.15,z),PEARL if j!=1 else GREEN,LIMESTONE if j!=1 else MAT)
	_box(Vector3(0,.745,0),Vector3(5.093,.139,7.263),BRASS,STEELWORK)
	_box(Vector3(0,.882,0),Vector3(5.051,.143,6.821),SILL,SLATE)
	if side==0:
		for i in 7:
			var x:float=(i-3)*.932
			var low:=Vector3(x,.921,2.638)
			_bar(low,low+Vector3.UP*2.331,.084,STEEL)
			_bar(low+Vector3.FORWARD*1.743,low+Vector3.UP*2.126,.075,STEEL)
		var p:=Vector3(0,2.394,2.913)
		_box(p,Vector3(6.891,2.462,.548),BRASS,STEELWORK)
		_box(p,Vector3(6.666,2.317,.583),BLUE,MAT)
		_box(p,Vector3(6.447,2.123,.599),ROSE,MAT)
		_box(p,Vector3(6.234,1.922,.621),BLUE,MAT)
		for s:float in [-1.,1.]:
			for k in 5:
				var t:=p+Vector3((3.537+k*.224)*s,.0,.0)
				_box(t,Vector3(.205,1.679-k*.236,.412),BRASS,STEELWORK)
				_box(t+Vector3.BACK*.215,Vector3(.083,1.514-k*.235,.052),ICE,LAMP)
			for k in range(-11,12):cap(p+Vector3(.262*k,.951*s,.326),.051,.049,CHALK,LAMP,7,PI*.5)
		return
	var wall:=Vector3(side*2.467,.0,.0)
	_box(wall+Vector3.UP*.438,Vector3(.667,.493,7.16),PEARL,LIMESTONE)
	_box(wall+Vector3.UP*.773,Vector3(.721,.118,7.351),BRASS,STEELWORK)
	var hvac:=Vector3(.0,.939,-1.17)
	_box(hvac+Vector3.UP*.553,Vector3(3.493,1.134,2.543),CHROME,STEELWORK)
	_box(hvac+Vector3.UP*1.09,Vector3(3.544,.143,2.591),SILL,STEELWORK)
	for k in 8:_box(hvac+Vector3(.0,.214+k*.093,1.27),Vector3(3.097,.058,.064),JET,STEELWORK)
	for j in [-1,1]:
		var rotor:=hvac+Vector3(.851*j,1.147,0)
		cap(rotor,.745,.168,DARK,MAT,19)
		for k in 5:
			var off:=Vector3.FORWARD.rotated(Vector3.UP,k*PI/5.)
			_bar(rotor+Vector3.UP*.17+off*.714,rotor+Vector3.UP*.17-off*.714,.026,SILL)
		cap(rotor+Vector3.UP*.155,.127,.065,STEEL,STEELWORK,14)

func nameplates(bay:Node3D,crown:Node3D)->void:
	_sign(bay,"C O L L E C T I O N S",Vector3(0,2.765,3.987),.391,2.977,CHALK)
	_sign(crown,"PU PAY",Vector3(.0,2.397,3.281),1.946,5.93,Color("ffe692"))
	for parent in [bay,crown]:
		var text:Label3D=parent.get_child(-1)
		text.visibility_range_end=196.
		text.no_depth_test=false
