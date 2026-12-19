extends "res://scripts/high_street.gd"

# Open-air back streets. Large pieces stay at range. Tracks, conductor
# boxes, handles and ribs are kept in the two near levels of detail.
const SLATS:=20
const VARNISH:=21
const POSTER:=22
const HAZARD:=23
const GLASS_CASE:=24
const OAK:=Color("754a34")
const LATTE:=Color("f1d7a1")
const TILE:=Color("316d64")
const ANTHRACITE:=Color("28262c")

func _sill()->void:
	_box(Vector3(0,-.835,.085),Vector3(8.026,1.693,.237),ANTHRACITE,PATINA)
	_box(Vector3(0,-.056,.201),Vector3(8.036,.127,.072),BLUE,STEELWORK)

func dock()->void:
	_sill()
	_box(Vector3(0,1.46,.014),Vector3(7.96,3.223,.039),BLUE,SCREEN)
	_box(Vector3(-.82,1.32,.036),Vector3(4.392,2.73,.044),GALV,SLATS)
	_box(Vector3(-.82,2.73,.16),Vector3(4.71,.381,.296),BLACK,PATINA)
	_box(Vector3(2.52,1.18,.066),Vector3(1.37,2.48,.093),BLACK,MAT)
	_box(Vector3(2.52,1.157,.122),Vector3(1.228,2.34,.048),HIDE,VARNISH)
	for x in [-3.151,1.511]:
		_box(Vector3(x,1.33,.082),Vector3(.276,2.72,.141),BLACK,PATINA)
	far_shape()
	for x in [-3.151,1.511]:
		_box(Vector3(x,.66,.175),Vector3(.227,1.32,.092),HONEY,HAZARD)
		_box(Vector3(x,1.063,.185),Vector3(.286,.094,.105),BLUE,PATINA)
	for y in [.154,2.54]:_box(Vector3(-.82,y,.086),Vector3(4.38,.083,.055),BLACK,PATINA)
	for y in [1.65,1.885]:
		for k in 5:
			var p:=Vector3(k*.73-2.272,y,.074)
			_box(p,Vector3(.481,.147,.051),BLACK,MAT)
			_box(p+Vector3.BACK*.029,Vector3(.417,.102,.016),LIGHT,GLASS_CASE)
	_box(Vector3(2.52,1.678,.154),Vector3(.713,.53,.046),BLACK,PATINA)
	_box(Vector3(2.52,1.678,.182),Vector3(.609,.445,.021),LATTE,GLASS_CASE)
	_box(Vector3(3.53,1.32,.187),Vector3(.395,.707,.281),GALV,PATINA)
	_box(Vector3(2.52,2.571,.203),Vector3(.489,.213,.174),LIGHT,LAMP)
	_box(Vector3(-.82,2.61,.343),Vector3(1.843,.065,.102),LIGHT,LAMP)
	mid_shape()
	for i in 4:
		_box(Vector3(2.26+i*.169,1.679,.199),Vector3(.021,.493,.023),BLACK,STEELWORK)
	for y in [1.1,1.34,1.56]:
		_box(Vector3(3.466,y,.338),Vector3(.197,.06,.036),ANTHRACITE,MAT)
	for x in [3.456,3.53,3.598]:
		_box(Vector3(x,2.391,.187),Vector3(.038,1.532,.039),BLUE,PATINA)
	_box(Vector3(2.917,1.08,.213),Vector3(.076,.299,.082),GALV,STEELWORK)
	for k in 19:
		_box(Vector3(k*.239-2.99,2.743,.321),Vector3(.021,.189,.032),BLUE,PATINA)

func promenade(gallery:bool)->void:
	_sill()
	var paint:=TILE if gallery else OAK
	var trim:=WHITE if gallery else LATTE
	_box(Vector3(0,1.46,.017),Vector3(8.018,3.218,.047),paint,VARNISH)
	_box(Vector3(0,2.774,.274),Vector3(8.106,.192,.563),BLACK,PATINA)
	_box(Vector3(0,2.885,.273),Vector3(8.149,.061,.566),trim,TRIM)
	for j in 3:
		var x:=float(j-1)*2.555
		_box(Vector3(x,1.395,.069),Vector3(2.351,2.384,.051),ANTHRACITE,MAT)
		_box(Vector3(x,1.4,.107),Vector3(2.188,2.219,.031),BLUE,GLASS_CASE)
		if not gallery:
			_box(Vector3(x,.474,.141),Vector3(2.196,.615,.052),paint,VARNISH)
			_box(Vector3(x,2.29,.135),Vector3(2.134,.316,.072),LATTE,LAMP)
		else:
			_box(Vector3(x,1.464,.145),Vector3(1.527,1.979,.049),trim,MAT)
			_box(Vector3(x,1.467,.174),Vector3(1.43,1.84,.021),trim,POSTER)
	far_shape()
	for j in 4:
		var x:=(j-1.5)*2.555
		_box(Vector3(x,1.31,.124),Vector3(.131,2.764,.208),trim,TRIM)
		_box(Vector3(x,.213,.152),Vector3(.273,.653,.259),BLACK,PATINA)
		_box(Vector3(x,2.57,.188),Vector3(.307,.198,.367),trim,TRIM)
		beam(Vector3(x,2.235,.152),Vector3(x,2.687,.486),.079,.063,BLUE)
	for j in 3:
		var x:=float(j-1)*2.555
		_box(Vector3(x,.237,.159),Vector3(2.388,.098,.257),trim,TRIM)
		if gallery:
			for z in [.59,2.33]:
				_box(Vector3(x,z,.156),Vector3(1.618,.041,.081),HONEY,STEELWORK)
			_box(Vector3(x,2.647,.364),Vector3(.871,.078,.124),LIGHT,LAMP)
		else:
			for k in 5:
				_box(Vector3(x+(k-2)*.377,1.648,.171),Vector3(.043,1.759,.057),paint,PLANK)
			for y in [.786,1.87,2.12]:
				_box(Vector3(x,y,.176),Vector3(2.325,.061,.071),paint,PLANK)
	mid_shape()
	for i in 21:
		var x:=(i-10)*.379
		_box(Vector3(x,2.795,.554),Vector3(.257,.072,.044),paint,VARNISH)
		if i%2:_box(Vector3(x,2.717,.53),Vector3(.156,.036,.063),LIGHT,LAMP)
	for j in 3:
		var x:=float(j-1)*2.555
		for k in 13:
			_box(Vector3(x+(k-6)*.139,.417,.195),Vector3(.026,.242,.026),HONEY if gallery else BLACK,STEELWORK)
